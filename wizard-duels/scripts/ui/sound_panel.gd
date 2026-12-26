class_name SoundPanel
extends ColorRect
## Sound settings on a sheet of parchment, over the start screen or a paused duel.

signal closed

## Which volume, its name, and the sound you hear when you let go of the slider.
const ROWS := [
	[&"all", "Volume", &"cast"],
	[&"duel", "Spells and duels", &"hit"],
	[&"menu", "Buttons", &"button"],
]

var _sfx: Sfx
var _switch: Button
var _bars: Array[VolumeBar] = []


func _init(sfx: Sfx) -> void:
	_sfx = sfx


func _ready() -> void:
	color = Color(0.02, 0.02, 0.05, 0.8)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 650
	panel.add_theme_stylebox_override(&"panel", UiStyle.paper(52.0))
	center.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 10)
	panel.add_child(col)
	col.add_child(UiStyle.title("Sound", 50, UiStyle.PEN))
	_switch = UiStyle.button("", _on_switch, false)
	col.add_child(_switch)
	for row: Array in ROWS:
		_add_row(col, row[0], row[1], row[2])
	var gap := Control.new()
	gap.custom_minimum_size.y = 8
	col.add_child(gap)
	col.add_child(UiStyle.button("DONE", _close))
	_show_switch()


func _add_row(col: VBoxContainer, which: StringName, text: String, sample: StringName) -> void:
	var line := HBoxContainer.new()
	col.add_child(line)
	var label := UiStyle.label(text, 30, UiStyle.PEN)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.size_flags_horizontal = SIZE_EXPAND_FILL
	line.add_child(label)
	var number := UiStyle.label("", 30, UiStyle.PEN)
	number.autowrap_mode = TextServer.AUTOWRAP_OFF
	line.add_child(number)
	var bar := VolumeBar.new(Progress.volume[which])
	number.text = "%d%%" % roundi(bar.value * 100.0)
	bar.moved.connect(func(value: float) -> void:
		Progress.volume[which] = value
		number.text = "%d%%" % roundi(value * 100.0)
		if not Progress.sound:   # who moves a slider wants to hear something
			Progress.sound = true
			_show_switch())
	bar.let_go.connect(func() -> void:
		Progress.save_file()
		_sfx.play(sample))
	col.add_child(bar)
	_bars.append(bar)


func _on_switch() -> void:
	Progress.sound = not Progress.sound
	Progress.save_file()
	_show_switch()
	_sfx.play(&"button")


func _show_switch() -> void:
	_switch.text = "SOUND: ON" if Progress.sound else "SOUND: OFF"
	for bar in _bars:
		bar.lit = Progress.sound


func _close() -> void:
	_sfx.play(&"button")
	closed.emit()
	queue_free()
