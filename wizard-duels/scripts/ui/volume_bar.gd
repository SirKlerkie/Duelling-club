class_name VolumeBar
extends Control
## A brass slider for a finger: 0 to 100% in steps of 5%. Tap or drag anywhere on it.

signal moved(value: float)
signal let_go

const BAR := preload("res://art/ui/bar.png")
const STEP := 0.05
const HANDLE := 58.0

var value := 1.0
var lit := true: ## grey when the sound is off
	set(on):
		lit = on
		queue_redraw()
var _held := false


func _init(start: float) -> void:
	value = start
	custom_minimum_size.y = 72
	mouse_filter = MOUSE_FILTER_STOP


func _gui_input(event: InputEvent) -> void:
	# Fingers arrive here as mouse events too, so one kind is enough.
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_held = event.pressed
		if _held:
			_move_to(event.position.x)
		else:
			let_go.emit()
	elif event is InputEventMouseMotion and _held:
		_move_to(event.position.x)


func _move_to(x: float) -> void:
	var fresh := snappedf(clampf((x - HANDLE / 2.0) / (size.x - HANDLE), 0.0, 1.0), STEP)
	if not is_equal_approx(fresh, value):
		value = fresh
		queue_redraw()
	moved.emit(value)


func _draw() -> void:
	var bar := Rect2(HANDLE / 2.0, size.y / 2.0 - 10.0, size.x - HANDLE, 20.0)
	PlateBox.draw_plate(get_canvas_item(), BAR, bar.grow(5), 12.0, Color.WHITE, 30.0 / BAR.get_height())
	var color := Color(0.95, 0.72, 0.28) if lit else Color(0.45, 0.43, 0.42)
	var w := bar.size.x * value
	if w > 1.0:
		var a := bar.position
		draw_polygon(PackedVector2Array([a, a + Vector2(w, 0), a + Vector2(w, bar.size.y), a + Vector2(0, bar.size.y)]),
				PackedColorArray([color.lightened(0.3), color.lightened(0.3), color.darkened(0.3), color.darkened(0.3)]))
	var middle := bar.position + Vector2(w, bar.size.y / 2.0)
	draw_texture_rect(UiStyle.MEDAL, Rect2(middle - Vector2.ONE * HANDLE / 2.0, Vector2.ONE * HANDLE), false, Color.WHITE if lit else Color(0.7, 0.7, 0.7))
