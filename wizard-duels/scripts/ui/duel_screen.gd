class_name DuelScreen
extends Control
## Shows a DuelState: the hall, wizards, bolts, HUD and the finger stroke.
## Everything is placed relative to the picture of the hall, which is centred on screen.

signal finished(won: bool)
signal retry
signal leave
signal next_player

const STEP := 1.0 / 60.0
## Lane positions in art/sprites/arena.webp (printed by tools/blender/build_arena.py).
const ART_SIZE := Vector2(960, 1680)
const PLAYER_X := [207.0, 480.0, 753.0]
const FOE_X := [287.0, 480.0, 673.0]
const PLAYER_FEET := 1294.0
const FOE_FEET := 645.0
const ART_LIFT := 60.0             ## room for the spell strip
const HUD_MAX_WIDTH := 800.0       ## on tablets and pcs the HUD stays in the middle
const PLAYER_SCALE := 0.86
const FOE_SCALE := 0.7
const SPRITE_SIZE := Vector2(480, 600)   ## size on screen at scale 1; the pictures themselves are sharper
const SPRITE_FEET := 0.868         ## where the feet are in a wizard picture (0 = top)
## Pictures per wizard, made by tools/blender/figures.py. The player has no blink (seen from behind).
const POSES := ["idle", "blink", "ready", "cast", "hurt", "dodge", "win", "lose"]
## Where the tip of the wand is in each picture (0-1), for the player and the opponent.
const WAND_TIP := [
	{"idle": Vector2(0.662, 0.393), "ready": Vector2(0.719, 0.276), "cast": Vector2(0.625, 0.25), "hurt": Vector2(0.811, 0.294),
		"dodge": Vector2(0.816, 0.411), "win": Vector2(0.73, 0.252), "lose": Vector2(0.617, 0.687)},
	{"idle": Vector2(0.338, 0.522), "ready": Vector2(0.281, 0.297), "cast": Vector2(0.375, 0.447), "hurt": Vector2(0.189, 0.328),
		"dodge": Vector2(0.184, 0.482), "win": Vector2(0.27, 0.232), "lose": Vector2(0.383, 0.854)},
]
const DODGE_TIME := 0.24
const BLINK_TIME := 0.13
## On a keyboard a spell takes as long as drawing its rune would.
const KEY_WINDUP := 0.8
const CAST_PITCH := [1.1, 1.0, 1.4, 0.8, 0.6]   ## per kind of spell
const SHIELD_COLOR := Color(0.55, 0.62, 1)
const BOLT_SCALE := 1.35
const STRIP_HEIGHT := 176.0
const BAR := preload("res://art/ui/bar.png")
const NAME_SIZE := 24
const NAME_SIZE_MIN := 21          ## smaller is hard to read on a phone: use two lines
const FAILED_TIME := 0.45
const LONG_GAP := 1.5              ## seconds without a frame: the game was in the background

var opponent: OpponentData
## Set for the daily duel, empty for the ladder.
var daily_date := ""
## The opponent is a member of the site: offers another random one afterwards.
var against_player := false
## Shown after a loss: the next try will be a bit easier.
var gets_easier := false
var sfx: Sfx
var state := DuelState.new()
var spells: Array[StringName] = []   ## the strip: basic bolt, four chosen spells, shield
var ai: DuelAI
var running := false

var _tex := {}
var _arena: Texture2D
var _barrel: Texture2D
var _daily_counts := false
var _paused := false
var _pause_button: Button
var _failed := PackedVector2Array()   ## a stroke that is no rune, shown in red
var _failed_left := 0.0
var _open_before: Array[StringName] = []
var _x := [480.0, 480.0]          ## drawn x position of both wizards
var _pose_left := [0.0, 0.0]
var _pose := ["idle", "idle"]
var _flash := [0.0, 0.0]
var _lean := [0.0, 0.0]           ## tilt while stepping to another lane, in radians
var _pop := [0.0, 0.0]            ## short squash when the pose changes, 1 to 0
var _blink_in := [2.0, 3.0]       ## seconds until the eyes close
var _stroke := PackedVector2Array()
var _finger := -1
var _rune_shown: StringName
var _rune_color := Color.WHITE
var _rune_left := 0.0
var _rune_center := Vector2.ZERO
var _no_mana := 0.0
var _floats: Array[Dictionary] = []
var _fx: SpellFx                  ## light: spells, impacts, sparks
var _top: Control                 ## bars, spell strip and texts, above the light
var _clock := 0.0
var _left_over := 0.0
var _font: Font
var _overlay: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE   # strokes arrive in _unhandled_input
	_font = get_theme_default_font()
	_arena = load("res://art/sprites/arena.webp")
	for side in 2:
		for pose: String in POSES:
			if side == 1 or pose != "blink":
				_tex["%d_%s" % [side, pose]] = load("res://art/sprites/%s_%s.webp" % ["player" if side == 0 else opponent.sprite, pose])
	_barrel = load("res://art/sprites/barrel.png")
	spells = SpellBook.strip(Progress.loadout if daily_date == "" else SpellBook.without_curses(Progress.loadout))
	_open_before = Progress.open_spells()
	state.setup(opponent)
	state.happened.connect(_on_happened)
	if daily_date == "":
		ai = DuelAI.new(state, opponent)
	else:
		Daily.apply(state, Daily.twist(daily_date))
		ai = DuelAI.new(state, opponent, 1, Daily.dice(daily_date))
	ai.form_changed.connect(_on_form_changed)
	ai.saw_it_coming.connect(func() -> void: _float("SAW IT COMING", _body(1) + Vector2(0, -130), Color(1, 0.8, 0.6), 30))
	_add_layers()
	_add_pause_button()
	_begin()


func _add_layers() -> void:
	_fx = SpellFx.new()
	_top = Control.new()
	_top.mouse_filter = MOUSE_FILTER_IGNORE
	for layer: Control in [_fx, _top]:
		layer.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		add_child(layer)
	_fx.draw_scene = _draw_light
	_top.draw.connect(_draw_top)


func _begin() -> void:
	_start()


func _start() -> void:
	if daily_date != "":
		_daily_counts = Progress.begin_daily(daily_date, opponent.display_name)
	running = true
	sfx.play(&"start")
	_float("DUEL!", _art(Vector2(480, 900)), UiStyle.GOLD, 84)


func _process(delta: float) -> void:
	_clock += delta
	_failed_left -= delta
	_pause_button.position = Vector2((size.x + _hud_width()) / 2.0 - 84.0, _safe_top() + 14.0)
	_pause_button.visible = running
	if delta > LONG_GAP:
		_pause()   # the tab or the app was asleep
	if running:
		# Fixed steps keep the rules the same on every phone.
		_left_over = minf(_left_over + delta, 0.2)
		while _left_over >= STEP:
			_left_over -= STEP
			_step_foe(STEP)
			state.step(STEP)
	for side in 2:
		var goal: float = (PLAYER_X if side == 0 else FOE_X)[state.fighters[side].lane]
		_x[side] = lerpf(_x[side], goal, 1.0 - exp(-18.0 * delta))
		_lean[side] = lerpf(_lean[side], clampf((goal - _x[side]) / 900.0, -0.2, 0.2), 1.0 - exp(-22.0 * delta))
		_pop[side] = maxf(0.0, _pop[side] - delta * 6.0)
		_blink_in[side] -= delta
		if _blink_in[side] < -BLINK_TIME:
			_blink_in[side] = randf_range(1.8, 4.5)
		_pose_left[side] -= delta
		_flash[side] = maxf(0.0, _flash[side] - delta * 4.0)
		if _pose_left[side] <= 0.0:
			_change_pose(side, "ready" if state.fighters[side].windup_spell else "idle")
	_rune_left -= delta
	_no_mana = maxf(0.0, _no_mana - delta * 2.5)
	for p: Dictionary in _floats.duplicate():
		p.left -= delta
		p.pos += p.vel * delta
		if p.left <= 0.0:
			_floats.erase(p)
	if not _paused:
		_add_sparks(delta)
	_top.queue_redraw()
	queue_redraw()


## Trails, flames and light at the wands.
func _add_sparks(delta: float) -> void:
	var s := _zoom()
	for b in state.bolts:
		var t := b.progress if b.side == 0 else 1.0 - b.progress
		_fx.trail(b.spell, _bolt_point(b.lane, t), _bolt_scale(b, t), delta)
	for side in 2:
		var f := state.fighters[side]
		if f.windup_spell:
			_fx.gather_sparks(_wand(side), f.windup_spell, _side_scale(side), delta)
		if f.burn_left > 0.0:
			_fx.burning(_body(side), _side_scale(side), delta)
	if _finger >= 0 and not _stroke.is_empty() and randf() < 40.0 * _fx.detail * delta:
		_fx.dust(_stroke[-1], UiStyle.GOLD, s)


func _step_foe(delta: float) -> void:
	ai.step(delta)


# --- pause ---

func _add_pause_button() -> void:
	_pause_button = Button.new()
	_pause_button.size = Vector2(80, 80)
	_pause_button.focus_mode = Control.FOCUS_NONE
	for look: StringName in [&"normal", &"hover", &"pressed"]:
		_pause_button.add_theme_stylebox_override(look, StyleBoxEmpty.new())
	_pause_button.draw.connect(func() -> void:
		_pause_button.draw_texture_rect(UiStyle.MEDAL, Rect2(6, 6, 68, 68), false)
		for x in [30, 42]:
			_pause_button.draw_rect(Rect2(x, 28, 8, 24), UiStyle.GOLD))
	_pause_button.pressed.connect(func() -> void:
		sfx.play(&"button")
		_pause())
	add_child(_pause_button)


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		_pause()


func _pause() -> void:
	if not running:
		return
	running = false
	_paused = true
	_finger = -1
	_stroke.clear()
	var col := _panel()
	if daily_date != "":
		# Covers the hall, so a break does not give time to study the spells.
		(_overlay as ColorRect).color = Color(0.05, 0.05, 0.09)
	col.add_child(UiStyle.title("Paused", 50, UiStyle.PEN))
	if _daily_counts:
		col.add_child(UiStyle.label("This is your try for today. Giving up counts as a loss.", 27, UiStyle.PEN))
	col.add_child(UiStyle.button("CONTINUE", _resume))
	col.add_child(UiStyle.button("SOUND", func() -> void:
		sfx.play(&"button")
		add_child(SoundPanel.new(sfx)), false))
	col.add_child(UiStyle.button(_give_up_text(), _give_up, false))


func _resume() -> void:
	if not _paused:
		return
	sfx.play(&"button")
	_close_pause()
	running = true


func _give_up_text() -> String:
	return "GIVE UP"


func _give_up() -> void:
	if not _paused:
		return
	_close_pause()
	state.give_up(0)


func _close_pause() -> void:
	_paused = false
	_left_over = 0.0
	_overlay.queue_free()
	_overlay = null


# --- input ---

func _unhandled_input(event: InputEvent) -> void:
	if not running:
		return
	if event is InputEventScreenTouch:
		if event.pressed and _finger < 0:
			_finger = event.index
			_stroke = PackedVector2Array([event.position])
		elif not event.pressed and event.index == _finger:
			_finger = -1
			_use_stroke()
	elif event is InputEventScreenDrag and event.index == _finger:
		if _stroke[_stroke.size() - 1].distance_to(event.position) > 4.0:
			_stroke.append(event.position)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_LEFT, KEY_A]:
			state.move(0, -1)
		elif event.keycode in [KEY_RIGHT, KEY_D]:
			state.move(0, 1)
		elif event.keycode in [KEY_ESCAPE, KEY_P]:
			_pause()
		elif event.keycode >= KEY_1 and event.keycode < KEY_1 + spells.size():
			state.cast(0, SpellBook.get_spell(spells[event.keycode - KEY_1]), KEY_WINDUP)


func _use_stroke() -> void:
	var by_rune := {}
	for id in spells:
		by_rune[SpellBook.get_spell(id).rune] = SpellBook.get_spell(id)
	var rune := RuneRecognizer.recognize(_stroke, by_rune.keys())
	if rune == &"left" or rune == &"right":
		state.move(0, 1 if rune == &"right" else -1)
	elif rune != &"":
		var spell: SpellData = by_rune[rune]
		var box := Rect2(_stroke[0], Vector2.ZERO)
		for p in _stroke:
			box = box.expand(p)
		_rune_center = box.get_center()
		_rune_shown = rune
		_rune_left = 0.35
		_rune_color = Color(0.5, 0.5, 0.6)
		if state.cast(0, spell):
			_rune_color = spell.color
			_fx.rune(RuneRecognizer.shape(rune), _rune_center, 200.0, spell.color, _zoom())
	elif not RuneRecognizer.is_tap(_stroke):
		_failed = _stroke.duplicate()
		_failed_left = FAILED_TIME
		sfx.play(&"no_mana", 0.45)
	_stroke.clear()


# --- what happened in the duel ---

func _on_happened(what: StringName, info: Dictionary) -> void:
	_count(what, info)
	var side: int = info.get("side", 0)
	match what:
		&"move":
			sfx.play(&"move", 1.0 if side == 0 else 0.8)
			if state.fighters[side].windup_spell == null and _pose[side] != "hurt":
				_set_pose(side, "dodge", DODGE_TIME)
		&"cast":
			sfx.play(&"cast", CAST_PITCH[info.spell.kind] * (1.1 if side == 0 else 0.9))
			_set_pose(side, "cast", 0.28)
			_fx.cast(_wand(side), info.spell, _side_scale(side))
		&"feint":
			sfx.play(&"no_mana", 1.4)
			_float("FEINT", _body(side) + Vector2(0, -90), Color(0.55, 0.95, 0.85), 34)
		&"changed":
			sfx.play(&"no_mana", 1.8)
			_fx.flash(_wand(side), info.spell.color, 260.0 * _zoom())
			_fx.sparks(_wand(side), info.spell.color, 12, 260.0, _zoom())
		&"reward":
			if side == 0:
				_float("+%d MP" % roundi(info.mana), _body(0) + Vector2(0, -190), Color(0.6, 0.78, 1), 34)
		&"no_mana":
			if side == 0:
				_no_mana = 1.0
				sfx.play(&"no_mana", 0.6)
		&"cannot_act":
			if side == 0:
				sfx.play(&"no_mana", 0.6)
		&"interrupted":
			_float("STOPPED", _body(side) + Vector2(70, -140), Color(0.85, 0.7, 1), 34)
		&"hit":
			sfx.play(&"hit")
			_set_pose(side, "hurt", 0.35)
			_flash[side] = 1.0
			_fx.impact(info.spell, _body(side), _feet(side), _side_scale(side), info.combo)
			_float("-%d" % roundi(info.damage), _body(side) + Vector2(0, -165), Color(1, 0.62, 0.56), 54)
			if info.combo:
				_float("COMBO!", _body(side) + Vector2(0, -222), UiStyle.GOLD, 46)
			if info.spell.kind != SpellData.Kind.NONE or info.spell.id == SpellBook.STUN:
				_float(info.spell.display_name, _body(side) + Vector2(0, -122), info.spell.color.lightened(0.35), 32)
		&"clash":
			sfx.play(&"clash")
			_fx.clash(_bolt_point(info.lane, info.at), info.color, _zoom(), info.winner >= 0)
			if info.winner == 0:
				_float("COUNTER!", _bolt_point(info.lane, info.at), UiStyle.GOLD, 40)
		&"block":
			sfx.play(&"block")
			_fx.blocked(_body(side), _shield_radius(side), SHIELD_COLOR, _side_scale(side), false)
			_float("BLOCKED", _body(side) + Vector2(0, -90), Color(0.8, 0.7, 1), 38)
		&"perfect":
			sfx.play(&"reflect")
			_float("PERFECT: %s!" % info.spell.display_name, _body(side) + Vector2(0, -90), UiStyle.GOLD, 40)
			_fx.blocked(_body(side), _shield_radius(side), SHIELD_COLOR, _side_scale(side), true)
		&"over":
			running = false
			_stroke.clear()
			_finger = -1
			_set_pose(1 - info.winner, "lose", 99.0)
			_set_pose(info.winner, "win", 99.0)
			_fx.victory(_body(info.winner), _feet(info.winner), _side_scale(info.winner))
			sfx.play(&"win" if info.winner == 0 else &"lose")
			Progress.save_file()
			finished.emit(info.winner == 0)
			get_tree().create_timer(1.0).timeout.connect(_show_result.bind(info.winner == 0))


func _count(what: StringName, info: Dictionary) -> void:
	for counter in Challenges.counts(what, info):
		Progress.add_count(counter)


func _on_form_changed(form: OpponentData) -> void:
	_float(form.style_name.to_upper() + "!", _art(Vector2(480, 800)), Color(1, 0.6, 0.55), 64)
	_fx.victory(_body(1), _feet(1), _zoom())
	sfx.play(&"reflect", 0.7)


func _set_pose(side: int, pose: String, time: float) -> void:
	_change_pose(side, pose)
	_pose_left[side] = time


func _change_pose(side: int, pose: String) -> void:
	if _pose[side] != pose:
		_pose[side] = pose
		_pop[side] = 1.0


func _float(text: String, pos: Vector2, color: Color, font_size: int) -> void:
	_floats.append({"text": text, "pos": pos, "vel": Vector2(0, -70), "left": 0.9, "color": color, "size": font_size})


# --- places ---

## Size of the hall picture: a bit smaller on short screens, larger on very long ones.
func _zoom() -> float:
	return maxf(minf(1.0, size.y / 1480.0), (size.y + 2.0 * ART_LIFT) / ART_SIZE.y)


func _art(p: Vector2) -> Vector2:
	return (p - ART_SIZE / 2.0) * _zoom() + size / 2.0 - Vector2(0, ART_LIFT)


func _feet(side: int) -> Vector2:
	return _art(Vector2(_x[side], PLAYER_FEET if side == 0 else FOE_FEET))


func _body(side: int) -> Vector2:
	return _feet(side) + Vector2(0, -150 if side == 0 else -115) * _zoom()


func _wand(side: int) -> Vector2:
	var tip: Vector2 = WAND_TIP[side][_pose[side]]
	return _feet(side) + (tip - Vector2(0.5, SPRITE_FEET)) * SPRITE_SIZE * (PLAYER_SCALE if side == 0 else FOE_SCALE) * _zoom()


## t = 0 at the player, 1 at the opponent.
func _bolt_point(lane: int, t: float) -> Vector2:
	# Perspective: the same distance looks shorter further away (1.42 = size at the player / size at the opponent).
	var k := clampf(t * 1.42 / (1.0 + 0.42 * t), -0.1, 1.1)
	return _art(Vector2(lerpf(PLAYER_X[lane], FOE_X[lane], k), lerpf(PLAYER_FEET - 130, FOE_FEET - 95, k)))


## Things at the opponent are smaller: further away.
func _side_scale(side: int) -> float:
	return (1.0 if side == 0 else 0.75) * _zoom()


func _bolt_scale(b: DuelState.Bolt, t: float) -> float:
	return BOLT_SCALE * lerpf(1.0, 0.7, clampf(t, 0.0, 1.0)) * (0.8 if b.spell.kind == SpellData.Kind.NONE else 1.0) * _zoom()


func _shield_radius(side: int) -> float:
	return 175.0 * (PLAYER_SCALE if side == 0 else FOE_SCALE) * _zoom()


# --- drawing ---

func _draw() -> void:
	draw_texture_rect(_arena, Rect2(_art(Vector2.ZERO), ART_SIZE * _zoom()), false)
	for b in state.bolts:
		if b.side == 1:
			_draw_warning(b)
	_draw_wizard(1)
	_draw_wizard(0)


## Called by the light layer: everything in it brightens the picture.
func _draw_light() -> void:
	for side in 2:
		var f := state.fighters[side]
		var s := _side_scale(side)
		_fx.status(f, _body(side), _feet(side), s, _clock)
		if f.windup_spell:
			_fx.gather(_wand(side), _feet(side), f.windup_spell, 1.0 - f.windup_left / f.windup_total, _clock, s)
		if f.shield_left > 0.0:
			_fx.shield(_body(side), _shield_radius(side), UiStyle.GOLD if f.shield_age <= DuelState.PERFECT_WINDOW else SHIELD_COLOR, _clock, f.shield_age)
	for b in state.bolts:
		var t := b.progress if b.side == 0 else 1.0 - b.progress
		var ahead := t + (0.02 if b.side == 0 else -0.02)
		var pos := _bolt_point(b.lane, t)
		var k := clampf(t * 1.42 / (1.0 + 0.42 * t), 0.0, 1.0)
		var on_floor := _art(Vector2(lerpf(PLAYER_X[b.lane], FOE_X[b.lane], k), lerpf(PLAYER_FEET, FOE_FEET, k)))
		_fx.bolt(b.spell, pos, on_floor, (_bolt_point(b.lane, ahead) - pos).angle() + PI / 2.0, _bolt_scale(b, t), _clock)


## Texts, bars and the finger stroke, above the light.
func _draw_top() -> void:
	_draw_windup()
	_draw_hud()
	_draw_strip()
	if _stroke.size() > 1:
		_top.draw_polyline(_stroke, Color(1, 0.72, 0.3, 0.22), 34.0, true)
		_top.draw_polyline(_stroke, Color(1, 0.8, 0.42, 0.55), 17.0, true)
		_top.draw_polyline(_stroke, Color(1, 0.98, 0.9), 7.0, true)
	if _failed_left > 0.0:
		var fade := _failed_left / FAILED_TIME
		_top.draw_polyline(_failed, Color(1, 0.2, 0.2, 0.5 * fade), 24.0, true)
		_top.draw_polyline(_failed, Color(1, 0.45, 0.4, fade), 9.0, true)
	if _rune_left > 0.0:
		var k := _rune_left / 0.35
		UiStyle.draw_rune(_top, _rune_shown, _rune_center, 190.0 + 60.0 * (1.0 - k), Color(_rune_color, k), 14.0)
	for f in _floats:
		_text(f.text, f.pos, f.size, Color(f.color, minf(1.0, f.left * 3.0)), UiStyle.TITLE_FONT)


func _draw_wizard(side: int) -> void:
	var f := state.fighters[side]
	var feet := _feet(side)
	var pose: String = _pose[side]
	if pose == "idle" and side == 1 and _blink_in[side] < 0.0:
		pose = "blink"
	var tex: Texture2D = _tex["%d_%s" % [side, pose]]
	var s := (PLAYER_SCALE if side == 0 else FOE_SCALE) * _zoom()
	draw_set_transform(feet, 0.0, Vector2(1, 0.38))
	draw_circle(Vector2.ZERO, 105.0 * s, Color(0.03, 0.02, 0.1, 0.5))
	draw_set_transform(Vector2.ZERO)
	# Breathing, a little squash at every new pose, a step forward for a spell and back for a hit.
	var breath := sin(_clock * 2.4 + side * 2.0)
	var bob := 0.0
	var stretch: Vector2 = Vector2(1.0 - 0.004 * breath, 1.0 + 0.009 * breath) + Vector2(0.05, -0.06) * _pop[side]
	var away: float = -1.0 if side == 0 else 1.0       # towards the other wizard, on the screen
	if pose == "cast":
		bob = 16.0 * s * away * _pop[side]
	elif pose == "hurt":
		bob = -20.0 * s * away * _flash[side]
	elif pose == "win":
		bob = -26.0 * s * absf(sin(_clock * 5.5))
	if f.morphed:
		tex = _barrel
	if f.lift_left > 0.0:
		bob -= (70.0 + 12.0 * sin(_clock * 5.0)) * s * minf(1.0, f.lift_left * 5.0)
	var dims := SPRITE_SIZE * s
	var tint := Color.WHITE
	if f.root_left > 0.0 or f.brittle_left > 0.0:
		tint = Color(0.55, 0.85, 1.3)
	elif f.slow_left > 0.0:
		tint = Color(1.1, 1.0, 0.6)
	elif f.confuse_left > 0.0:
		tint = Color(0.7, 1.2, 0.75)
	elif f.burn_left > 0.0:
		tint = Color(1.25, 0.8, 0.65)
	tint = tint.lerp(Color(2.2, 1.2, 1.2), _flash[side])
	draw_set_transform(feet + Vector2(0, bob), _lean[side], stretch)
	draw_texture_rect(tex, Rect2(-dims * Vector2(0.5, SPRITE_FEET), dims), false, tint)
	draw_set_transform(Vector2.ZERO)
	if f.confuse_left > 0.0:
		UiStyle.draw_rune(self, &"spiral", feet + Vector2(0, -510.0 * s), 60.0 * s, Color(0.5, 1, 0.6), 5.0)


## Red ring on the floor: this one is coming at you. An explosion also marks the lanes beside it.
func _draw_warning(b: DuelState.Bolt) -> void:
	for lane in DuelState.LANES:
		if lane == b.lane or (b.spell.splash > 0.0 and absi(lane - b.lane) == 1):
			var strong := 1.0 if lane == b.lane else 0.45
			draw_set_transform(_art(Vector2(PLAYER_X[lane], PLAYER_FEET)), 0.0, Vector2(1, 0.38))
			draw_circle(Vector2.ZERO, 95.0 * _zoom(), Color(1, 0.15, 0.1, 0.28 * b.progress * strong))
			draw_arc(Vector2.ZERO, 95.0 * _zoom(), 0, TAU, 40, Color(1, 0.3, 0.3, (0.35 + 0.6 * b.progress) * strong), 10.0, true)
	draw_set_transform(Vector2.ZERO)


## The opponent's rune glows above the hat before the spell flies: your warning.
func _draw_windup() -> void:
	for side in 2:
		var f := state.fighters[side]
		if f.windup_spell == null:
			continue
		var at := _feet(side) + Vector2(140 if _x[side] < 600 else -140, -215 if side == 1 else -380) * _zoom()
		var k := 1.0 - f.windup_left / f.windup_total
		_top.draw_texture_rect(UiStyle.MEDAL, Rect2(at - Vector2(66, 66), Vector2(132, 132)), false)
		UiStyle.draw_glow(_top, at, 56.0, Color(f.windup_spell.color, 0.5))
		_top.draw_arc(at, 57.0, -PI / 2.0, -PI / 2.0 + TAU * k, 40, f.windup_spell.color, 7.0, true)
		UiStyle.draw_rune(_top, f.windup_spell.rune, at, 50.0, f.windup_spell.color, 7.0)
		if side == 1:
			_text(f.windup_spell.display_name, at + Vector2(0, 90), 27, f.windup_spell.color)


func _safe_top() -> float:
	if not OS.has_feature("mobile"):
		return 0.0
	var screen := DisplayServer.window_get_size().y
	return DisplayServer.get_display_safe_area().position.y * size.y / maxf(1.0, screen)


func _hud_width() -> float:
	return minf(size.x, HUD_MAX_WIDTH)


func _draw_hud() -> void:
	var w := _hud_width()
	var left := (size.x - w) / 2.0
	var top := _safe_top() + 18.0
	var foe := state.fighters[1]
	var me := state.fighters[0]
	_text(opponent.display_name, Vector2(size.x / 2.0, top + 26), 28, UiStyle.INK, UiStyle.TITLE_FONT)
	_bar(Rect2(left + 88, top + 42, w - 176, 28), foe.hp / foe.max_hp, Color(0.86, 0.2, 0.2))
	_bar(Rect2(left + 108, top + 76, w - 216, 12), foe.mana / DuelState.MAX_MANA, Color(0.3, 0.55, 1))
	if state.is_overcharged():
		_text("OVERCHARGE: both wizards are fading!", Vector2(size.x / 2.0, top + 126), 28, UiStyle.GOLD)
	var y := size.y - STRIP_HEIGHT - 62.0
	_bar(Rect2(left + 18, y - 4, w - 36, 32), me.hp / me.max_hp, Color(0.3, 0.76, 0.38))
	_text(str(maxi(0, ceili(me.hp))), Vector2(size.x / 2.0, y + 21), 26, Color.WHITE)
	_bar(Rect2(left + 38, y + 34, w - 76, 20), me.mana / DuelState.MAX_MANA, Color(0.3, 0.55, 1).lerp(Color(1, 0.3, 0.3), _no_mana))


## A brass bar with pointed ends.
func _bar(r: Rect2, k: float, color: Color) -> void:
	var frame := r.grow(4)
	PlateBox.draw_plate(_top.get_canvas_item(), BAR, frame, frame.size.y * 0.4, Color.WHITE, frame.size.y / BAR.get_height())
	var tip := r.size.y * 0.42
	var w := r.size.x * clampf(k, 0.0, 1.0)
	if w < 1.0:
		return
	tip = minf(tip, w / 2.0)
	var a := r.position
	var light := color.lightened(0.35)
	var dark := color.darkened(0.35)
	_top.draw_polygon(PackedVector2Array([a + Vector2(0, r.size.y / 2.0), a + Vector2(tip, 0), a + Vector2(w - tip, 0),
			a + Vector2(w, r.size.y / 2.0), a + Vector2(w - tip, r.size.y), a + Vector2(tip, r.size.y)]),
			PackedColorArray([color, light, light, color, dark, dark]))


func _draw_strip() -> void:
	var n := spells.size()
	var gap := 6.0
	var left := (size.x - _hud_width()) / 2.0 + 10.0
	var w := (_hud_width() - 20.0 - gap * (n - 1)) / n
	for i in n:
		var s := SpellBook.get_spell(spells[i])
		var ready := state.fighters[0].mana >= s.cost
		var r := Rect2(left + i * (w + gap), size.y - STRIP_HEIGHT + 4.0, w, STRIP_HEIGHT - 22.0)
		var c := s.color if ready else Color(0.5, 0.49, 0.52)
		UiStyle.draw_plate(_top, UiStyle.SLOT, r, 20.0, Color.WHITE if ready else Color(0.62, 0.62, 0.66))
		if ready:
			UiStyle.draw_glow(_top, r.position + Vector2(w / 2.0, 48), 58.0, Color(c, 0.6))
		UiStyle.draw_rune(_top, s.rune, r.position + Vector2(w / 2.0, 48), 50.0, c, 8.0)
		var lines := PackedStringArray([s.display_name])
		if _fit(s.display_name, w - 16.0, NAME_SIZE) < NAME_SIZE_MIN:
			lines = s.name_lines
		for l in lines.size():
			var y := 110.0 if lines.size() == 1 else 100.0 + l * 20.0
			_text(lines[l], r.position + Vector2(w / 2.0, y), _fit(lines[l], w - 16.0, NAME_SIZE), UiStyle.INK if ready else UiStyle.DIM)
		_text("%d MP" % roundi(s.cost), r.position + Vector2(w / 2.0, 141), 23, UiStyle.MANA)


## Largest font size at which the text fits.
func _fit(text: String, width: float, font_size: int) -> int:
	while font_size > 11 and _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width:
		font_size -= 1
	return font_size


func _text(text: String, center: Vector2, font_size: int, color: Color, font: Font = _font) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var p := center - Vector2(w / 2.0, 0)
	_top.draw_string_outline(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 9, Color(0.03, 0.03, 0.07, color.a))
	_top.draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


# --- overlays ---

func _panel() -> VBoxContainer:
	_overlay = ColorRect.new()
	_overlay.color = Color(0.02, 0.02, 0.05, 0.72)
	_overlay.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(_overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 650
	panel.add_theme_stylebox_override(&"panel", UiStyle.paper(52.0))
	center.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 14)
	panel.add_child(col)
	return col


func _show_result(won: bool) -> void:
	var col := _panel()
	var seconds := roundi(state.time)
	col.add_child(UiStyle.title("VICTORY!" if won else "DEFEATED", 58, UiStyle.PEN_GREEN if won else UiStyle.PEN_RED))
	col.add_child(UiStyle.divider(Color(0.75, 0.6, 0.5)))
	col.add_child(UiStyle.label("%s was beaten in %d seconds." % [opponent.display_name, seconds] if won
			else "%s had %d health left." % [opponent.display_name, maxi(1, ceili(state.fighters[1].hp))], 31, UiStyle.PEN))
	_unlock_result(col)
	if daily_date != "":
		_daily_result(col, won, seconds)
	elif against_player:
		_challenge_result(col, won)
		col.add_child(UiStyle.button("NEXT RANDOM PLAYER", func() -> void: next_player.emit(), false))
		col.add_child(UiStyle.button("DUEL AGAIN", func() -> void: retry.emit(), false))
		col.add_child(UiStyle.button("BACK", func() -> void: leave.emit(), false))
	elif won:
		col.add_child(UiStyle.button("CONTINUE", func() -> void: leave.emit()))
		col.add_child(UiStyle.button("DUEL AGAIN", func() -> void: retry.emit(), false))
	else:
		col.add_child(UiStyle.label(opponent.style_hint, 27, UiStyle.PEN_DIM))
		if gets_easier:
			col.add_child(UiStyle.label("The next try will be a little easier.", 27, UiStyle.PEN_GREEN))
		col.add_child(UiStyle.button("TRY AGAIN", func() -> void: retry.emit()))
		col.add_child(UiStyle.button("BACK", func() -> void: leave.emit(), false))


## Dares the member to a real duel, after a win and after a loss: brings people from Discord to the site.
func _challenge_result(col: VBoxContainer, won: bool) -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override(&"panel", UiStyle.panel(26.0))
	col.add_child(card)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override(&"separation", 12)
	card.add_child(lines)
	lines.add_child(UiStyle.label(("Now challenge %s for real!" if won else "Ask %s for a real duel!") % opponent.display_name, 29, UiStyle.GOLD))
	var text := UiStyle.label(Challenge.shown_text(opponent.display_name, won), 23)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lines.add_child(text)
	lines.add_child(CopyButton.create("COPY FOR DISCORD", Challenge.discord_text(opponent.display_name, won)))


## New spells of this duel, or how far the nearest challenge is.
func _unlock_result(col: VBoxContainer) -> void:
	var fresh := PackedStringArray()
	for id in Progress.open_spells():
		if id not in _open_before:
			fresh.append(SpellBook.get_spell(id).display_name)
	if not fresh.is_empty():
		col.add_child(UiStyle.label("New spell: %s!" % ", ".join(fresh), 34, UiStyle.PEN_GREEN))
		return
	var next := Challenges.nearest()
	if next:
		col.add_child(UiStyle.label("Next spell: %s (%d/%d)" % [Challenges.text(next), Progress.count(next.challenge), next.goal], 25, UiStyle.PEN_DIM))


func _daily_result(col: VBoxContainer, won: bool, seconds: int) -> void:
	var points := Daily.score(state)
	if _daily_counts:
		Progress.finish_daily(points, opponent.display_name, won, seconds)
		col.add_child(UiStyle.title("Score: %d" % points, 44, UiStyle.PEN_RED))
		var share := UiStyle.label(Progress.daily_share, 24, UiStyle.PEN_DIM)
		col.add_child(share)
		col.add_child(CopyButton.create("COPY FOR DISCORD", Progress.daily_share))
	else:
		col.add_child(UiStyle.title("Practice score: %d" % points, 36, UiStyle.PEN_RED))
		col.add_child(UiStyle.label("Your first try counts today: %d" % Progress.daily_score, 26, UiStyle.PEN_DIM))
	col.add_child(UiStyle.button("PRACTISE AGAIN", func() -> void: retry.emit(), false))
	col.add_child(UiStyle.button("BACK", func() -> void: leave.emit(), false))
