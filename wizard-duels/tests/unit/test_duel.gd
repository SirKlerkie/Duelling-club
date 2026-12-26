extends GdUnitTestSuite
## Rules of a duel.

const DT := 1.0 / 60.0
var _d: DuelState


func before_test() -> void:
	_d = DuelState.new()
	for f in _d.fighters:
		f.mana = 100.0


func _run(seconds: float) -> void:
	for i in roundi(seconds / DT):
		_d.step(DT)


func _spell(id: StringName) -> SpellData:
	return SpellBook.get_spell(id)


func test_hit_in_same_lane() -> void:
	_d.cast(0, _spell(&"spark"))
	_run(1.0)
	assert_float(_d.fighters[1].hp).is_equal_approx(94.0, 0.01)


func test_step_aside_avoids_hit() -> void:
	_d.cast(0, _spell(&"spark"))
	_d.move(1, 1)
	_run(1.0)
	assert_float(_d.fighters[1].hp).is_equal(100.0)


func test_cannot_leave_the_lanes() -> void:
	assert_bool(_d.move(0, -1)).is_true()
	_run(0.5)
	assert_bool(_d.move(0, -1)).is_false()


func test_no_mana_no_spell() -> void:
	_d.fighters[0].mana = 5.0
	assert_bool(_d.cast(0, _spell(&"spark"))).is_false()
	assert_int(_d.bolts.size()).is_equal(0)


func test_kinds() -> void:
	for pair in [[&"fire", &"ice"], [&"ice", &"push"], [&"push", &"fire"], [&"fire", &"spark"], [&"pain", &"fire"], [&"doom", &"push"]]:
		assert_bool(_spell(pair[0]).beats(_spell(pair[1]))).is_true()
		assert_bool(_spell(pair[1]).beats(_spell(pair[0]))).is_false()
	assert_bool(_spell(&"pain").beats(_spell(&"doom"))).is_false()
	assert_bool(_spell(&"spark").beats(_spell(&"spark"))).is_false()


func test_clash_winner_flies_on() -> void:
	_d.cast(0, _spell(&"fire"))
	_d.cast(1, _spell(&"ice"))
	_run(1.3)
	assert_float(_d.fighters[0].hp).is_equal(100.0)
	assert_float(_d.fighters[1].hp).is_less(87.0)


func test_burn_damage() -> void:
	_d.cast(0, _spell(&"fire"))
	_run(5.0)
	assert_float(_d.fighters[1].hp).is_equal_approx(77.0, 0.1)


func _hit_with(id: StringName) -> void:
	_d.cast(0, _spell(id))
	_run(_spell(id).travel_time + 0.05)
	_d.fighters[0].mana = 100.0


func test_lift_stops_dodging_and_slam_hits_double() -> void:
	_hit_with(&"lift")
	assert_bool(_d.move(1, 1)).is_false()
	_hit_with(&"slam")
	assert_float(_d.fighters[1].hp).is_equal_approx(100.0 - 5.0 - 45.0, 0.01)


func test_freeze_makes_next_hit_stronger() -> void:
	_hit_with(&"ice")
	assert_bool(_d.move(1, 1)).is_false()
	_hit_with(&"slash")
	assert_float(_d.fighters[1].hp).is_equal_approx(100.0 - 6.0 - 40.0, 0.01)
	_hit_with(&"slash")
	assert_float(_d.fighters[1].hp).is_equal_approx(34.0, 0.01)


func test_frozen_bonus_has_a_limit() -> void:
	_hit_with(&"ice")
	_hit_with(&"doom")
	assert_float(_d.fighters[1].hp).is_equal_approx(100.0 - 6.0 - 72.0, 0.01)


## Damage per mana of a combo must beat casting the same strong spell again and again.
func test_combos_pay_off() -> void:
	var best_single := 0.0
	for id in SpellBook.CHOICE:
		var s := _spell(id)
		best_single = maxf(best_single, s.total_damage() / s.cost)
	var slash := _spell(&"slash")
	for pair in [[&"lift", &"slam"], [&"ice", &"fire"], [&"ice", &"slash"]]:
		var a := _spell(pair[0])
		var b := _spell(pair[1])
		var bonus := minf(DuelState.BRITTLE_MAX, b.total_damage()) if a.brittle_time > 0.0 else b.damage * (b.lifted_bonus - 1.0)
		var value := (a.total_damage() + b.total_damage() + bonus) / (a.cost + b.cost)
		assert_float(value).is_greater(best_single * 1.1)
		assert_float(value).is_greater(slash.total_damage() / slash.cost * 1.25)


func test_giving_up_is_a_loss() -> void:
	_d.give_up(0)
	assert_int(_d.winner).is_equal(1)
	_d.give_up(1)
	assert_int(_d.winner).is_equal(1)


func test_morph_stops_casting_but_not_twice() -> void:
	_hit_with(&"morph")
	assert_bool(_d.fighters[1].morphed).is_true()
	assert_bool(_d.cast(1, _spell(&"spark"))).is_false()
	_run(1.6)
	assert_bool(_d.cast(1, _spell(&"spark"))).is_true()
	_d.bolts.clear()
	_hit_with(&"morph")
	assert_float(_d.fighters[1].stun_left).is_equal(0.0)


func test_disarm_interrupts_and_burns_mana() -> void:
	_d.fighters[1].mana_regen = 0.0
	_d.cast(1, _spell(&"spark"), 5.0)
	_hit_with(&"disarm")
	assert_object(_d.fighters[1].windup_spell).is_null()
	assert_float(_d.fighters[1].mana).is_equal_approx(65.0, 0.01)


func test_pull_follows_and_push_moves() -> void:
	_d.fighters[0].lane = 0
	_d.fighters[1].lane = 2
	_hit_with(&"pull")
	assert_int(_d.fighters[1].lane).is_equal(0)
	_hit_with(&"push")
	assert_int(_d.fighters[1].lane).is_equal(1)


func test_bomb_reaches_the_next_lane_only() -> void:
	_d.fighters[0].lane = 0
	_hit_with(&"bomb")
	assert_float(_d.fighters[1].hp).is_equal_approx(89.0, 0.01)
	_d.fighters[1].lane = 2
	_hit_with(&"bomb")
	assert_float(_d.fighters[1].hp).is_equal_approx(89.0, 0.01)


func test_confuse_turns_steps_around() -> void:
	_hit_with(&"confuse")
	_d.move(1, 1)
	assert_int(_d.fighters[1].lane).is_equal(0)


func test_doom_ignores_shield() -> void:
	_d.cast(0, _spell(&"doom"))
	_run(1.3)
	_d.cast(1, _spell(&"shield"))
	_run(0.4)
	assert_float(_d.fighters[1].hp).is_equal_approx(52.0, 0.01)


func test_loadout_rules() -> void:
	assert_array(SpellBook.clean_loadout([], [])).is_equal([&"fire", &"ice", &"push", &"disarm"])
	assert_array(SpellBook.clean_loadout(["doom", "bomb", "bomb", "nonsense"], [&"bomb"])).is_equal([&"bomb", &"fire", &"ice", &"push"])
	assert_array(SpellBook.clean_loadout(["doom"], SpellBook.CHOICE)).contains([&"doom"])
	assert_array(SpellBook.without_curses([&"doom", &"flip", &"pain", &"lift"])).is_equal([&"flip", &"lift", &"fire", &"ice"])


func test_names_can_be_swapped() -> void:
	var text := FileAccess.get_file_as_string(SpellBook.NAMES_FILE)
	assert_str(NameFile.parse(text)["shield"]).is_equal("Protego")
	assert_str(NameFile.parse(text.replace("use = 1", "use = 2"))["shield"]).is_equal("Shield")


func test_early_shield_blocks() -> void:
	_d.cast(0, _spell(&"spark"))
	_d.cast(1, _spell(&"shield"))
	_run(2.0)
	assert_float(_d.fighters[1].hp).is_equal(100.0)
	assert_float(_d.fighters[0].hp).is_equal(100.0)


func test_perfect_shield_answers_with_stun() -> void:
	_d.cast(0, _spell(&"spark"))
	_run(0.6)
	_d.cast(1, _spell(&"shield"))
	_run(0.8)
	assert_float(_d.fighters[1].hp).is_equal(100.0)
	assert_float(_d.fighters[0].hp).is_equal_approx(92.0, 0.01)
	assert_float(_d.fighters[0].stun_left).is_greater(0.0)


func test_duel_always_ends() -> void:
	_run(160.0)
	assert_bool(_d.is_over()).is_true()


## Reading the opponent pays mana, for both wizards.
func test_reward_for_beating_a_spell() -> void:
	_d.cast(0, _spell(&"fire"))
	_d.cast(1, _spell(&"ice"))
	var before := _d.fighters[0].mana
	_d.fighters[0].mana_regen = 0.0
	_run(0.6)
	assert_float(_d.fighters[0].mana).is_equal_approx(before + DuelState.COUNTER_MANA, 0.01)


func test_reward_for_a_dodge_but_not_for_a_wild_shot() -> void:
	_d.fighters[0].mana = 10.0
	_d.fighters[0].mana_regen = 0.0
	_d.cast(1, _spell(&"spark"))
	_run(0.1)
	_d.move(0, 1)
	_run(1.0)
	assert_float(_d.fighters[0].mana).is_equal_approx(10.0 + DuelState.DODGE_MANA, 0.01)
	_d.cast(1, _spell(&"spark"))
	_run(1.0)
	assert_float(_d.fighters[0].mana).is_equal_approx(10.0 + DuelState.DODGE_MANA, 0.01)


func test_rushing_makes_predictable() -> void:
	for i in 5:
		_d.fighters[0].mana = 100.0
		_d.cast(0, _spell(&"spark"))
		_run(0.4)
	assert_float(_d.fighters[0].haste).is_greater(2.0)
	_run(6.0)
	assert_float(_d.fighters[0].haste).is_equal(0.0)


func test_eased_opponent_is_milder() -> void:
	var o: OpponentData = Ladder.load_all()[8]
	var easy := o.eased(1.0)
	assert_float(easy.max_hp).is_less(o.max_hp)
	assert_float(easy.windup).is_greater(o.windup)
	assert_float(easy.second_form.windup).is_greater(o.second_form.windup)
	assert_float(o.eased(0.0).windup).is_equal(o.windup)


func test_long_names_have_two_lines() -> void:
	assert_str(_spell(&"morph").display_name).not_contains("~")
	for id: StringName in SpellBook.CHOICE:
		for line in _spell(id).name_lines:
			assert_int(line.length()).is_less(12)
