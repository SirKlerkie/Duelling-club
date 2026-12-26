class_name MenuScreen
extends Control
## The ladder (one wizard at a time) and the daily duel.

signal chosen(index: int)
signal daily_chosen
signal leave

var opponents: Array[OpponentData]
var sfx: Sfx
var shown := 0

var _pic: TextureRect
var _rank: Label
var _name: Label
var _style: Label
var _hint: Label
var _duel: Button
var _steps: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	shown = mini(Progress.beaten, opponents.size() - 1)
	var col := UiStyle.page(self, 10)
	col.add_child(UiStyle.title(Ladder.title(), 46))
	col.add_child(_ladder_card())
	col.add_child(_daily_card())
	col.add_child(UiStyle.button("BACK", func() -> void:
		sfx.play(&"button")
		leave.emit(), false))
	_show(shown)


func _ladder_card() -> Control:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override(&"panel", UiStyle.paper())
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 8)
	card.add_child(col)
	_rank = UiStyle.title("", 23, UiStyle.PEN_DIM)
	col.add_child(_rank)
	_steps = Control.new()
	_steps.custom_minimum_size.y = 30
	_steps.draw.connect(_draw_steps)
	col.add_child(_steps)
	var row := HBoxContainer.new()
	col.add_child(row)
	var back := UiStyle.button("<", _browse.bind(-1), false)
	var next := UiStyle.button(">", _browse.bind(1), false)
	_pic = TextureRect.new()
	_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_pic.custom_minimum_size = Vector2(0, 310)
	_pic.size_flags_horizontal = SIZE_EXPAND_FILL
	for c: Control in [back, _pic, next]:
		if c is Button:
			c.custom_minimum_size = Vector2(84, 100)
			c.size_flags_vertical = SIZE_SHRINK_CENTER
		row.add_child(c)
	_name = UiStyle.title("", 37, UiStyle.PEN)
	_style = UiStyle.label("", 27, UiStyle.PEN_RED)
	_hint = UiStyle.label("", 25, UiStyle.PEN)
	_hint.custom_minimum_size.y = 68
	for l: Label in [_name, _style, _hint]:
		col.add_child(l)
	_duel = UiStyle.button("DUEL", func() -> void:
		sfx.play(&"button")
		chosen.emit(shown))
	col.add_child(_duel)
	return card


func _browse(dir: int) -> void:
	sfx.play(&"button")
	_show(wrapi(shown + dir, 0, opponents.size()))


func _show(i: int) -> void:
	shown = i
	var o := opponents[i]
	var locked := i > Progress.beaten
	_rank.text = "Champion" if i == opponents.size() - 1 else "Wizard %d of %d" % [i + 1, opponents.size()]
	_pic.texture = load("res://art/sprites/%s_idle.webp" % o.sprite)
	_pic.modulate = Color(0.1, 0.08, 0.2) if locked else Color.WHITE
	_name.text = "???" if locked else o.display_name
	_style.text = "Locked" if locked else "%s  |  %s" % [o.title, o.style_name]
	_hint.text = "Beat %s first." % (opponents[Progress.beaten].display_name) if locked else o.style_hint
	_duel.disabled = locked
	_duel.text = "LOCKED" if locked else ("DUEL AGAIN" if i < Progress.beaten else "DUEL")
	_steps.queue_redraw()


func _draw_steps() -> void:
	var n := opponents.size()
	var gap := 50.0
	var x := _steps.size.x / 2.0 - gap * (n - 1) / 2.0
	_steps.draw_line(Vector2(x, 15), Vector2(x + gap * (n - 1), 15), UiStyle.PEN_DIM, 3.0)
	for i in n:
		var at := Vector2(x + i * gap, 15)
		if i == shown:
			_steps.draw_arc(at, 15.0, 0, TAU, 32, UiStyle.PEN_RED, 3.0, true)
		# A wax seal for every beaten wizard, an open circle for the others.
		_steps.draw_circle(at, 10.0, UiStyle.PEN_DIM)
		_steps.draw_circle(at, 8.0, Color(0.7, 0.1, 0.09) if i < Progress.beaten else (Color(0.98, 0.8, 0.4) if i == Progress.beaten else Color(0.85, 0.74, 0.53)))


func _daily_card() -> Control:
	var date := Daily.today()
	var o := opponents[Daily.opponent_index(date, opponents.size())]
	var t := Daily.twist(date)
	var done := Progress.daily_date == date
	var card := PanelContainer.new()
	card.add_theme_stylebox_override(&"panel", UiStyle.panel())
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 6)
	card.add_child(col)
	col.add_child(UiStyle.title("Daily duel, %s" % Daily.nice_date(date), 27))
	col.add_child(UiStyle.label("%s. %s: %s No curses." % [o.display_name, t.name, t.text], 24))
	if done:
		col.add_child(UiStyle.label("Your score: %d   Best ever: %d" % [Progress.daily_score, Progress.daily_best], 26, UiStyle.GOLD))
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 14)
	col.add_child(row)
	var play := UiStyle.button("PRACTISE" if done else "PLAY DAILY", func() -> void:
		sfx.play(&"button")
		daily_chosen.emit(), not done)
	row.add_child(play)
	if done:
		row.add_child(CopyButton.create("COPY SCORE", Progress.daily_share))
	for b: Button in row.get_children():
		b.custom_minimum_size.y = 72
		b.size_flags_horizontal = SIZE_EXPAND_FILL
	return card
