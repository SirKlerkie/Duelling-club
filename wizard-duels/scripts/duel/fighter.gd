class_name Fighter
extends RefCounted
## State of one wizard in a duel.

var max_hp := 100.0
var hp := 100.0
var mana := 50.0
var mana_regen := 10.0        ## low on purpose: reading the opponent brings in the rest (see DuelState)
## Rises by 1 with every attack and sinks slowly: how predictable this wizard is by rushing.
var haste := 0.0
var lane := 1
var move_cooldown := 0.0
var shield_left := 0.0
var shield_age := 0.0
var burn_left := 0.0
var burn_per_second := 0.0
var slow_left := 0.0
var root_left := 0.0
var lift_left := 0.0
var stun_left := 0.0
var morphed := false
var brittle_left := 0.0
var confuse_left := 0.0
## After being held, a wizard cannot be held again for a moment.
var immune_left := 0.0
var windup_left := 0.0
var windup_total := 0.0
var windup_spell: SpellData


func can_step() -> bool:
	return move_cooldown <= 0.0 and root_left <= 0.0 and lift_left <= 0.0 and stun_left <= 0.0
