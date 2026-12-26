class_name RuneRecognizer
## Turns a finger stroke into a move or a rune.
## Straight strokes are swipes; other shapes are compared with templates (the "$1" method,
## but without free rotation, because ^ and V differ only by rotation).

const POINTS := 32
const MIN_LENGTH := 50.0        ## shorter = a tap, ignored
const STRAIGHT := 0.9           ## distance / path length from which a stroke is a swipe
const MIN_SCORE := 0.7
const MIN_SCORE_STAR := 0.62    ## long and hard to draw, so be kind
const MAX_TILT := 20.0          ## degrees a rune may be drawn crooked

const SHAPES := {
	&"up": [Vector2(0.5, 1), Vector2(0.5, 0)],
	&"down": [Vector2(0.5, 0), Vector2(0.5, 1)],
	&"caret": [Vector2(0, 1), Vector2(0.5, 0), Vector2(1, 1)],
	&"vee": [Vector2(0, 0), Vector2(0.5, 1), Vector2(1, 0)],
	&"zigzag": [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)],
	&"snake": [Vector2(1, 0), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)],
	&"seven": [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1)],
	&"corner": [Vector2(0, 0), Vector2(0, 1), Vector2(1, 1)],
	&"mountains": [Vector2(0, 1), Vector2(0.25, 0), Vector2(0.5, 1), Vector2(0.75, 0), Vector2(1, 1)],
	&"waves": [Vector2(0, 0), Vector2(0.25, 1), Vector2(0.5, 0), Vector2(0.75, 1), Vector2(1, 0)],
	&"cup": [Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)],
	&"left_hook": [Vector2(1, 0), Vector2(0, 0.5), Vector2(1, 1)],
	&"right_hook": [Vector2(0, 0), Vector2(1, 0.5), Vector2(0, 1)],
	&"gate": [Vector2(0, 1), Vector2(0, 0), Vector2(1, 1), Vector2(1, 0)],
	&"fish": [Vector2(0, 0), Vector2(1, 1), Vector2(1, 0), Vector2(0, 1)],
	&"star": [Vector2(0.2, 1), Vector2(0.5, 0), Vector2(0.8, 1), Vector2(0, 0.38), Vector2(1, 0.38), Vector2(0.2, 1)],
}
static var _templates: Array = []


## Returns left, right, a rune, or "" when nothing fits. Only the runes in allowed can come out,
## which makes sloppy drawing easier to read.
static func recognize(stroke: PackedVector2Array, allowed: Array = []) -> StringName:
	var length := _length(stroke)
	if stroke.size() < 2 or length < MIN_LENGTH:
		return &""
	var d := stroke[stroke.size() - 1] - stroke[0]
	if d.length() / length >= STRAIGHT:
		if absf(d.x) > absf(d.y):
			return &"right" if d.x > 0.0 else &"left"
		var straight := &"up" if d.y < 0.0 else &"down"
		return straight if allowed.is_empty() or straight in allowed else &""
	if _templates.is_empty():
		_build_templates()
	var best := &""
	var best_score := 0.0
	for tilt in [-MAX_TILT, -MAX_TILT / 2.0, 0.0, MAX_TILT / 2.0, MAX_TILT]:
		var pts := _normalize(stroke, deg_to_rad(tilt))
		for t in _templates:
			if not allowed.is_empty() and t[0] not in allowed:
				continue
			var score := _score(pts, t[1])
			if score > best_score:
				best_score = score
				best = t[0]
	return best if best_score >= (MIN_SCORE_STAR if best == &"star" else MIN_SCORE) else &""


## A short touch, not meant as a rune or a swipe.
static func is_tap(stroke: PackedVector2Array) -> bool:
	return stroke.size() < 2 or _length(stroke) < MIN_LENGTH


## Points of a rune in a 0..1 square, for drawing it on screen.
static func shape(rune: StringName) -> PackedVector2Array:
	if rune == &"circle":
		return _circle(0.0, 1.0)
	if rune == &"spiral":
		return _spiral()
	return PackedVector2Array(SHAPES.get(rune, []))


static func _build_templates() -> void:
	for rune: StringName in SHAPES.keys() + [&"spiral"]:
		if rune in [&"up", &"down"]:
			continue
		var pts := shape(rune)
		if pts[0].distance_to(pts[pts.size() - 1]) < 0.01:
			# Closed runes may start at any corner.
			for i in pts.size() - 1:
				var turned := pts.slice(i, pts.size() - 1) + pts.slice(0, i + 1)
				_add_both_ways(rune, turned)
		else:
			_add_both_ways(rune, pts)
	for i in 12:
		_add_both_ways(&"circle", _circle(TAU * i / 12.0, 1.0))


static func _add_both_ways(rune: StringName, pts: PackedVector2Array) -> void:
	_templates.append([rune, _normalize(pts, 0.0)])
	pts.reverse()
	_templates.append([rune, _normalize(pts, 0.0)])


static func _spiral() -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 41:
		var k := i / 40.0
		out.append(Vector2(0.5, 0.5) + Vector2.from_angle(TAU * 2.0 * k) * lerpf(0.5, 0.06, k))
	return out


static func _circle(start: float, dir: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in POINTS + 1:
		out.append(Vector2(0.5, 0.5) + Vector2.from_angle(start + dir * TAU * i / POINTS) * 0.5)
	return out


static func _length(p: PackedVector2Array) -> float:
	var sum := 0.0
	for i in range(1, p.size()):
		sum += p[i].distance_to(p[i - 1])
	return sum


static func _normalize(stroke: PackedVector2Array, angle: float) -> PackedVector2Array:
	var pts := _resample(stroke)
	var box := Rect2(pts[0].rotated(angle), Vector2.ZERO)
	for i in pts.size():
		pts[i] = pts[i].rotated(angle)
		box = box.expand(pts[i])
	var size := Vector2(maxf(box.size.x, 1e-4), maxf(box.size.y, 1e-4))
	var center := Vector2.ZERO
	for i in pts.size():
		pts[i] = (pts[i] - box.position) / size
		center += pts[i]
	center /= pts.size()
	for i in pts.size():
		pts[i] -= center
	return pts


static func _resample(p: PackedVector2Array) -> PackedVector2Array:
	var gap := _length(p) / (POINTS - 1)
	var out := PackedVector2Array([p[0]])
	var prev := p[0]
	var walked := 0.0
	var i := 1
	while i < p.size() and out.size() < POINTS:
		var d := prev.distance_to(p[i])
		if d > 0.0 and walked + d >= gap:
			prev = prev.lerp(p[i], (gap - walked) / d)
			out.append(prev)
			walked = 0.0
		else:
			walked += d
			prev = p[i]
			i += 1
	while out.size() < POINTS:
		out.append(p[p.size() - 1])
	return out


static func _score(a: PackedVector2Array, b: PackedVector2Array) -> float:
	var sum := 0.0
	for i in POINTS:
		sum += a[i].distance_to(b[i])
	return 1.0 - sum / POINTS / (0.5 * sqrt(2.0))
