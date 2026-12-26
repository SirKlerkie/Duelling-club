extends GdUnitTestSuite
## Challenges that unlock spells, and players of the site as opponents.


func before() -> void:
	Progress.save_enabled = false


func before_test() -> void:
	Progress.counts = {}
	Progress.beaten = 0
	Players.list = []


func after() -> void:
	before_test()


func test_every_locked_spell_has_a_known_challenge() -> void:
	for id in SpellBook.CHOICE:
		var s := SpellBook.get_spell(id)
		if s.challenge != &"":
			assert_bool(Challenges.TEXTS.has(s.challenge)).is_true()
			assert_int(s.goal).is_greater(0)
			assert_bool(id in SpellBook.START).is_false()
		assert_int(s.effects().size()).is_between(1, 3)
	assert_int(Progress.open_spells().size()).is_equal(6)


func test_counting_in_a_duel_unlocks() -> void:
	var d := DuelState.new()
	d.fighters[0].mana = 100.0
	d.happened.connect(func(what: StringName, info: Dictionary) -> void:
		for c in Challenges.counts(what, info):
			Progress.add_count(c))
	Progress.counts = {"burns": 9}
	assert_bool(Progress.is_open(&"blast")).is_false()
	d.cast(0, SpellBook.get_spell(&"fire"))
	for i in 90:
		d.step(1.0 / 60.0)
	assert_bool(Progress.is_open(&"blast")).is_true()
	# Lift first, then hit the floating wizard.
	d.fighters[0].mana = 100.0
	d.cast(0, SpellBook.get_spell(&"lift"))
	for i in 57:
		d.step(1.0 / 60.0)
	d.cast(0, SpellBook.get_spell(&"spark"))
	for i in 57:
		d.step(1.0 / 60.0)
	assert_int(Progress.count(&"lifted_hits")).is_equal(1)
	# The opponent's spell flies past.
	d.fighters[0].lane = 0
	d.fighters[1].lane = 2
	d.cast(1, SpellBook.get_spell(&"spark"))
	for i in 90:
		d.step(1.0 / 60.0)
	assert_int(Progress.count(&"dodges")).is_equal(1)


func test_nearest_challenge() -> void:
	Progress.counts = {"wins": 1, "blocks": 14, "burns": 2}
	assert_str(Challenges.nearest().id).is_equal("morph")
	assert_str(Challenges.text(SpellBook.get_spell(&"flip"))).is_equal("Win a duel")
	Progress.beaten = 9
	Progress.counts = {"wins": 99, "blocks": 99, "burns": 99, "dodges": 99, "counters": 99, "perfects": 99, "lifted_hits": 99, "frozen_hits": 99}
	assert_object(Challenges.nearest()).is_null()


func test_players_message() -> void:
	var text := JSON.stringify({"me": "a", "players": [{"id": "a", "name": "Me"}, {"id": "c", "name": "  Zed "},
			{"id": "b", "name": "anna"}, {"id": "b", "name": "double"}, {"id": 5, "name": "number"}, "rubbish", {"id": "d"}]})
	assert_bool(Players.read(text)).is_true()
	assert_array(Players.list).is_equal([{"id": "b", "name": "anna"}, {"id": "c", "name": "Zed"}])
	assert_bool(Players.read(text)).is_false()
	for bad in ["", "[]", "{}", "{\"players\": 3}", "null"]:
		assert_bool(Players.read(bad)).is_false()
	assert_int(Players.list.size()).is_equal(2)
	assert_bool(Players.read("{\"players\": []}")).is_true()


func test_challenge_cannot_ping_or_format() -> void:
	assert_str(Challenge.discord_name("Luna")).is_equal("Luna")
	assert_str(Challenge.discord_name("@everyone")).is_equal("everyone")
	assert_str(Challenge.discord_name("<@123> **x**")).is_equal("123 \\*\\*x\\*\\*")
	assert_str(Challenge.discord_name("https://a.b")).is_equal("https:a.b")
	assert_str(Challenge.discord_name("@@@")).is_equal("Mystery wizard")
	assert_str(Challenge.discord_text("Luna")).ends_with("\n" + Challenge.LINK)


func test_challenge_link_stays_on_the_site() -> void:
	Players.read(JSON.stringify({"link": Challenge.SITE + "#members", "players": []}))
	assert_str(Challenge.link).is_equal(Challenge.SITE + "#members")
	for bad: Variant in ["https://evil.example/", Challenge.SITE + " @everyone", Challenge.SITE + "\nhi", 5, null]:
		Challenge.set_link(bad)
		assert_str(Challenge.link).is_equal(Challenge.LINK)


func test_random_player_changes() -> void:
	Players.read(JSON.stringify({"players": [{"id": "a", "name": "A"}, {"id": "b", "name": "B"}]}))
	var before := Players.random()
	for i in 10:
		var now := Players.random()
		assert_str(now.id).is_not_equal(before.id)
		before = now
	Players.read(JSON.stringify({"players": [{"id": "a", "name": "A"}]}))
	assert_str(Players.random().id).is_equal("a")
	assert_str(Players.random().id).is_equal("a")


func test_player_names_are_plain_text() -> void:
	assert_str(Players.clean_name("Bo\n\t<b>")).is_equal("Bo<b>")
	assert_str(Players.clean_name("\u200b")).is_not_empty()
	assert_int(Players.clean_name("x".repeat(80)).length()).is_equal(20)


func test_a_player_is_always_the_same_wizard() -> void:
	var ladder := Ladder.load_all()
	var looks := {}
	for i in 40:
		var p := {"id": "member-%d" % i, "name": "Bo"}
		var o := Players.opponent(p, ladder)
		assert_str(o.sprite + o.style_name).is_equal(Players.opponent(p, ladder).sprite + Players.opponent(p, ladder).style_name)
		assert_str(o.display_name).is_equal("Bo")
		looks[o.sprite + o.style_name] = true
	assert_int(looks.size()).is_greater(15)
	assert_str(ladder[1].display_name).is_not_equal("Bo")


func test_opponents_get_easier_after_losses_and_harder_after_wins() -> void:
	Progress.ladder_losses = 0
	assert_float(Progress.ladder_ease()).is_equal(0.0)
	Progress.ladder_losses = 9
	assert_float(Progress.ladder_ease()).is_equal(1.0)
	Progress.player_wins = {}
	assert_float(Progress.player_ease()).is_equal(1.0)
	Progress.player_wins = {"a": 2, "b": 9}
	assert_float(Progress.player_ease()).is_equal(0.0)
	Progress.ladder_losses = 0
	Progress.player_wins = {}


func test_rematch_text_after_a_loss() -> void:
	assert_str(Challenge.discord_text("Bob", false)).contains("your wizard just beat me")
	assert_str(Challenge.discord_text("Bob", true)).not_contains("just beat me")


func test_volume() -> void:
	# The start setting plays every sound exactly as loud as the list in Sfx.
	assert_float(Sfx.loudness(&"hit")).is_equal_approx(1.0, 0.001)
	Progress.volume[&"menu"] = 0.0
	assert_float(Sfx.loudness(&"button")).is_equal(0.0)
	assert_float(Sfx.loudness(&"hit")).is_equal_approx(1.0, 0.001)
	# Survives saving, and a broken or old save gives the start setting.
	var saved: Variant = JSON.parse_string(JSON.stringify(Progress.volume))
	assert_dict(Progress._volumes(saved)).is_equal(Progress.volume)
	Progress.volume = Progress.VOLUME_START.duplicate()
	for broken: Variant in [null, [], {"all": "loud"}]:
		assert_dict(Progress._volumes(broken)).is_equal(Progress.VOLUME_START)
	assert_float(Progress._volumes({"all": 7.0})[&"all"]).is_equal(1.0)
