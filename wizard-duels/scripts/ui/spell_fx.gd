class_name SpellFx
extends Control
## All light in a duel: flying spells, impacts, shields and sparks. Everything comes from one sheet
## (art/fx/effects.png, made by tools/fx/build_fx.py) and is added to the picture, so bright things glow.
## The colour of a spell is also its meaning (red, yellow, purple, green), so every effect keeps it.

## The cells of the sheet, in reading order.
enum Cell { GLOW, CORE, RING, FLAME, MIST, STAR, STREAK, SHARD, FROST, CIRCLE, LIGHTNING, LIGHTNING2, EMBER, CRESCENT, DOME, SWIRL }

const SHEET := preload("res://art/fx/effects.png")
const CELL := 256.0
## The floor is seen at an angle.
const FLAT := 0.38
const MAX_PARTICLES := 240
## Slower phones get fewer sparks: below 1 when frames take longer than this.
const SLOW_FRAME := 0.024
const LEAST_DETAIL := 0.35
const WHITE_HOT := Color(1, 0.96, 0.86)
const FROST_BLUE := Color(0.62, 0.86, 1)

class Particle:
	var cell: int
	var pos: Vector2
	var vel := Vector2.ZERO
	var drag := 0.0
	var gravity := 0.0
	var size_from: float
	var size_to: float
	var stretch := 1.0     ## width compared to the length
	var angle := 0.0
	var spin := 0.0
	var follow := false    ## points the way it flies
	var flat := 1.0
	var age := 0.0         ## below 0 = waits
	var life: float
	var color: Color

## Draws what is there every frame (bolts, shields); set by the duel screen.
var draw_scene := Callable()
var detail := 1.0
var _particles: Array[Particle] = []
var _frame := 0.016


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = add


func count() -> int:
	return _particles.size()


func _process(delta: float) -> void:
	_frame = lerpf(_frame, minf(delta, 0.1), 0.05)
	detail = clampf(detail + (0.2 if _frame < SLOW_FRAME else -0.6) * delta, LEAST_DETAIL, 1.0)
	var kept: Array[Particle] = []
	for p in _particles:
		p.age += delta
		if p.age >= p.life:
			continue
		if p.age > 0.0:
			p.vel *= maxf(0.0, 1.0 - p.drag * delta)
			p.vel.y += p.gravity * delta
			p.pos += p.vel * delta
			p.angle += p.spin * delta
		kept.append(p)
	_particles = kept
	queue_redraw()


func _draw() -> void:
	if draw_scene.is_valid():
		draw_scene.call()
	for p in _particles:
		if p.age < 0.0:
			continue
		var k := p.age / p.life
		var length := lerpf(p.size_from, p.size_to, 1.0 - (1.0 - k) * (1.0 - k))
		var angle := p.vel.angle() + PI / 2.0 if p.follow else p.angle
		quad(p.cell, p.pos, Vector2(length * p.stretch, length), angle, Color(p.color, p.color.a * minf(1.0, (1.0 - k) * 1.8)), p.flat)


## One picture of the sheet, turned and then (for the floor) flattened.
func quad(cell: int, pos: Vector2, dims: Vector2, angle: float, color: Color, flat := 1.0) -> void:
	var c := cos(angle)
	var s := sin(angle)
	draw_set_transform_matrix(Transform2D(Vector2(c, s * flat) * dims.x, Vector2(-s, c * flat) * dims.y, pos))
	draw_texture_rect_region(SHEET, Rect2(-0.5, -0.5, 1, 1), Rect2((cell % 4) * CELL, floorf(cell / 4.0) * CELL, CELL, CELL), color)


func dot(cell: int, pos: Vector2, size_now: float, color: Color, angle := 0.0) -> void:
	quad(cell, pos, Vector2(size_now, size_now), angle, color)


# --- particles ---

func add(cell: int, pos: Vector2, life: float, size_from: float, size_to: float, color: Color) -> Particle:
	var p := Particle.new()
	p.cell = cell
	p.pos = pos
	p.life = life
	p.size_from = size_from
	p.size_to = size_to
	p.color = color
	if _particles.size() >= MAX_PARTICLES:
		_particles.pop_front()
	_particles.append(p)
	return p


## Fewer on slow phones, but never nothing.
func _amount(n: float) -> int:
	return maxi(1, roundi(n * detail))


func sparks(pos: Vector2, color: Color, n: int, speed: float, s: float, cell := Cell.EMBER) -> void:
	for i in _amount(n):
		var p := add(cell, pos, randf_range(0.3, 0.75), randf_range(10, 24) * s, 3.0 * s, color.lerp(WHITE_HOT, randf() * 0.5))
		p.vel = Vector2.from_angle(randf() * TAU) * speed * s * randf_range(0.25, 1.0)
		p.drag = 2.2
		p.gravity = 260.0 * s
		if cell == Cell.EMBER and i % 2 == 0:
			p.cell = Cell.STREAK
			p.follow = true
			p.stretch = 0.6
			p.size_from *= 2.6


## Puffs of light that spread out slowly.
func mist(pos: Vector2, color: Color, n: int, spread: float, s: float) -> void:
	for i in _amount(n):
		var p := add(Cell.MIST, pos + Vector2.from_angle(randf() * TAU) * spread * 0.4 * s, randf_range(0.5, 0.95), 70 * s, randf_range(150, 230) * s, Color(color, 0.32))
		p.vel = Vector2.from_angle(randf() * TAU) * spread * s
		p.angle = randf() * TAU
		p.spin = randf_range(-1.5, 1.5)
		p.drag = 1.5


func flames(pos: Vector2, color: Color, n: int, spread: float, s: float) -> void:
	for i in _amount(n):
		var p := add(Cell.FLAME, pos + Vector2(randf_range(-spread, spread), randf_range(-spread, spread) * 0.6) * s, randf_range(0.28, 0.55), randf_range(60, 110) * s, randf_range(90, 150) * s, Color(color, 0.75))
		p.vel = Vector2(randf_range(-30, 30), randf_range(-170, -80)) * s
		p.angle = randf_range(-0.35, 0.35)
		p.stretch = 0.8 if randf() < 0.5 else -0.8


## A ring that races outward; flat = over the floor.
func ring(pos: Vector2, color: Color, size_to: float, life: float, flat := 1.0, wait := 0.0) -> void:
	var p := add(Cell.RING, pos, life, size_to * 0.12, size_to, color)
	p.flat = flat
	p.age = -wait


func flash(pos: Vector2, color: Color, size_now: float, life := 0.22) -> void:
	add(Cell.GLOW, pos, life, size_now, size_now * 1.25, color)


func lightning(pos: Vector2, color: Color, length: float, angle: float, wait := 0.0) -> void:
	for tint: Color in [color, Color(WHITE_HOT, 0.6)]:
		var p := add(Cell.LIGHTNING if randf() < 0.5 else Cell.LIGHTNING2, pos, 0.24, length, length * 1.05, tint)
		p.angle = angle
		p.stretch = 0.7
		p.age = -wait


func circle(pos: Vector2, color: Color, size_from: float, size_to: float, life: float, flat := 1.0) -> void:
	var p := add(Cell.CIRCLE, pos, life, size_from, size_to, color)
	p.spin = 2.0
	p.flat = flat


# --- a spell from wand to target ---

## Light gathers at the wand while a rune glows: k goes from 0 to 1.
func gather(wand: Vector2, feet: Vector2, spell: SpellData, k: float, clock: float, s: float) -> void:
	quad(Cell.CIRCLE, feet, Vector2.ONE * (150 + 130 * k) * s, clock * 1.4, Color(spell.color, 0.25 + 0.55 * k), FLAT)
	dot(Cell.GLOW, wand, (60 + 130 * k) * s, Color(spell.color, 0.9))
	dot(Cell.CORE, wand, (16 + 34 * k + 6 * sin(clock * 30.0)) * s, WHITE_HOT)


func gather_sparks(wand: Vector2, spell: SpellData, s: float, delta: float) -> void:
	if randf() < 34.0 * detail * delta:
		var away := Vector2.from_angle(randf() * TAU) * randf_range(60, 110) * s
		var p := add(Cell.EMBER, wand + away, 0.32, 14 * s, 5 * s, spell.color)
		p.vel = -away / 0.34


func cast(wand: Vector2, spell: SpellData, s: float) -> void:
	flash(wand, spell.color, 210 * s)
	circle(wand, Color(spell.color, 0.9), 40 * s, 190 * s, 0.34)
	sparks(wand, spell.color, 9, 330, s)


## The flying spell. heading = the way it flies, as an angle for pictures that point up.
func bolt(spell: SpellData, pos: Vector2, floor_pos: Vector2, heading: float, s: float, clock: float) -> void:
	var c := spell.color
	var back := Vector2.from_angle(heading + PI / 2.0) * s
	var beat := 1.0 + 0.08 * sin(clock * 22.0)
	quad(Cell.GLOW, floor_pos, Vector2.ONE * 230 * s, 0.0, Color(c, 0.4), FLAT)   # light on the carpet
	dot(Cell.GLOW, pos, 210 * s * beat, Color(1, 0.8, 0.3, 0.7) if spell.id == &"ice" else Color(c, 0.55))
	match spell.id:
		&"fire", &"blast", &"bomb":
			var big := 1.35 if spell.id == &"bomb" else (0.85 if spell.id == &"blast" else 1.0)
			for i in 3:
				var sway := sin(clock * 19.0 + i * 2.1) * 0.2
				quad(Cell.FLAME, pos + back * (34 + 10 * i) * big, Vector2(105 - 18 * i, (150 + 34 * i) * beat) * s * big, heading + PI + sway + PI, Color(c.lerp(Color(1, 0.6, 0.2), i * 0.22), 0.72))
			dot(Cell.CORE, pos, 96 * s * big * beat, Color(1, 0.4, 0.2))
			dot(Cell.CORE, pos, 46 * s * big, WHITE_HOT)
			if spell.id == &"bomb":
				dot(Cell.RING, pos, 130 * s * beat, Color(c, 0.8))
			for i in (3 if spell.id == &"bomb" else (2 if spell.id == &"blast" else 0)):
				var turn := clock * 11.0 + i * TAU / (3.0 if spell.id == &"bomb" else 2.0)
				dot(Cell.EMBER, pos + Vector2(cos(turn), sin(turn) * 0.7) * 58 * s * big, 32 * s, Color(1, 0.8, 0.4))
		&"slash":
			for i in 3:
				quad(Cell.CRESCENT, pos + back * 30 * i, Vector2(140 - 24 * i, 100) * s, heading + sin(clock * 26.0 + i) * 0.12, Color(c, 0.95 - 0.28 * i))
			quad(Cell.CRESCENT, pos, Vector2(112, 62) * s, heading, WHITE_HOT)
		&"disarm":
			quad(Cell.STREAK, pos + back * 70, Vector2(95, 190) * s, heading, c)
			quad(Cell.LIGHTNING if int(clock * 24.0) % 2 else Cell.LIGHTNING2, pos + back * 60, Vector2(90, 190) * s, heading, Color(c, 0.9))
			dot(Cell.STAR, pos, 170 * s * beat, WHITE_HOT, clock * 7.0)
		&"ice":
			quad(Cell.STREAK, pos + back * 66, Vector2(90, 170) * s, heading, Color(c, 0.7))
			dot(Cell.FROST, pos, 140 * s, c, clock * 3.0)
			quad(Cell.SHARD, pos, Vector2(105, 135) * s, heading, c)
			for i in 2:
				quad(Cell.SHARD, pos + back.rotated(PI / 2.0 * (1 if i else -1)) * 38 + back * 26, Vector2(48, 66) * s, heading + (0.3 if i else -0.3), Color(FROST_BLUE, 0.9))
		&"lift":
			dot(Cell.SWIRL, pos, 170 * s, c, clock * 9.0)
			dot(Cell.CORE, pos, 54 * s, WHITE_HOT)
			for i in 4:
				var turn := clock * 6.0 + i * TAU / 4.0
				dot(Cell.STAR, pos + Vector2(cos(turn), sin(turn)) * 62 * s, 50 * s, c)
		&"slow":
			dot(Cell.CIRCLE, pos, 160 * s, c, -clock * 1.5)
			for hand in [Vector3(26, 78, 7.0), Vector3(30, 54, 1.2)]:   # the hands of a clock
				var turn: float = clock * hand.z
				quad(Cell.SHARD, pos + Vector2.from_angle(turn - PI / 2.0) * hand.y * 0.42 * s, Vector2(hand.x, hand.y) * s, turn, WHITE_HOT)
		&"morph":
			dot(Cell.SWIRL, pos, 185 * s * beat, c, -clock * 8.0)
			dot(Cell.SWIRL, pos, 120 * s, Color(1, 0.55, 0.3), clock * 12.0)
			dot(Cell.STAR, pos, 110 * s, WHITE_HOT, clock * 4.0)
		&"push", &"slam":
			for i in 3:
				quad(Cell.RING, pos + back * 34 * i, Vector2(150 - 32 * i, 84 - 18 * i) * s * beat, heading, Color(c, 1.0 - 0.25 * i))
			quad(Cell.CRESCENT, pos - back * 14, Vector2(150, 110) * s, heading, Color(c, 0.95))
			dot(Cell.CORE, pos, (72 if spell.id == &"slam" else 44) * s, WHITE_HOT)
		&"pull":
			dot(Cell.SWIRL, pos, 190 * s, c, -clock * 10.0)
			dot(Cell.RING, pos, (150 - fmod(clock * 220.0, 110.0)) * s, Color(c, 0.8))
			dot(Cell.CORE, pos, 50 * s, WHITE_HOT)
		&"flip":
			for i in 2:
				quad(Cell.CRESCENT, pos + Vector2.from_angle(clock * 13.0 + i * PI - PI / 2.0) * 22 * s, Vector2(130, 110) * s, clock * 13.0 + i * PI, c)
			dot(Cell.CORE, pos, 46 * s, WHITE_HOT)
		&"pain", &"doom":
			var big := 1.45 if spell.id == &"doom" else 1.0
			quad(Cell.STREAK, pos + back * 80 * big, Vector2(130, 230) * s * big, heading, Color(c, 0.8))
			for i in 3:
				var jump := int(clock * 20.0) * 7 + i * 13
				quad(Cell.LIGHTNING if jump % 2 else Cell.LIGHTNING2, pos + back * 50 * big, Vector2(120 if jump % 3 else -120, 210) * s * big, heading + (jump % 7 - 3) * 0.09, Color(c.lerp(WHITE_HOT, 0.3 if i == 0 else 0.0), 0.9))
			if spell.id == &"doom":
				dot(Cell.CIRCLE, pos, 250 * s * beat, Color(c, 0.7), clock * 2.0)
				dot(Cell.STAR, pos, 260 * s * beat, c, clock * 0.8)
			dot(Cell.CORE, pos, 74 * s * big, Color(0.85, 1, 0.86))
		&"confuse":
			dot(Cell.MIST, pos, 210 * s, Color(c, 0.6), clock * 2.0)
			dot(Cell.SWIRL, pos, 165 * s, c, clock * 7.0)
			dot(Cell.CORE, pos, 44 * s, Color(0.9, 1, 0.9))
		_:
			quad(Cell.STREAK, pos + back * 52, Vector2(70, 140) * s, heading, c)
			dot(Cell.STAR, pos, 105 * s * beat, c, clock * 5.0)
			dot(Cell.CORE, pos, 40 * s, WHITE_HOT)


## What a flying spell leaves behind.
func trail(spell: SpellData, pos: Vector2, s: float, delta: float) -> void:
	if randf() > 42.0 * detail * delta:
		return
	var p: Particle
	match spell.kind:
		SpellData.Kind.DAMAGE:
			if spell.id in [&"fire", &"bomb"] and randf() < 0.45:
				p = add(Cell.MIST, pos, 0.5, 46 * s, 110 * s, Color(spell.color, 0.3))
				p.spin = randf_range(-2, 2)
			else:
				p = add(Cell.EMBER, pos, 0.45, 20 * s, 4 * s, Color(1, 0.7, 0.35))
			p.vel = Vector2(randf_range(-50, 50), randf_range(-60, 10)) * s
		SpellData.Kind.CONTROL:
			p = add(Cell.FROST if spell.id == &"ice" else Cell.STAR, pos + Vector2(randf_range(-26, 26), randf_range(-26, 26)) * s, 0.55, 46 * s, 10 * s, FROST_BLUE if spell.id == &"ice" else spell.color)
			p.spin = 3.0
			p.gravity = 90.0 * s
		SpellData.Kind.FORCE:
			p = add(Cell.RING, pos, 0.4, 40 * s, 120 * s, Color(spell.color, 0.45))
			p.flat = 0.55
		SpellData.Kind.CURSE:
			p = add(Cell.MIST, pos, 0.6, 60 * s, 140 * s, Color(spell.color, 0.3))
			p.angle = randf() * TAU
		_:
			p = add(Cell.STAR, pos + Vector2(randf_range(-14, 14), randf_range(-14, 14)) * s, 0.35, 34 * s, 6 * s, spell.color)


## The spell hits a wizard.
func impact(spell: SpellData, pos: Vector2, feet: Vector2, s: float, combo: bool) -> void:
	var c := spell.color
	flash(pos, Color(c, 0.75), 460 * s, 0.24)
	flash(pos, Color(WHITE_HOT, 0.7), 130 * s, 0.12)
	ring(pos, c, 330 * s, 0.36)
	ring(feet, Color(c, 0.9), 480 * s, 0.5, FLAT)
	match spell.kind:
		SpellData.Kind.DAMAGE:
			sparks(pos, Color(1, 0.62, 0.28), 20, 520, s)
			if spell.id == &"slash":
				for i in 3:
					var p := add(Cell.CRESCENT, pos + Vector2(0, (i - 1) * 42) * s, 0.3, 120 * s, 300 * s, c)
					p.angle = 0.7 - i * 0.5
					p.age = -0.05 * i
			else:
				flames(pos + Vector2(0, 30) * s, c.lerp(Color(1, 0.7, 0.25), 0.4), 14 if spell.id == &"bomb" else 8, 75, s)
			if spell.id == &"bomb":
				ring(feet, Color(1, 0.75, 0.4), 760 * s, 0.6, FLAT, 0.08)
				mist(pos, c, 6, 170, s)
			if spell.id == &"disarm":
				lightning(pos, c, 300 * s, 0.6)
		SpellData.Kind.CONTROL:
			if spell.id == &"ice":
				for i in 10:
					var p := add(Cell.SHARD, pos, 0.5, 80 * s, 36 * s, FROST_BLUE if i % 2 else c)
					p.vel = Vector2.from_angle(i * TAU / 10.0 + 0.3) * 520 * s
					p.drag = 4.0
					p.follow = true
				add(Cell.FROST, pos, 0.6, 90 * s, 330 * s, FROST_BLUE).spin = 0.8
			else:
				circle(feet, c, 120 * s, 420 * s, 0.7, FLAT)
				add(Cell.SWIRL, pos, 0.5, 80 * s, 330 * s, c).spin = 9.0
				sparks(pos, c, 12, 300, s, Cell.STAR)
			mist(pos, c, 3, 90, s)
		SpellData.Kind.FORCE:
			ring(pos, c, 460 * s, 0.42, 1.0, 0.07)
			ring(pos, Color(c, 0.7), 560 * s, 0.5, 1.0, 0.14)
			var inward := spell.pulls
			for i in _amount(12):
				var way := Vector2.from_angle(randf() * TAU)
				var p := add(Cell.STREAK, pos + way * (190 if inward else 30) * s, 0.36, 110 * s, 40 * s, c)
				p.vel = way * (-520 if inward else 560) * s
				p.stretch = 0.5
				p.follow = true
			if spell.id == &"slam":
				ring(feet, WHITE_HOT, 560 * s, 0.45, FLAT, 0.05)
		SpellData.Kind.CURSE:
			for i in 4:
				lightning(pos, c, 380 * s, i * PI / 4.0 + randf_range(-0.2, 0.2), 0.05 * i)
			mist(pos, c, 7, 130, s)
			sparks(pos, c, 12, 420, s)
			if spell.id == &"doom":
				lightning(pos + Vector2(0, -260) * s, c, 760 * s, 0.0)
				circle(feet, c, 160 * s, 620 * s, 0.9, FLAT)
				flash(pos, Color(c, 0.5), 1000 * s, 0.4)
		_:
			sparks(pos, c, 10, 380, s)
			add(Cell.STAR, pos, 0.3, 120 * s, 300 * s, WHITE_HOT)
	if combo:
		add(Cell.STAR, pos, 0.5, 200 * s, 620 * s, Color(1, 0.84, 0.4)).spin = 1.5
		ring(pos, Color(1, 0.84, 0.4), 620 * s, 0.55, 1.0, 0.1)
		sparks(pos, Color(1, 0.84, 0.4), 16, 640, s, Cell.STAR)


## Two spells meet in the air.
func clash(pos: Vector2, color: Color, s: float, broken: bool) -> void:
	flash(pos, color, 460 * s, 0.26)
	flash(pos, WHITE_HOT, 200 * s, 0.16)
	add(Cell.STAR, pos, 0.4, 180 * s, 520 * s, WHITE_HOT).spin = 2.0
	ring(pos, color, 420 * s, 0.4)
	for i in 3:
		lightning(pos, color, 280 * s, i * PI / 3.0 + randf_range(-0.3, 0.3), 0.04 * i)
	sparks(pos, color, 24, 620, s)
	if broken:
		circle(pos, Color(color, 0.8), 80 * s, 340 * s, 0.45)


# --- around a wizard ---

func shield(pos: Vector2, radius: float, color: Color, clock: float, age: float) -> void:
	var grow := minf(1.0, 0.55 + age * 5.0)
	var d := radius * 2.12 * grow
	dot(Cell.GLOW, pos, d * 1.35, Color(color, 0.4))
	dot(Cell.DOME, pos, d, Color(color, 0.85), clock * 0.5)
	quad(Cell.RING, pos + Vector2(0, radius * 0.85), Vector2.ONE * d, 0.0, Color(color, 0.45), 0.3)


func blocked(pos: Vector2, radius: float, color: Color, s: float, perfect: bool) -> void:
	var p := add(Cell.DOME, pos, 0.35, radius * 2.1, radius * 2.9, color)
	p.spin = 1.0
	flash(pos, color, radius * 3.0)
	for i in _amount(9):
		var shard := add(Cell.SHARD, pos + Vector2.from_angle(i * TAU / 9.0) * radius * 0.9, 0.45, 50 * s, 14 * s, color)
		shard.vel = Vector2.from_angle(i * TAU / 9.0) * 330 * s
		shard.drag = 2.0
		shard.follow = true
	if perfect:
		add(Cell.STAR, pos, 0.5, 220 * s, 640 * s, Color(1, 0.86, 0.45)).spin = 1.2
		ring(pos, Color(1, 0.86, 0.45), radius * 4.2, 0.5)
		circle(pos, Color(1, 0.86, 0.45), radius, radius * 3.0, 0.5)


## What a wizard suffers from, drawn every frame.
func status(f: Fighter, body: Vector2, feet: Vector2, s: float, clock: float) -> void:
	if f.root_left > 0.0 or f.brittle_left > 0.0:
		quad(Cell.FROST, feet, Vector2.ONE * 300 * s, 0.2, Color(FROST_BLUE, 0.75), FLAT)
		dot(Cell.GLOW, body, 360 * s, Color(FROST_BLUE, 0.25))
		for i in 5:
			var side := (i - 2) * 46.0
			quad(Cell.SHARD, feet + Vector2(side, 12 - absf(side) * 0.2 - 30) * s, Vector2(56, 96 - absf(side) * 0.35) * s, side * 0.007, Color(FROST_BLUE, 0.8))
	if f.lift_left > 0.0:
		quad(Cell.SWIRL, feet, Vector2.ONE * 330 * s, clock * 7.0, Color(1, 0.84, 0.35, 0.95), FLAT)
		quad(Cell.RING, feet + Vector2(0, -60 - 20 * sin(clock * 5.0)) * s, Vector2.ONE * 240 * s, 0.0, Color(1, 0.84, 0.35, 0.6), FLAT)
	if f.slow_left > 0.0:
		quad(Cell.CIRCLE, feet, Vector2.ONE * 320 * s, -clock * 0.6, Color(1, 0.88, 0.5, 0.8), FLAT)
	if f.confuse_left > 0.0:
		dot(Cell.MIST, body + Vector2(0, -170) * s, 230 * s, Color(0.45, 1, 0.55, 0.4), clock)
	if f.stun_left > 0.0:
		for i in 4:
			var turn := clock * 5.0 + i * TAU / 4.0
			dot(Cell.STAR, feet + Vector2(cos(turn) * 78.0, -480.0 + sin(turn) * 22.0) * s, 74 * s, Color(1, 0.86, 0.45), clock * 3.0)


func burning(body: Vector2, s: float, delta: float) -> void:
	if randf() < 16.0 * detail * delta:
		flames(body + Vector2(0, 40) * s, Color(1, 0.5, 0.2), 1, 60, s)


## Gold dust where the finger draws.
func dust(pos: Vector2, color: Color, s: float) -> void:
	var p := add(Cell.STAR if randf() < 0.4 else Cell.EMBER, pos + Vector2(randf_range(-9, 9), randf_range(-9, 9)) * s, randf_range(0.3, 0.6), randf_range(12, 38) * s, 3 * s, color)
	p.vel = Vector2(randf_range(-40, 40), randf_range(-30, 60)) * s
	p.gravity = 120.0 * s


## A drawn rune bursts into light.
func rune(shape: PackedVector2Array, center: Vector2, rune_size: float, color: Color, s: float) -> void:
	flash(center, color, rune_size * 2.0)
	circle(center, Color(color, 0.6), rune_size * 1.1, rune_size * 1.9, 0.4)
	for i in range(1, shape.size()):
		for k in _amount(3.0 if shape.size() < 10 else 1.0):
			var at := center + (shape[i - 1].lerp(shape[i], randf()) - Vector2(0.5, 0.5)) * rune_size
			dust(at, color, s * 1.3)


func victory(body: Vector2, feet: Vector2, s: float) -> void:
	circle(feet, UiStyle.GOLD, 160 * s, 560 * s, 1.0, FLAT)
	flash(body, UiStyle.GOLD, 640 * s, 0.5)
	for i in _amount(34):
		var p := add(Cell.STAR if i % 3 else Cell.EMBER, feet, randf_range(0.8, 1.4), randf_range(30, 72) * s, 8 * s, UiStyle.GOLD)
		p.vel = Vector2(randf_range(-230, 230), randf_range(-900, -420)) * s
		p.gravity = 900.0 * s
		p.spin = randf_range(-4, 4)
		p.age = -randf_range(0.0, 0.3)
