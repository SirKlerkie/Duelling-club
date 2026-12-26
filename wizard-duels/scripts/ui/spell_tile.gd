class_name SpellTile
extends Button
## A spell with its rune, name, damage and mana. Used on the start screen and in the spellbook.

const NAME_SIZE_MIN := 20   ## smaller is hard to read on a phone: use two lines
## The same colours as ink on parchment.
const KIND_INKS := [Color(0.25, 0.25, 0.4), Color(0.6, 0.1, 0.06), Color(0.46, 0.31, 0.02), Color(0.36, 0.14, 0.56), Color(0.08, 0.36, 0.12)]
const KIND_COLORS := [Color(0.65, 0.65, 0.85), Color(1, 0.42, 0.32), Color(1, 0.84, 0.3), Color(0.76, 0.5, 1), Color(0.4, 1, 0.45)]

var spell: SpellData
var chosen := false
var looked_at := false


func _init(id: StringName, height := 128.0) -> void:
	spell = SpellBook.get_spell(id)
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(0, height)
	size_flags_horizontal = SIZE_EXPAND_FILL
	for look: StringName in [&"normal", &"hover", &"pressed"]:
		add_theme_stylebox_override(look, StyleBoxEmpty.new())


func _draw() -> void:
	var is_open := Progress.is_open(spell.id)
	var kind_color: Color = KIND_COLORS[spell.kind]
	var area := Rect2(Vector2.ZERO, size)
	var rune_at := Vector2(size.x / 2.0, size.y * 0.31)
	UiStyle.draw_plate(self, UiStyle.SLOT, area, 20.0)
	if is_open:
		UiStyle.draw_glow(self, rune_at, size.y * 0.46, Color(kind_color, 0.75 if chosen else 0.3))
	if chosen or looked_at:
		UiStyle.draw_plate(self, UiStyle.SLOT_LINE, area, 20.0, Color.WHITE if looked_at else Color(1, 0.8, 0.36))
	UiStyle.draw_rune(self, spell.rune, rune_at, size.y * 0.34, spell.color if is_open else Color(0.5, 0.49, 0.5), 6.0)
	var ink := UiStyle.INK if is_open else UiStyle.DIM
	if _width(spell.display_name, NAME_SIZE_MIN) <= size.x - 26.0:
		_line(spell.display_name, size.y - 38.0, 23, ink)
	else:
		_line(spell.name_lines[0], size.y - 48.0, 21, ink)
		_line(spell.name_lines[1], size.y - 30.0, 21, ink)
	if is_open:
		var what := "blocks" if spell.shield_time > 0.0 else "%d dmg" % roundi(spell.total_damage())
		_line("%s  %d MP" % [what, roundi(spell.cost)], size.y - 14.0, 20, UiStyle.MANA)
		return
	var bar := Rect2(14, size.y - 22.0, size.x - 28.0, 8)
	var part := float(Progress.count(spell.challenge)) / spell.goal
	draw_style_box(_bar_box(Color(0.02, 0.02, 0.05)), bar)
	if part > 0.03:
		draw_style_box(_bar_box(UiStyle.GOLD), Rect2(bar.position, Vector2(bar.size.x * part, 8)))
	# A small lock in the corner.
	var at := Vector2(size.x - 26.0, 27.0)
	draw_arc(at, 7.0, PI, TAU, 12, UiStyle.DIM, 3.0, true)
	draw_rect(Rect2(at + Vector2(-10, 0), Vector2(20, 14)), UiStyle.DIM)


func _bar_box(color: Color) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = color
	b.set_corner_radius_all(4)
	return b


func _line(text: String, y: float, font_size: int, color: Color) -> void:
	while font_size > 11 and _width(text, font_size) > size.x - 24.0:
		font_size -= 1
	draw_string(get_theme_default_font(), Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, color)


func _width(text: String, font_size: int) -> float:
	return get_theme_default_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
