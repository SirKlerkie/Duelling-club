class_name PracticeScreen
extends DuelScreen
## A short practice duel instead of a page of text: draw, dodge, counter and block once.
## Nobody can lose here, spells fly slowly and nothing counts for the challenges.

signal done

const SLOW := 0.55
const PAUSE := 1.3
## text, rune of the moving example ("swipe" = a swipe), spell the opponent casts, glow time of its rune
const STEPS := [
	["Draw this rune anywhere to cast %s.", &"fire", &"", 0.0],
	["A spell is coming at you! Swipe left or right to dodge it.", &"swipe", &"spark", 0.9],
	["%s is yellow, and red beats yellow. Draw your red rune to break it in the air.", &"fire", &"ice", 1.6],
	["Block this one: draw a circle for %s just before it hits.", &"shield", &"slash", 0.9],
]

var _at := 0
var _wait := 0.6
var _box: PanelContainer
var _label: Label
var _skip: Button


func _ready() -> void:
	super()
	spells = SpellBook.strip(SpellBook.START)
	state.bolt_speed = SLOW
	_box = PanelContainer.new()
	_box.mouse_filter = MOUSE_FILTER_IGNORE
	_box.add_theme_stylebox_override(&"panel", UiStyle.paper(36.0))
	_label = UiStyle.label("", 31, UiStyle.PEN)
	_label.mouse_filter = MOUSE_FILTER_IGNORE
	_box.add_child(_label)
	add_child(_box)
	_skip = UiStyle.button("SKIP", func() -> void:
		sfx.play(&"button")
		done.emit(), false)
	_skip.add_theme_font_size_override(&"font_size", 18)
	_skip.custom_minimum_size = Vector2(84, 58)
	add_child(_skip)
	_show_step()


func _show_step() -> void:
	var step: Array = STEPS[_at]
	var text: String = step[0]
	if text.contains("%s"):
		text = text % SpellBook.get_spell([&"fire", &"", &"ice", &"shield"][_at]).display_name
	_label.text = "%d/%d  %s" % [_at + 1, STEPS.size(), text]


func _process(delta: float) -> void:
	super(delta)
	var w := minf(size.x - 24.0, 690.0)
	_box.size = Vector2(w, 0)
	_box.position = Vector2((size.x - w) / 2.0, _art(Vector2(0, 712)).y)
	_box.visible = running and _wait <= PAUSE
	_skip.position = Vector2((size.x - _hud_width()) / 2.0 + 4.0, _safe_top() + 24.0)
	_skip.visible = running


## Replaces the computer wizard: casts the spell of this step again and again.
func _step_foe(delta: float) -> void:
	for f in state.fighters:
		f.hp = f.max_hp
		f.mana = DuelState.MAX_MANA
	_wait -= delta
	var foe := state.fighters[1]
	if _at == 0:
		foe.lane = state.fighters[0].lane   # the first spell always hits
	var id: StringName = STEPS[_at][2]
	if foe.windup_spell:
		foe.lane = state.fighters[0].lane   # aims until the spell leaves the wand
	elif id != &"" and _wait <= 0.0 and state.bolts.is_empty():
		foe.lane = state.fighters[0].lane
		state.cast(1, SpellBook.get_spell(id), STEPS[_at][3])
		_wait = PAUSE


func _count(what: StringName, info: Dictionary) -> void:
	var side: int = info.get("side", -1)
	var good := false
	match _at:
		0: good = what == &"hit" and side == 1
		1: good = what == &"miss" and side == 0
		2: good = what == &"clash" and info.winner == 0
		3: good = side == 0 and (what == &"block" or what == &"perfect")
	if good:
		_next.call_deferred()


func _next() -> void:
	_float("WELL DONE!", _art(Vector2(480, 900)), UiStyle.GOLD, 60)
	sfx.play(&"start", 1.2)
	state.bolts.clear()
	state.fighters[1].windup_spell = null
	_at += 1
	if _at < STEPS.size():
		_wait = PAUSE * 1.6
		_show_step()
		return
	_at = 0
	running = false
	var col := _panel()
	col.add_child(UiStyle.title("You are ready!", 46, UiStyle.PEN_GREEN))
	for line in [
		"Red beats yellow, yellow beats purple, purple beats red.",
		"Dodging and breaking spells gives extra MP. Rushing makes you easy to read.",
		"Freeze or lift your opponent first, then strike hard.",
		"Your spells are at the bottom. Choose others in the spellbook.",
	]:
		col.add_child(UiStyle.label(line, 29, UiStyle.PEN))
	col.add_child(UiStyle.button("CONTINUE", func() -> void:
		sfx.play(&"button")
		done.emit()))


func _give_up_text() -> String:
	return "SKIP PRACTICE"


func _give_up() -> void:
	done.emit()


func _draw_top() -> void:
	super()
	if not running or _wait > PAUSE or not _stroke.is_empty() or _failed_left > 0.0:
		return
	# A finger that shows the movement.
	var id: StringName = STEPS[_at][1]
	var pts := PackedVector2Array([Vector2(0, 0.5), Vector2(1, 0.5)])
	var color := Color.WHITE
	if id != &"swipe":
		pts = RuneRecognizer.shape(SpellBook.get_spell(id).rune)
		color = SpellBook.get_spell(id).color
	var length := 0.0
	for i in range(1, pts.size()):
		length += pts[i].distance_to(pts[i - 1])
	var left := length * minf(1.0, fmod(_clock, 1.8) / 1.2)
	var middle := Vector2(size.x / 2.0, _art(Vector2(0, 1130)).y)
	var line := PackedVector2Array([middle + (pts[0] - Vector2(0.5, 0.5)) * 230.0])
	for i in range(1, pts.size()):
		var d := pts[i].distance_to(pts[i - 1])
		var k := clampf(left / d, 0.0, 1.0)
		line.append(middle + (pts[i - 1].lerp(pts[i], k) - Vector2(0.5, 0.5)) * 230.0)
		left -= d
		if left <= 0.0:
			break
	_top.draw_polyline(line, Color(color, 0.75), 16.0, true)
	_top.draw_circle(line[-1], 24.0, Color(1, 1, 1, 0.9))
