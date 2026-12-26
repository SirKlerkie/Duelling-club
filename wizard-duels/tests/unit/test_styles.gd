extends GdUnitTestSuite
## Does every fighting style really do its trick? And is the daily duel the same for everyone?

const DT := 1.0 / 60.0


## Lets a wizard fight a passive target that throws a spark now and then; counts what happens.
func _watch(file: String, seconds := 60.0) -> Dictionary:
	var data: OpponentData = load("res://balance/opponents/%s.tres" % file)
	var d := DuelState.new()
	d.setup(data)
	for f in d.fighters:
		f.max_hp = 100000.0
		f.hp = 100000.0
	var ai := DuelAI.new(d, data, 1, 7)
	var seen := {"steps_in_windup": 0, "lanes": {}}
	d.happened.connect(func(what: StringName, info: Dictionary) -> void:
		if info.get("side", 0) == 1:
			seen[what] = seen.get(what, 0) + 1
			if what == &"move" and d.fighters[1].windup_spell:
				seen.steps_in_windup += 1)
	var spark := SpellBook.get_spell(&"spark")
	for i in roundi(seconds / DT):
		if i % 90 == 0:
			d.fighters[0].lane = d.fighters[1].lane
			d.fighters[0].mana = 100.0
			d.cast(0, spark)
		ai.step(DT)
		d.step(DT)
	return seen


func test_mirror_answers() -> void:
	assert_int(_watch("4_mirra").get(&"perfect", 0)).is_greater(5)


func test_bluffer_feints_and_changes() -> void:
	var seen := _watch("5_fenn")
	assert_int(seen.get(&"feint", 0)).is_greater(3)
	assert_int(seen.get(&"changed", 0)).is_greater(1)


func test_dancer_steps_while_casting() -> void:
	assert_int(_watch("6_sylla").steps_in_windup).is_greater(5)


func test_apprentice_has_no_tricks() -> void:
	var seen := _watch("1_pip")
	assert_int(seen.get(&"feint", 0) + seen.get(&"perfect", 0) + seen.steps_in_windup).is_equal(0)


func test_champion_changes_form() -> void:
	var data: OpponentData = load("res://balance/opponents/9_thorne.tres")
	var d := DuelState.new()
	d.setup(data)
	var ai := DuelAI.new(d, data, 1, 3)
	ai.step(DT)
	assert_object(ai.data).is_same(data)
	d.fighters[1].hp = data.max_hp * 0.4
	ai.step(DT)
	assert_str(ai.data.style_name).is_equal("Curse form")


func test_feint_gives_mana_back() -> void:
	var d := DuelState.new()
	d.cast(1, SpellBook.get_spell(&"fire"), 1.0)
	d.cancel_windup(1)
	assert_float(d.fighters[1].mana).is_equal(50.0)


func test_every_wizard_has_pictures_and_text() -> void:
	var looks: Array = Players.LOOKS + ["thorne"]
	for o in Ladder.load_all():
		assert_str(o.style_hint).is_not_empty()
		looks.append(o.sprite)
	for look: String in looks:
		for pose: String in DuelScreen.POSES:
			assert_bool(ResourceLoader.exists("res://art/sprites/%s_%s.webp" % [look, pose])).is_true()


func test_names_file() -> void:
	var text := FileAccess.get_file_as_string(Ladder.NAMES_FILE)
	for use in ["use = 1", "use = 2"]:
		var seen := {}
		for o in Ladder.load_with(NameFile.parse(text.replace("use = 1", use))):
			seen[o.display_name] = true
			assert_str(o.title).is_not_empty()
			assert_int(o.display_name.length()).is_less(Ladder.MAX_NAME)
			assert_bool(ResourceLoader.exists("res://art/sprites/%s_idle.webp" % o.sprite)).is_true()
		assert_int(seen.size()).is_equal(9)
	var own := Ladder.load_with(NameFile.parse(text.replace("use = 1", "use = 2")))
	assert_str(own[0].display_name).is_equal("Pip Candlewick")
	assert_str(own[8].sprite).is_equal("thorne")
	# Without a file the names of the .tres files stay.
	assert_str(Ladder.load_with({})[8].display_name).is_equal("Magister Thorne")


func test_daily_is_the_same_for_everyone() -> void:
	var opponents := {}
	var twists := {}
	for day in 60:
		var date := Time.get_date_string_from_unix_time(1798243200 + day * 86400)
		var i := Daily.opponent_index(date, 9)
		assert_int(i).is_between(1, 8)
		assert_int(Daily.opponent_index(date, 9)).is_equal(i)
		opponents[i] = true
		twists[Daily.twist(date).name] = true
	assert_int(opponents.size()).is_equal(8)
	assert_int(twists.size()).is_equal(Daily.TWISTS.size())


func test_first_daily_try_counts_and_streak() -> void:
	Progress.save_enabled = false
	Progress.daily_date = ""
	Progress.daily_streak = 0
	assert_bool(Progress.begin_daily("2026-12-31", "Bob")).is_true()
	# Closed halfway: the try is used and the score stays 0.
	assert_bool(Progress.begin_daily("2026-12-31", "Bob")).is_false()
	assert_int(Progress.daily_score).is_equal(0)
	assert_str(Progress.daily_share).contains("Left the duel with Bob")
	Progress.finish_daily(900, "Bob", true, 30)
	assert_int(Progress.daily_score).is_equal(900)
	Progress.begin_daily("2027-01-01", "Bob")
	Progress.finish_daily(100, "Bob", false, 30)
	assert_int(Progress.daily_streak).is_equal(2)
	assert_str(Progress.daily_share).contains("Streak: 2 days").contains("Duelling-club/#game")
	Progress.begin_daily("2027-01-03", "Bob")
	Progress.finish_daily(100, "Bob", false, 30)
	assert_int(Progress.daily_streak).is_equal(1)
