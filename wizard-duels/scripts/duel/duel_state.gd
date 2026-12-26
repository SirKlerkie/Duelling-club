class_name DuelState
extends RefCounted
## All rules of a duel, without any drawing, so tests and the balance simulation can run it.
## Side 0 = player (bottom), side 1 = opponent (top).

signal happened(what: StringName, info: Dictionary)

const LANES := 3
const MAX_MANA := 100.0
const MOVE_COOLDOWN := 0.22
const SLOW_MOVE_COOLDOWN := 0.55
const SLOW_REGEN := 0.5
## A shield cast this short before the hit answers with a stunning bolt.
const PERFECT_WINDOW := 0.35
const PERFECT_MANA := 25.0
## Reading the opponent pays: mana for beating a spell in the air, and for leaving a lane in time.
const COUNTER_MANA := 22.0
const DODGE_MANA := 12.0
## Attacks per second a wizard can keep up without becoming predictable (see Fighter.haste).
const CALM_RATE := 0.6
const HASTE_MAX := 3.0
## The next hit on a frozen wizard does double damage, but never more than this much extra.
const BRITTLE_MAX := 24.0
## Rest after being held, so nobody can be locked down forever.
const HOLD_REST := 2.5
## After this long both wizards lose health and regain mana faster, so a duel always ends.
const OVERCHARGE_AT := 90.0
const OVERCHARGE_DRAIN := 2.0
const OVERCHARGE_REGEN := 1.6

class Bolt:
	var side: int
	var spell: SpellData
	var lane: int
	var progress := 0.0   ## 0 = at the caster, 1 = at the target
	var age := 0.0
	var aimed := false    ## the target stood in the lane of this bolt for a moment
	var judged := false   ## the AI has already chosen its answer

var fighters: Array[Fighter] = [Fighter.new(), Fighter.new()]
var bolts: Array[Bolt] = []
var time := 0.0
## Daily duel twist: above 1 = bolts fly faster.
var bolt_speed := 1.0
var winner := -1


func setup(opponent: OpponentData) -> void:
	var f := fighters[1]
	f.max_hp = opponent.max_hp
	f.hp = opponent.max_hp
	f.mana_regen = opponent.mana_regen


func is_over() -> bool:
	return winner >= 0


func is_overcharged() -> bool:
	return time >= OVERCHARGE_AT


func move(side: int, dir: int) -> bool:
	var f := fighters[side]
	var target := f.lane + signi(dir) * (-1 if f.confuse_left > 0.0 else 1)
	if is_over() or not f.can_step() or target < 0 or target >= LANES:
		return false
	f.lane = target
	f.move_cooldown = SLOW_MOVE_COOLDOWN if f.slow_left > 0.0 else MOVE_COOLDOWN
	happened.emit(&"move", {"side": side})
	return true


func can_cast(side: int, spell: SpellData) -> bool:
	var f := fighters[side]
	return not is_over() and f.stun_left <= 0.0 and f.windup_spell == null and f.mana >= spell.cost


## windup 0 = cast at once (the player already spent time on drawing).
func cast(side: int, spell: SpellData, windup := 0.0) -> bool:
	if not can_cast(side, spell):
		if not is_over() and fighters[side].stun_left > 0.0:
			happened.emit(&"cannot_act", {"side": side})
		elif not is_over() and fighters[side].windup_spell == null:
			happened.emit(&"no_mana", {"side": side})
		return false
	var f := fighters[side]
	f.mana -= spell.cost
	if windup > 0.0:
		f.windup_spell = spell
		f.windup_left = windup
		f.windup_total = windup
		happened.emit(&"windup", {"side": side, "spell": spell})
	else:
		_release(side, spell)
	return true


## A feint: the rune fades and the mana comes back.
func cancel_windup(side: int, is_feint := true) -> void:
	var f := fighters[side]
	if f.windup_spell:
		f.mana = minf(MAX_MANA, f.mana + f.windup_spell.cost)
		f.windup_spell = null
		if is_feint:
			happened.emit(&"feint", {"side": side})


## The rune turns into another one. The new spell always glows a little longer, to stay fair.
func change_windup(side: int, spell: SpellData) -> bool:
	var f := fighters[side]
	if f.windup_spell == null or f.mana + f.windup_spell.cost < spell.cost:
		return false
	f.mana += f.windup_spell.cost - spell.cost
	f.windup_spell = spell
	f.windup_left = maxf(f.windup_left, 0.45)
	f.windup_total = maxf(f.windup_total, f.windup_left)
	happened.emit(&"changed", {"side": side, "spell": spell})
	return true


func give_up(side: int) -> void:
	if not is_over():
		_finish(1 - side)


func step(delta: float) -> void:
	if is_over():
		return
	time += delta
	for side in 2:
		_step_fighter(side, delta)
	_step_bolts(delta)
	if fighters[1].hp <= 0.0:
		_finish(0)
	elif fighters[0].hp <= 0.0:
		_finish(1)


func _step_fighter(side: int, delta: float) -> void:
	var f := fighters[side]
	var regen := f.mana_regen
	if f.slow_left > 0.0:
		regen *= SLOW_REGEN
	if is_overcharged():
		regen *= OVERCHARGE_REGEN
		f.hp -= OVERCHARGE_DRAIN * delta
	f.mana = minf(MAX_MANA, f.mana + regen * delta)
	f.haste = maxf(0.0, f.haste - CALM_RATE * delta)
	f.move_cooldown = maxf(0.0, f.move_cooldown - delta)
	for timer: StringName in [&"slow_left", &"root_left", &"lift_left", &"stun_left", &"brittle_left", &"confuse_left", &"immune_left"]:
		f.set(timer, maxf(0.0, f.get(timer) - delta))
	if f.stun_left <= 0.0:
		f.morphed = false
	if f.shield_left > 0.0:
		f.shield_left = maxf(0.0, f.shield_left - delta)
		f.shield_age += delta
	if f.burn_left > 0.0:
		f.hp -= f.burn_per_second * minf(delta, f.burn_left)
		f.burn_left = maxf(0.0, f.burn_left - delta)
	if f.windup_spell:
		f.windup_left -= delta
		if f.windup_left <= 0.0:
			var spell := f.windup_spell
			f.windup_spell = null
			_release(side, spell)


func _release(side: int, spell: SpellData) -> void:
	var f := fighters[side]
	if spell.shield_time > 0.0:
		f.shield_left = spell.shield_time
		f.shield_age = 0.0
	else:
		var b := Bolt.new()
		b.side = side
		b.spell = spell
		b.lane = f.lane
		bolts.append(b)
		f.haste = minf(HASTE_MAX, f.haste + 1.0)
	happened.emit(&"cast", {"side": side, "spell": spell})


func _step_bolts(delta: float) -> void:
	for b in bolts:
		b.progress += delta * bolt_speed / b.spell.travel_time
		b.age += delta
		if b.spell.homing:
			b.lane = fighters[1 - b.side].lane
		if fighters[1 - b.side].lane == b.lane:
			b.aimed = true
	_clash()
	for b: Bolt in bolts.duplicate():
		if b.progress >= 1.0:
			_arrive(b)


func _clash() -> void:
	for a: Bolt in bolts.duplicate():
		if a.side != 0:
			continue
		for b: Bolt in bolts.duplicate():
			if b.side != 1 or b.lane != a.lane or a.progress + b.progress < 1.0:
				continue
			if not (a in bolts and b in bolts):
				continue
			var at := a.progress
			var a_wins := a.spell.beats(b.spell)
			var b_wins := b.spell.beats(a.spell)
			if not a_wins:
				bolts.erase(a)
			if not b_wins:
				bolts.erase(b)
			if a_wins or b_wins:
				_reward(0 if a_wins else 1, COUNTER_MANA)
			happened.emit(&"clash", {"lane": a.lane, "at": at, "winner": 0 if a_wins else (1 if b_wins else -1),
					"color": b.spell.color if b_wins else a.spell.color})


func _arrive(b: Bolt) -> void:
	var target := 1 - b.side
	var f := fighters[target]
	bolts.erase(b)
	var part := 1.0
	if f.lane != b.lane:
		if b.spell.splash <= 0.0 or absi(f.lane - b.lane) > 1:
			if b.aimed:
				_reward(target, DODGE_MANA)
			happened.emit(&"miss", {"side": target, "lane": b.lane})
			return
		part = b.spell.splash
	if f.shield_left > 0.0:
		f.shield_left = 0.0
		if not b.spell.unblockable:
			if f.shield_age <= PERFECT_WINDOW:
				_answer(target)
			else:
				happened.emit(&"block", {"side": target})
			return
	_hit(target, b.spell, part)


func _reward(side: int, mana: float) -> void:
	fighters[side].mana = minf(MAX_MANA, fighters[side].mana + mana)
	happened.emit(&"reward", {"side": side, "mana": mana})


## A perfect shield gives mana back and throws a stunning bolt at once.
func _answer(side: int) -> void:
	var f := fighters[side]
	_reward(side, PERFECT_MANA)
	var back := Bolt.new()
	back.side = side
	back.spell = SpellBook.get_spell(SpellBook.STUN)
	back.lane = f.lane
	bolts.append(back)
	happened.emit(&"perfect", {"side": side, "spell": back.spell})


func _hit(side: int, spell: SpellData, part := 1.0) -> void:
	var f := fighters[side]
	var damage := spell.damage * part
	var lifted := f.lift_left > 0.0
	var brittle := f.brittle_left > 0.0
	if lifted:
		damage *= spell.lifted_bonus
	if brittle:
		damage += minf(BRITTLE_MAX, spell.total_damage() * part)
		f.brittle_left = 0.0
	f.hp -= damage
	if spell.burn_time > 0.0 and part == 1.0:
		f.burn_left = spell.burn_time
		f.burn_per_second = spell.burn_damage / spell.burn_time
	f.slow_left = maxf(f.slow_left, spell.slow_time)
	f.brittle_left = spell.brittle_time
	f.confuse_left = maxf(f.confuse_left, spell.confuse_time)
	f.mana = maxf(0.0, f.mana - spell.mana_burn)
	if spell.pulls:
		f.lane = fighters[1 - side].lane
	if spell.pushes:
		f.lane = 1 if f.lane != 1 else (0 if int(time * 60.0) % 2 == 0 else 2)
	var hold := maxf(spell.root_time, maxf(spell.lift_time, spell.stun_time))
	if hold > 0.0 and f.immune_left <= 0.0:
		f.root_left = spell.root_time
		f.lift_left = spell.lift_time
		f.stun_left = spell.stun_time
		f.morphed = spell.morph
		f.immune_left = hold + HOLD_REST
	if f.windup_spell and (spell.interrupts or f.stun_left > 0.0):
		f.windup_spell = null
		happened.emit(&"interrupted", {"side": side})
	happened.emit(&"hit", {"side": side, "damage": damage, "spell": spell, "lifted": lifted, "brittle": brittle,
			"combo": brittle or (lifted and spell.lifted_bonus > 1.0)})


func _finish(side: int) -> void:
	winner = side
	bolts.clear()
	happened.emit(&"over", {"winner": side})
