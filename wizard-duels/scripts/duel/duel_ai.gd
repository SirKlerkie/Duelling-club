class_name DuelAI
extends RefCounted
## Computer wizard. Answers bolts that are going to hit, and otherwise aims and casts.
## The fighting styles (feints, volleys, late shields...) are switched on in OpponentData.

signal form_changed(form: OpponentData)
signal saw_it_coming          ## stepped aside because the other wizard rushes

const LATE_SHIELD_AT := 0.22      ## seconds before the hit
const FEINT_AT := 0.5             ## part of the wind-up after which a feint or side step comes
const VOLLEY_PAUSE := 0.12
## Somebody who rushes is easy to read: extra chance to step aside per point of haste above 1.
const READ_BONUS := 0.4
const STRIKE_BACK_WINDUP := 0.5

var data: OpponentData
var side := 1
var _state: DuelState
var _rng := RandomNumberGenerator.new()
var _think := 1.0
var _volley_left := 0
var _windup_judged := false
var _strike_back := false       ## dodged somebody who rushes: the next spell comes fast
var _shield_for: DuelState.Bolt


func _init(state: DuelState, opponent: OpponentData, my_side := 1, seed_value := 0) -> void:
	_state = state
	data = opponent
	side = my_side
	if seed_value != 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()
	_think = data.think_max


func step(delta: float) -> void:
	if _state.is_over():
		return
	var me := _state.fighters[side]
	if me.stun_left > 0.0:
		return
	if data.second_form and me.hp < me.max_hp * 0.5:
		data = data.second_form
		me.mana_regen = data.mana_regen
		form_changed.emit(data)
	if me.windup_spell:
		_during_windup(me)
		if data.late_shield:
			_answer_threat(me, true)
			_late_shield(me)
		return
	_late_shield(me)
	_answer_threat(me)
	_think -= delta
	if _think > 0.0 or me.windup_spell:
		return
	_attack(me)


func _attack(me: Fighter) -> void:
	var foe := _state.fighters[1 - side]
	var in_volley := _volley_left > 0
	_think = _rng.randf_range(data.think_min, data.think_max)
	if in_volley and data.volley_moves:
		_step_aside(me)
	elif foe.lane != me.lane and (_strike_back or _rng.randf() < data.aim_chance):
		_state.move(side, foe.lane - me.lane)
		if foe.lane != me.lane:
			_think = DuelState.MOVE_COOLDOWN + 0.05
			return
	var strike := data.exploits_chill and (foe.root_left > 0.0 or foe.lift_left > 0.0 or foe.slow_left > 0.0)
	var spell := _strongest() if strike else _pick_spell()
	if spell == null:
		_volley_left = 0
		return
	if not in_volley:
		_volley_left = data.volley
	if _state.cast(side, spell, data.windup * (STRIKE_BACK_WINDUP if _strike_back else 1.0)):
		_strike_back = false
		_windup_judged = false
		_volley_left -= 1
		if _volley_left > 0 or strike:
			_think = VOLLEY_PAUSE


func _during_windup(me: Fighter) -> void:
	if _windup_judged or me.windup_left > me.windup_total * (1.0 - FEINT_AT):
		return
	_windup_judged = true
	if _rng.randf() < data.feint_chance:
		var other := _pick_spell()
		if other and other != me.windup_spell and _rng.randf() < 0.5:
			_state.change_windup(side, other)
		else:
			_state.cancel_windup(side)
			_think = _rng.randf_range(0.2, 0.5)
	elif _rng.randf() < data.windup_step_chance:
		var foe := _state.fighters[1 - side]
		if foe.lane != me.lane:
			_state.move(side, foe.lane - me.lane)
		else:
			_step_aside(me)


func _step_aside(me: Fighter) -> void:
	var dir := 1 if _rng.randf() < 0.5 else -1
	if me.lane + dir < 0 or me.lane + dir >= DuelState.LANES:
		dir = -dir
	_state.move(side, dir)


func _late_shield(me: Fighter) -> void:
	if _shield_for == null:
		return
	if _shield_for not in _state.bolts or _shield_for.lane != me.lane:
		_shield_for = null
		return
	var seconds_left := (1.0 - _shield_for.progress) * _shield_for.spell.travel_time / _state.bolt_speed
	if seconds_left <= LATE_SHIELD_AT:
		_shield_for = null
		_cast_shield()


func _cast_shield() -> void:
	# A shield needs no wind-up, otherwise it would always be too late.
	var shield := SpellBook.get_spell(&"shield")
	if _state.fighters[side].windup_spell and _state.fighters[side].mana >= shield.cost:
		_state.cancel_windup(side, false)   # drops the spell to save itself
	if _state.can_cast(side, shield):
		_state.cast(side, shield)


func _answer_threat(me: Fighter, shield_only := false) -> void:
	for b in _state.bolts:
		if b.side == side or b.lane != me.lane or b.judged or b.age < data.react_time:
			continue
		b.judged = true
		var roll := _rng.randf()
		var read := maxf(0.0, _state.fighters[1 - side].haste - 1.0) * READ_BONUS
		if side == 1 and _rng.randf() < read:
			_step_aside(me)
			_strike_back = true
			saw_it_coming.emit()
			_think = DuelState.MOVE_COOLDOWN + 0.05
			return
		if roll < data.dodge_chance:
			_step_aside(me)
			return
		roll -= data.dodge_chance
		if roll < data.shield_chance:
			if data.late_shield:
				_shield_for = b
				_think = maxf(_think, b.spell.travel_time)   # keep the wand free for the shield
			else:
				_cast_shield()
			return
		if shield_only:
			return
		roll -= data.shield_chance
		if roll < data.counter_chance:
			for id: String in data.spell_weights:
				var s := SpellBook.get_spell(StringName(id))
				if s.beats(b.spell) and _state.can_cast(side, s):
					_state.cast(side, s, data.windup * 0.4)
					_windup_judged = true
					return
		return


func _strongest() -> SpellData:
	var best: SpellData = null
	var best_damage := -1.0
	var floating := _state.fighters[1 - side].lift_left > 0.0
	for id: String in data.spell_weights:
		var s := SpellBook.get_spell(StringName(id))
		var damage := s.damage * (s.lifted_bonus if floating else 1.0)
		if _state.can_cast(side, s) and damage > best_damage:
			best = s
			best_damage = damage
	return best


func _pick_spell() -> SpellData:
	var total := 0.0
	var options: Array[SpellData] = []
	var mana := _state.fighters[side].mana
	if data.late_shield:
		mana -= SpellBook.get_spell(&"shield").cost   # always keep enough for the shield
	for id: String in data.spell_weights:
		var s := SpellBook.get_spell(StringName(id))
		if mana >= s.cost:
			options.append(s)
			total += float(data.spell_weights[String(id)])
	var roll := _rng.randf() * total
	for s in options:
		roll -= float(data.spell_weights[String(s.id)])
		if roll <= 0.0:
			return s
	return null
