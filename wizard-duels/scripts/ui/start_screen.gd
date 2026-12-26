class_name StartScreen
extends Control
## The first screen: your wizard with the chosen runes around the hat, your spells and the ways to play.

signal ladder_chosen
signal random_chosen
signal players_chosen
signal practice_chosen
signal spell_chosen(id: StringName)   ## empty = open the spellbook

var sfx: Sfx
var ladder_size := 9

var _stage: Control
var _wizard: Texture2D
var _players: Button
var _random: Button
var _clock := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_wizard = load("res://art/sprites/player_idle.webp")
	var col := UiStyle.page(self, 11, 0.62)
	var logo := TextureRect.new()
	logo.texture = preload("res://art/ui/logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size.y = 230
	col.add_child(logo)
	_stage = Control.new()
	_stage.custom_minimum_size.y = 330
	_stage.draw.connect(_draw_stage)
	col.add_child(_stage)
	col.add_child(UiStyle.title("Your spells", 27))
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	col.add_child(row)
	for id in Progress.loadout:
		var tile := SpellTile.new(id, 146.0)
		tile.chosen = true
		tile.pressed.connect(_press.bind(spell_chosen, id))
		row.add_child(tile)
	var next := Challenges.nearest()
	if next:
		col.add_child(UiStyle.label("Next spell: %s (%d/%d)" % [Challenges.text(next), Progress.count(next.challenge), next.goal], 23, UiStyle.INK))
	var modes := HBoxContainer.new()
	modes.add_theme_constant_override(&"separation", 14)
	col.add_child(modes)
	_random = _mode_button(random_chosen)
	modes.add_child(_random)
	var ladder := _mode_button(ladder_chosen)
	var daily := "" if Progress.daily_date == Daily.today() else " + daily duel"
	_set_mode_text(ladder, Ladder.title().to_upper(), "%d of %d beaten%s" % [mini(Progress.beaten, ladder_size), ladder_size, daily])
	modes.add_child(ladder)
	var ways := HBoxContainer.new()
	ways.add_theme_constant_override(&"separation", 14)
	col.add_child(ways)
	_players = UiStyle.button("", _press.bind(players_chosen), false)
	ways.add_child(_players)
	ways.add_child(UiStyle.button("SPELLBOOK", _press.bind(spell_chosen, &""), false))
	for b: Button in ways.get_children():
		b.size_flags_horizontal = SIZE_EXPAND_FILL
	var small := HBoxContainer.new()
	small.add_theme_constant_override(&"separation", 14)
	col.add_child(small)
	var sound := UiStyle.button(_sound_text(), func() -> void: pass, false)
	sound.pressed.connect(func() -> void:
		sfx.play(&"button")
		var panel := SoundPanel.new(sfx)
		panel.closed.connect(func() -> void: sound.text = _sound_text())
		add_child(panel))
	small.add_child(UiStyle.button("How to play", _press.bind(practice_chosen), false))
	small.add_child(sound)
	small.add_child(UiStyle.button("FPS", func() -> void:
		DebugMenu.style = wrapi(DebugMenu.style + 1, 0, DebugMenu.Style.MAX), false))
	for b: Button in small.get_children():
		b.custom_minimum_size.y = 58
		b.add_theme_font_size_override(&"font_size", 21)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
	players_changed()


func players_changed() -> void:
	var count := Players.list.size()
	_players.text = "ALL PLAYERS"
	_set_mode_text(_random, "RANDOM PLAYER", "%d to duel" % count if count > 0 else "Members of the club")


## One of the two ways to play: a big button with a title and a line below it.
func _mode_button(what: Signal) -> Button:
	var b := UiStyle.button("", _press.bind(what))
	b.custom_minimum_size.y = 118
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	var lines := VBoxContainer.new()
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.mouse_filter = MOUSE_FILTER_IGNORE
	lines.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	b.add_child(lines)
	for l: Label in [UiStyle.title("", 22, UiStyle.PEN), UiStyle.label("", 23, UiStyle.PEN)]:
		l.mouse_filter = MOUSE_FILTER_IGNORE
		lines.add_child(l)
	return b


func _set_mode_text(b: Button, title: String, below: String) -> void:
	b.get_child(0).get_child(0).text = title
	b.get_child(0).get_child(1).text = below


func _press(what: Signal, id: Variant = null) -> void:
	sfx.play(&"button")
	if id == null:
		what.emit()
	else:
		what.emit(id)


func _sound_text() -> String:
	return "Sound" if Progress.sound else "Sound: off"


func _process(delta: float) -> void:
	_clock += delta
	_stage.queue_redraw()


func _draw_stage() -> void:
	var middle := Vector2(_stage.size.x / 2.0, _stage.size.y * 0.5)
	var feet := Vector2(middle.x, _stage.size.y - 24.0)
	UiStyle.draw_glow(_stage, middle, 270.0, Color(1, 0.78, 0.42, 0.42))
	_stage.draw_set_transform(feet, 0.0, Vector2(1, 0.3))
	_stage.draw_circle(Vector2.ZERO, 120.0, Color(0.03, 0.02, 0.1, 0.55))
	_stage.draw_arc(Vector2.ZERO, 150.0, 0, TAU, 48, Color(UiStyle.GOLD, 0.8), 6.0, true)
	_stage.draw_set_transform(Vector2.ZERO)
	# The runes circle around the wizard: first those behind, then the wizard, then those in front.
	var n := Progress.loadout.size()
	for front in [false, true]:
		for i in n:
			var a := _clock * 0.7 + i * TAU / n
			if (sin(a) > 0.0) != front:
				continue
			var s := SpellBook.get_spell(Progress.loadout[i])
			var at := middle + Vector2(cos(a) * minf(260.0, _stage.size.x * 0.4), sin(a) * 60.0 + sin(_clock * 2.0 + i) * 8.0)
			var near := 1.0 + 0.25 * sin(a)
			UiStyle.draw_glow(_stage, at, 62.0 * near, Color(s.color, 0.6))
			UiStyle.draw_rune(_stage, s.rune, at, 50.0 * near, Color(s.color, 0.65 + 0.35 * near * 0.8), 7.0 * near)
		if not front:
			var dims := DuelScreen.SPRITE_SIZE * 0.68
			var bob := sin(_clock * 2.0) * 4.0
			_stage.draw_texture_rect(_wizard, Rect2(feet - Vector2(dims.x / 2.0, dims.y * DuelScreen.SPRITE_FEET + bob), dims), false)
