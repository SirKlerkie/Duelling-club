class_name PlayersScreen
extends Control
## Members of the Duelling Club site. The computer plays them, each with an own look and style.

signal chosen(player: Dictionary)
signal leave

var opponents: Array[OpponentData]
var sfx: Sfx
var _rows: VBoxContainer
var _info: Label
var _random: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var col := UiStyle.page(self, 10, 0.32)
	col.add_child(UiStyle.title("Players", 46))
	_info = UiStyle.label("", 25)
	col.add_child(_info)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = SIZE_EXPAND_FILL
	_rows.add_theme_constant_override(&"separation", 10)
	scroll.add_child(_rows)
	_random = UiStyle.button("RANDOM PLAYER", func() -> void:
		sfx.play(&"button")
		chosen.emit(Players.random()))
	col.add_child(_random)
	col.add_child(UiStyle.button("BACK", func() -> void:
		sfx.play(&"button")
		leave.emit(), false))
	players_changed()


func players_changed() -> void:
	for c in _rows.get_children():
		c.queue_free()
	var beaten := 0
	for p in Players.list:
		_rows.add_child(_row(p))
		beaten += 1 if Progress.player_wins.has(p.id) else 0
	_random.visible = not Players.list.is_empty()
	if Players.list.is_empty():
		_info.text = "Here you duel other members. Everybody who signs up on the Duelling Club site appears here, and the computer plays them. Open the game on the site to see them."
	else:
		_info.text = "The computer plays them, harder with every win. Beaten: %d of %d" % [beaten, Players.list.size()]


func _row(player: Dictionary) -> Control:
	var o := Players.opponent(player, opponents)
	var wins: int = Progress.player_wins.get(player.id, 0)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override(&"panel", UiStyle.plate(UiStyle.SLOT, 20.0, 12.0))
	panel.mouse_filter = MOUSE_FILTER_PASS
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	panel.add_child(row)
	var pic := TextureRect.new()
	var bust := AtlasTexture.new()       # head and shoulders: the whole wizard is too small here
	bust.atlas = load("res://art/sprites/%s_idle.webp" % o.sprite)
	bust.region = Rect2(155, 40, 290, 335)
	pic.texture = bust
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2(90, 104)
	row.add_child(pic)
	var text := VBoxContainer.new()
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(text)
	var under := o.style_name + (", beaten %d×" % wins if wins > 0 else "")
	for l: Label in [UiStyle.label(o.display_name, 32), UiStyle.label(under, 24, UiStyle.GOLD if wins > 0 else UiStyle.DIM)]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		text.add_child(l)
	var duel := UiStyle.button("DUEL", func() -> void:
		sfx.play(&"button")
		chosen.emit(player))
	duel.custom_minimum_size = Vector2(136, 72)
	duel.add_theme_font_size_override(&"font_size", 25)
	duel.size_flags_vertical = SIZE_SHRINK_CENTER
	duel.mouse_filter = MOUSE_FILTER_PASS
	row.add_child(duel)
	return panel
