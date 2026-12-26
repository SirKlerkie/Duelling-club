class_name SpellScreen
extends Control
## The spellbook: what every spell does, and which four you take into a duel.

signal leave

const COLUMNS := 4
const KIND_NAMES := ["Always with you", "Damage: beats yellow", "Control: beats purple", "Force: beats red", "Curse: beats every colour"]

var sfx: Sfx
var shown: StringName = &""
var _loadout: Array[StringName] = []
var _tiles := {}
var _count: Label
var _title: Label
var _kind: Label
var _stats: Array[Label] = []
var _effects: Label
var _pick: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_loadout = Progress.loadout.duplicate()
	var col := UiStyle.page(self, 8, 0.32)
	col.add_child(UiStyle.title("Spellbook", 44))
	_count = UiStyle.label("", 24)
	col.add_child(_count)
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override(&"h_separation", 8)
	grid.add_theme_constant_override(&"v_separation", 8)
	col.add_child(grid)
	for id: StringName in SpellBook.CHOICE + [SpellBook.BASIC, SpellBook.SHIELD]:
		var tile := SpellTile.new(id, 124.0)
		tile.pressed.connect(_look.bind(id))
		_tiles[id] = tile
		grid.add_child(tile)
	col.add_child(_info_panel())
	col.add_child(UiStyle.button("DONE", _done))
	if shown == &"":
		shown = _loadout[0]
	_refresh()


func _info_panel() -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override(&"panel", UiStyle.paper(34.0))
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override(&"separation", 4)
	panel.add_child(lines)
	_title = UiStyle.title("", 32, UiStyle.PEN)
	_kind = UiStyle.label("", 24, UiStyle.PEN_RED)
	lines.add_child(_title)
	lines.add_child(_kind)
	var row := HBoxContainer.new()
	lines.add_child(row)
	for i in 3:
		var l := UiStyle.label("", 26, UiStyle.PEN)
		l.size_flags_horizontal = SIZE_EXPAND_FILL
		_stats.append(l)
		row.add_child(l)
	_effects = UiStyle.label("", 24, UiStyle.PEN_DIM)
	_effects.custom_minimum_size.y = 64
	_effects.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lines.add_child(_effects)
	_pick = UiStyle.button("", _toggle)
	_pick.custom_minimum_size.y = 64
	_pick.add_theme_font_size_override(&"font_size", 23)
	lines.add_child(_pick)
	return panel


func _look(id: StringName) -> void:
	sfx.play(&"button")
	shown = id
	_refresh()


func _toggle() -> void:
	sfx.play(&"button")
	if shown in _loadout:
		_loadout.erase(shown)
	elif _loadout.size() < SpellBook.SLOTS:
		_loadout.append(shown)
	_refresh()


func _done() -> void:
	sfx.play(&"button")
	Progress.loadout = SpellBook.clean_loadout(_loadout, Progress.open_spells())
	Progress.save_file()
	leave.emit()


func _refresh() -> void:
	var s := SpellBook.get_spell(shown)
	var is_open := Progress.is_open(shown)
	_title.text = s.display_name
	_kind.text = KIND_NAMES[s.kind]
	_kind.add_theme_color_override(&"font_color", SpellTile.KIND_INKS[s.kind])
	_stats[0].text = "No damage" if s.shield_time > 0.0 else "Damage %s" % s.damage_text()
	_stats[1].text = "%d MP" % roundi(s.cost)
	_stats[2].text = "Shield" if s.shield_time > 0.0 else "%s bolt" % s.speed_text()
	_effects.text = "\n".join(s.effects())
	if not is_open:
		_pick.text = "%s  (%d/%d)" % [Challenges.text(s), Progress.count(s.challenge), s.goal]
	elif s.kind == SpellData.Kind.NONE:
		_pick.text = "ALWAYS WITH YOU"
	elif shown in _loadout:
		_pick.text = "TAKE OUT"
	else:
		_pick.text = "CHOOSE" if _loadout.size() < SpellBook.SLOTS else "TAKE A SPELL OUT FIRST"
	_pick.disabled = not is_open or s.kind == SpellData.Kind.NONE or (shown not in _loadout and _loadout.size() >= SpellBook.SLOTS)
	_count.text = "%d of %d chosen, %d of %d unlocked" % [_loadout.size(), SpellBook.SLOTS, Progress.open_spells().size(), SpellBook.CHOICE.size()]
	for id: StringName in _tiles:
		_tiles[id].chosen = id in _loadout
		_tiles[id].looked_at = id == shown
		_tiles[id].queue_redraw()
