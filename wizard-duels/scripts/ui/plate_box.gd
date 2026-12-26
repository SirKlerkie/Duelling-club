class_name PlateBox
extends StyleBox
## A frame from art/ui (made by tools/ui/build_ui.cjs). The pictures are twice as large as in the game, so they
## stay sharp on phones; the corners keep their shape and the rest stretches.

var texture: Texture2D
var margin := 24.0   ## size of the corners in the game
var tint := Color.WHITE


func _draw(to: RID, rect: Rect2) -> void:
	draw_plate(to, texture, rect, margin, tint)


static func draw_plate(to: RID, tex: Texture2D, rect: Rect2, corner: float, color := Color.WHITE, scale := 0.5) -> void:
	var from := tex.get_size()
	var m := minf(corner, minf(rect.size.x, rect.size.y) / 2.0)
	var c := corner / scale   # the corner in pixels of the picture
	var x := [rect.position.x, rect.position.x + m, rect.end.x - m, rect.end.x]
	var y := [rect.position.y, rect.position.y + m, rect.end.y - m, rect.end.y]
	var u := [0.0, c, from.x - c, from.x]
	var v := [0.0, c, from.y - c, from.y]
	for i in 3:
		for k in 3:
			var part := Rect2(x[i], y[k], x[i + 1] - x[i], y[k + 1] - y[k])
			if part.has_area():
				tex.draw_rect_region(to, part, Rect2(u[i], v[k], u[i + 1] - u[i], v[k + 1] - v[k]), color)
