class_name Candles
extends Control
## Candles that float behind the menus.

const CANDLE := preload("res://art/ui/candle.png")
## x and y on the screen (0-1) and size of every candle.
const PLACES := [Vector3(0.06, 0.1, 0.8), Vector3(0.19, 0.03, 0.55), Vector3(0.93, 0.08, 0.75), Vector3(0.82, 0.02, 0.5),
	Vector3(0.03, 0.3, 0.6), Vector3(0.97, 0.27, 0.65), Vector3(0.12, 0.42, 0.45), Vector3(0.89, 0.4, 0.45)]

var _clock := 0.0


func _process(delta: float) -> void:
	_clock += delta
	queue_redraw()


func _draw() -> void:
	for i in PLACES.size():
		var p: Vector3 = PLACES[i]
		var dims := CANDLE.get_size() / 2.0 * p.z
		var at := Vector2(p.x * size.x, p.y * size.y + sin(_clock * 0.8 + i * 1.7) * 9.0)
		var light := 0.86 + 0.08 * sin(_clock * 7.0 + i * 2.3) + 0.05 * sin(_clock * 11.3 + i)
		draw_texture_rect(CANDLE, Rect2(at - Vector2(dims.x / 2.0, 0), dims), false, Color(light, light, light))
