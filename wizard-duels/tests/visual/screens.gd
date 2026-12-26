extends SceneTree
## Plays the real game with simulated fingers and saves pictures.
## xvfb-run -a godot --path . --resolution 720x1280 --script res://tests/visual/screens.gd -- out=/tmp/shots

var _out := "/tmp/shots"
var _main: Node


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.trim_prefix("out=")
	DirAccess.make_dir_recursive_absolute(_out)
	load("res://scripts/progress.gd").save_enabled = false
	_run()


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [_out, shot_name])


func _finger(points: Array, release := true) -> void:
	for i in points.size():
		var p: Vector2 = root.get_screen_transform() * points[i]
		if i == 0:
			var t := InputEventScreenTouch.new()
			t.position = p
			t.pressed = true
			Input.parse_input_event(t)
		else:
			var d := InputEventScreenDrag.new()
			d.position = p
			Input.parse_input_event(d)
		await process_frame
	if release:
		var t := InputEventScreenTouch.new()
		t.position = root.get_screen_transform() * points[-1]
		Input.parse_input_event(t)
		await process_frame


func _run() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	await create_timer(0.4).timeout
	await _shot("0_start_new")
	_main.show_menu()
	await create_timer(0.3).timeout
	await _shot("1_menu")
	load("res://scripts/progress.gd").beaten = 4
	_main.show_menu()
	await create_timer(0.3).timeout
	await _shot("1b_menu_later")
	load("res://scripts/progress.gd").beaten = 2
	_main.start_duel(2)
	await create_timer(0.3).timeout
	await _practice()
	var d: Node = _main.screen
	d.ai.data = d.ai.data.duplicate()
	d.ai.data.dodge_chance = 0.0
	d.ai.data.shield_chance = 0.0
	d.ai.data.counter_chance = 0.0
	d.ai.data.think_min = 99.0
	d.ai._think = 99.0
	d.state.fighters[0].mana = 100.0
	await create_timer(1.0).timeout
	await _finger([Vector2(220, 700), Vector2(290, 600), Vector2(360, 500), Vector2(430, 600), Vector2(500, 700)])
	print("fire cast by drawing: ", d.state.bolts.size() == 1 and d.state.bolts[0].spell.id == &"fire")
	await _finger([Vector2(200, 700), Vector2(420, 480), Vector2(210, 480), Vector2(520, 640), Vector2(300, 420), Vector2(330, 760)])
	print("failed rune is shown: ", d._failed_left > 0.0 and d.state.bolts.size() == 1)
	await _shot("2b_failed_rune")
	await _finger([Vector2(200, 700)])
	d._pause()
	var stopped: float = d.state.time
	await create_timer(0.3).timeout
	await _shot("2c_pause")
	print("paused: ", d.state.time == stopped and not d.running)
	await _sound_settings(d)
	d._resume()
	d.state.cast(1, load("res://balance/spells/ice.tres"), 0.5)
	await create_timer(0.15).timeout
	await _shot("3_cast")
	await create_timer(1.3).timeout
	print("foe hp after fire beats ice: ", d.state.fighters[1].hp)
	await _finger([Vector2(200, 600), Vector2(300, 605), Vector2(400, 600)])
	print("lane after swipe right: ", d.state.fighters[0].lane)
	d.state.fighters[1].lane = 2
	d.state.fighters[1].mana = 100.0
	d.state.cast(1, load("res://balance/spells/bomb.tres"))
	await create_timer(0.25).timeout
	d.state.cast(0, load("res://balance/spells/shield.tres"))
	await _finger([Vector2(180, 500), Vector2(300, 500), Vector2(420, 500), Vector2(330, 600), Vector2(250, 690)], false)
	await _shot("4_shield")
	await create_timer(0.1).timeout
	await create_timer(1.0).timeout
	d.state.bolts.clear()
	var foe: RefCounted = d.state.fighters[1]
	foe.lift_left = 1.0
	foe.confuse_left = 1.0
	d.state.fighters[0].stun_left = 1.0
	d.state.fighters[0].morphed = true
	d.state.fighters[1].mana = 100.0
	d.state.cast(1, load("res://balance/spells/push.tres"))
	await create_timer(0.25).timeout
	await _shot("4b_effects")
	await create_timer(1.2).timeout
	d.state.bolts.clear()
	d.state.fighters[0].lane = foe.lane
	d.state.fighters[0].stun_left = 0.0
	d.state.fighters[0].mana = 100.0
	foe.hp = 0.5
	d.state.cast(0, load("res://balance/spells/spark.tres"))
	await create_timer(2.2).timeout
	await _shot("5_result")
	_main.start_daily()
	await create_timer(0.3).timeout
	d = _main.screen
	print("daily counts from the start: ", load("res://scripts/progress.gd").daily_date != "")
	d._pause()
	await create_timer(0.2).timeout
	await _shot("5b_daily_pause")
	d._resume()
	d.ai._think = 99.0
	d.ai.data = d.ai.data.duplicate()
	d.ai.data.dodge_chance = 0.0
	d.ai.data.shield_chance = 0.0
	d.ai.data.counter_chance = 0.0
	d.ai.data.shield_chance = 0.0
	d.ai.data.counter_chance = 0.0
	d.state.fighters[1].hp = 0.5
	d.state.cast(0, load("res://balance/spells/spark.tres"))
	await create_timer(2.4).timeout
	await _shot("6_daily_result")
	print("daily saved: ", load("res://scripts/progress.gd").daily_share.replace("\n", " / "))
	_main.show_menu()
	await create_timer(0.3).timeout
	await _shot("7_menu_daily_done")
	var progress: GDScript = load("res://scripts/progress.gd")
	progress.counts = {"burns": 6, "wins": 3, "blocks": 9}
	_main.show_start()
	await create_timer(0.3).timeout
	await _shot("0_start")
	_main.show_players()
	await create_timer(0.3).timeout
	await _shot("9_no_players")
	var members := []
	for i in 14:
		members.append({"id": "id-%d" % i, "name": ["Luna", "Aldric the Bold", "Zoë ✨", "Кирилл", "WWWWWWWWWWWWWWWWWWWWWWWW", "<b>Bo</b>", "魔法使い"][i % 7] + (" %d" % i if i % 2 else "")})
	progress.player_wins = {"id-1": 2}
	load("res://scripts/players.gd").read(JSON.stringify({"me": "id-0", "players": members}))
	_main._on_players_changed()
	await create_timer(0.3).timeout
	await _shot("9_players")
	_main.show_start()
	await create_timer(0.3).timeout
	await _shot("0_start_players")
	_main.start_random()
	await create_timer(0.3).timeout
	d = _main.screen
	d.state.give_up(1)
	await create_timer(1.3).timeout
	await _shot("9_player_result")
	_main.start_random()
	await create_timer(0.3).timeout
	_main.screen.state.give_up(0)
	await create_timer(1.3).timeout
	await _shot("9_player_lost")
	progress.beaten = 8
	_main.show_menu()
	await create_timer(0.3).timeout
	await _shot("1_champion")
	_main.start_duel(8)
	await create_timer(0.8).timeout
	await _shot("3_champion")
	_main.show_spells(&"blast")
	await create_timer(0.3).timeout
	await _shot("8b_locked")
	_main.show_spells(&"ice")
	await create_timer(0.3).timeout
	await _shot("8_spells")
	print("SCREENS DONE")
	quit()


## Plays the practice duel with a finger, step by step.
func _practice() -> void:
	var p: Node = _main.screen
	await create_timer(1.0).timeout
	await _shot("2_practice_1")
	await _finger([Vector2(220, 700), Vector2(290, 600), Vector2(360, 500), Vector2(430, 600), Vector2(500, 700)])
	print("practice 1 (draw): ", await _reached(p, 1))
	await _incoming(p)
	await _shot("2_practice_2")
	await _finger([Vector2(200, 600), Vector2(300, 605), Vector2(400, 600)])
	print("practice 2 (dodge): ", await _reached(p, 2))
	while p.state.fighters[1].windup_spell == null:
		await process_frame
	await _shot("2_practice_3")
	await _incoming(p)
	await _finger([Vector2(220, 700), Vector2(290, 600), Vector2(360, 500), Vector2(430, 600), Vector2(500, 700)])
	print("practice 3 (counter): ", await _reached(p, 3))
	await _incoming(p)
	var circle := []
	for i in 25:
		circle.append(Vector2(360, 600) + Vector2.from_angle(i * TAU / 24.0) * 130.0)
	await _finger(circle)
	await create_timer(1.6).timeout
	print("practice 4 (block): ", not p.running)
	await _shot("2_practice_done")
	p.done.emit()
	await process_frame
	print("real duel after practice: ", _main.screen != p and _main.screen.running)


func _incoming(p: Node) -> void:
	while p.state.bolts.is_empty():
		await process_frame


func _reached(p: Node, step: int) -> bool:
	for i in 300:
		if p._at == step:
			return true
		await process_frame
	return false


## Opens the sound settings from the pause menu and drags the first slider with a finger.
func _sound_settings(d: Node) -> void:
	var progress: GDScript = load("res://scripts/progress.gd")
	for b: Button in d.find_children("*", "Button", true, false):
		if b.text == "SOUND":
			b.pressed.emit()
	await create_timer(0.2).timeout
	var bar: Control = d.find_children("*", "VolumeBar", true, false)[0]
	var r := bar.get_global_rect()
	progress.sound = false
	await _finger([r.position + Vector2(r.size.x * 0.9, 36), r.position + Vector2(r.size.x * 0.6, 36), r.position + Vector2(r.size.x * 0.3, 36)])
	await create_timer(0.1).timeout
	print("volume by finger: ", is_equal_approx(progress.volume[&"all"], 0.3) or is_equal_approx(progress.volume[&"all"], 0.25), ", sound on again: ", progress.sound)
	await _shot("2d_sound")
	for b: Button in d.find_children("*", "Button", true, false):
		if b.text == "DONE":
			b.pressed.emit()
	await create_timer(0.1).timeout
	print("sound panel closed, still paused: ", d.find_children("*", "VolumeBar", true, false).is_empty() and not d.running)
	progress.volume = progress.VOLUME_START.duplicate()
