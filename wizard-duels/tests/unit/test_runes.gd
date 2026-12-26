extends GdUnitTestSuite
## Can sloppy finger strokes be told apart?


func _sloppy(rune: StringName, seed_value: int, reverse := false) -> PackedVector2Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var shape := RuneRecognizer.shape(rune)
	if reverse:
		shape.reverse()
	var size := Vector2(rng.randf_range(130, 320), rng.randf_range(130, 320))
	var tilt := deg_to_rad(rng.randf_range(-12, 12))
	var out := PackedVector2Array()
	var steps := maxi(1, 40 / (shape.size() - 1))
	for i in range(1, shape.size()):
		for s in steps:
			var p := shape[i - 1].lerp(shape[i], s / float(steps)) * size
			out.append(p.rotated(tilt) + Vector2(rng.randf_range(-7, 7), rng.randf_range(-7, 7)) + Vector2(200, 700))
	return out


func test_sloppy_runes_are_recognized() -> void:
	# Every rune against all others at once, which is harder than in the game (four at a time).
	for id in SpellBook.CHOICE + [SpellBook.SHIELD]:
		var rune := SpellBook.get_spell(id).rune
		if rune == &"down":
			continue
		var wrong := {}
		for i in 60:
			var got := RuneRecognizer.recognize(_sloppy(rune, i + 1, i % 2 == 0))
			if got != rune:
				wrong[got] = wrong.get(got, 0) + 1
		assert_int(wrong.values().reduce(func(a: int, b: int) -> int: return a + b, 0)).override_failure_message(
				"%s read as %s (of 60)" % [rune, wrong]).is_less_equal(3)


func test_runes_are_unique() -> void:
	var seen := {}
	for id in SpellBook.strip(SpellBook.CHOICE):
		var rune := SpellBook.get_spell(id).rune
		assert_bool(seen.has(rune)).is_false()
		assert_int(RuneRecognizer.shape(rune).size()).is_greater(1)
		seen[rune] = true


func test_only_allowed_runes_come_out() -> void:
	assert_str(RuneRecognizer.recognize(_sloppy(&"caret", 1), [&"vee", &"circle"])).is_not_equal("caret")
	var a := Vector2(300, 300)
	var down := PackedVector2Array([a, a + Vector2(5, 200)])
	assert_str(RuneRecognizer.recognize(down, [&"up"])).is_equal("")
	assert_str(RuneRecognizer.recognize(down, [&"up", &"down"])).is_equal("down")


func test_swipes() -> void:
	var a := Vector2(300, 800)
	assert_str(RuneRecognizer.recognize(PackedVector2Array([a, a + Vector2(150, 20)]))).is_equal("right")
	assert_str(RuneRecognizer.recognize(PackedVector2Array([a, a + Vector2(-150, 20)]))).is_equal("left")
	assert_str(RuneRecognizer.recognize(PackedVector2Array([a, a + Vector2(10, -150)]))).is_equal("up")


func test_tap_and_scribble_do_nothing() -> void:
	assert_str(RuneRecognizer.recognize(PackedVector2Array([Vector2.ZERO, Vector2(9, 9)]))).is_equal("")
	assert_str(RuneRecognizer.recognize(PackedVector2Array([Vector2.ZERO]))).is_equal("")
	assert_str(RuneRecognizer.recognize(PackedVector2Array())).is_equal("")
