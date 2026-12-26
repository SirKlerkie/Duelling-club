class_name UiStyle
## Shared colours and widgets: brass, dark leather and parchment. The pictures come from tools/ui/build_ui.cjs.

const GOLD := Color(0.95, 0.79, 0.46)
const INK := Color(0.96, 0.92, 0.82)
const DIM := Color(0.76, 0.73, 0.68)
const MANA := Color(0.6, 0.78, 1)
const GOOD := Color(0.62, 0.95, 0.66)
## For text on parchment.
const PEN := Color(0.2, 0.11, 0.05)
const PEN_DIM := Color(0.37, 0.24, 0.12)
const PEN_RED := Color(0.52, 0.08, 0.06)
const PEN_GREEN := Color(0.1, 0.32, 0.16)

const TITLE_FONT := preload("res://art/fonts/title.tres")
const PAPER := preload("res://art/ui/paper.png")
const PANEL := preload("res://art/ui/panel.png")
const SLOT := preload("res://art/ui/slot.png")
const SLOT_LINE := preload("res://art/ui/slot_line.png")
const MEDAL := preload("res://art/ui/medal.png")
const GLOW := preload("res://art/ui/glow.png")
const DIVIDER := preload("res://art/ui/divider.png")
const BUTTON_GOLD := preload("res://art/ui/button_gold.png")
const BUTTON_DARK := preload("res://art/ui/button_dark.png")
const BUTTON_OFF := preload("res://art/ui/button_off.png")


static func plate(texture: Texture2D, corner: float, padding: float, tint := Color.WHITE) -> PlateBox:
	var b := PlateBox.new()
	b.texture = texture
	b.margin = corner
	b.tint = tint
	b.set_content_margin_all(padding)
	return b


static func paper(padding := 38.0) -> PlateBox:
	return plate(PAPER, 84.0, padding)


static func panel(padding := 24.0) -> PlateBox:
	return plate(PANEL, 66.0, padding)


## Background, margins and a centred column for a menu page.
static func page(on: Control, separation: int, light := 0.42) -> VBoxContainer:
	var hall := TextureRect.new()
	hall.texture = preload("res://art/sprites/arena.webp")
	hall.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	hall.modulate = Color(light, light, light * 1.12)
	var edge := TextureRect.new()
	edge.texture = preload("res://art/ui/vignette.png")
	for back: Control in [hall, Candles.new(), edge]:
		if back is TextureRect:
			back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		on.add_child(back)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, maxi(26, int((on.get_viewport_rect().size.x - 760.0) / 2.0)))
	margin.add_theme_constant_override("margin_top", 34)
	margin.add_theme_constant_override("margin_bottom", 22)
	on.add_child(margin)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override(&"separation", separation)
	margin.add_child(col)
	return col


## Light text gets a dark outline; dark text is for parchment and gets none.
static func label(text: String, size: int, color := INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", color)
	if color.get_luminance() > 0.4:
		l.add_theme_color_override(&"font_outline_color", Color(0.03, 0.03, 0.07))
		l.add_theme_constant_override(&"outline_size", 7)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func title(text: String, size: int, color := GOLD) -> Label:
	var l := label(text, size, color)
	l.add_theme_font_override(&"font", TITLE_FONT)
	return l


static func divider(tint := Color.WHITE) -> TextureRect:
	var t := TextureRect.new()
	t.texture = DIVIDER
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size.y = 32
	t.modulate = tint
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


static func button(text: String, on_press: Callable, gold := true) -> Button:
	var b := Button.new()
	dress_button(b, text, gold)
	b.pressed.connect(on_press)
	return b


static func dress_button(b: Button, text: String, gold: bool) -> void:
	b.text = text
	b.custom_minimum_size = Vector2(0, 84)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override(&"font", TITLE_FONT)
	b.add_theme_font_size_override(&"font_size", 30)
	for state: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color"]:
		b.add_theme_color_override(state, PEN if gold else GOLD)
	b.add_theme_color_override(&"font_disabled_color", DIM)
	var look := BUTTON_GOLD if gold else BUTTON_DARK
	b.add_theme_stylebox_override(&"normal", plate(look, 26.0, 14.0))
	b.add_theme_stylebox_override(&"hover", plate(look, 26.0, 14.0, Color(1.12, 1.12, 1.12)))
	b.add_theme_stylebox_override(&"pressed", plate(look, 26.0, 14.0, Color(0.78, 0.76, 0.74)))
	b.add_theme_stylebox_override(&"disabled", plate(BUTTON_OFF, 26.0, 14.0))


static func draw_glow(on: CanvasItem, center: Vector2, radius: float, color: Color) -> void:
	on.draw_texture_rect(GLOW, Rect2(center - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), false, color)


static func draw_plate(on: CanvasItem, texture: Texture2D, rect: Rect2, corner: float, tint := Color.WHITE) -> void:
	PlateBox.draw_plate(on.get_canvas_item(), texture, rect, corner, tint)


## Draws a rune (see RuneRecognizer) inside a square.
static func draw_rune(on: CanvasItem, rune: StringName, center: Vector2, size: float, color: Color, width := 6.0) -> void:
	var pts := RuneRecognizer.shape(rune)
	for i in pts.size():
		pts[i] = center + (pts[i] - Vector2(0.5, 0.5)) * size
	on.draw_polyline(pts, Color(color, color.a * 0.22), width * 2.6, true)   # magical glow
	on.draw_polyline(pts, color, width, true)
	for p in [pts[0], pts[pts.size() - 1]]:
		on.draw_circle(p, width / 2.0, color)
	if rune == &"up":
		on.draw_polyline(PackedVector2Array([pts[1] + Vector2(-size * 0.2, size * 0.24), pts[1], pts[1] + Vector2(size * 0.2, size * 0.24)]), color, width, true)
