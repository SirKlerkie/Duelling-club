class_name SpellData
extends Resource
## One spell. The numbers live in balance/spells/*.tres and the names in balance/spell_names.txt.

## Damage (red) beats control (yellow), control beats force (purple), force beats damage.
## Curses beat everything, a plain bolt beats nothing.
enum Kind { NONE, DAMAGE, CONTROL, FORCE, CURSE }

@export var id: StringName
@export var display_name := ""
@export_multiline var description := ""
## Shape the player draws, see RuneRecognizer.
@export var rune: StringName
@export var kind := Kind.NONE
@export var color := Color.WHITE
@export var cost := 10.0
@export var damage := 0.0
## Seconds the bolt needs to reach the other wizard.
@export var travel_time := 1.0
## Above 0 = this spell is a shield that lasts this long.
@export var shield_time := 0.0
## What to do in duels to unlock this spell (see Challenges). Empty = free from the start.
@export var challenge: StringName
@export var goal := 0

@export_group("Effects on a hit")
@export var burn_damage := 0.0
@export var burn_time := 0.0
## Mana returns at half speed and steps are slower.
@export var slow_time := 0.0
## Cannot change lane.
@export var root_time := 0.0
## Cannot change lane and floats in the air.
@export var lift_time := 0.0
## Cannot do anything.
@export var stun_time := 0.0
## The stunned wizard is turned into a barrel.
@export var morph := false
## The next hit does double damage (see DuelState.BRITTLE_MAX).
@export var brittle_time := 0.0
## Steps go the wrong way.
@export var confuse_time := 0.0
@export var mana_burn := 0.0
## Stops the spell that is being cast.
@export var interrupts := false
## Moves the target one lane aside.
@export var pushes := false
## Moves the target to the lane of the caster.
@export var pulls := false
## Damage is multiplied by this against a floating wizard.
@export var lifted_bonus := 1.0

@export_group("Flight")
## Follows the target to another lane.
@export var homing := false
## Part of the damage that also hits the lanes next to it.
@export var splash := 0.0
## Goes through a shield.
@export var unblockable := false


## The name in one or two lines, for small buttons.
var name_lines := PackedStringArray()


## A ~ in the text shows where a long word may break.
func set_name_text(text: String) -> void:
	display_name = text.replace("~", "")
	name_lines = text.replace("~", "-~").replace(" ", "~").split("~")


func beats(other: SpellData) -> bool:
	if other.kind == Kind.NONE or kind == Kind.CURSE:
		return kind != Kind.NONE and kind != other.kind
	match kind:
		Kind.DAMAGE:
			return other.kind == Kind.CONTROL
		Kind.CONTROL:
			return other.kind == Kind.FORCE
		Kind.FORCE:
			return other.kind == Kind.DAMAGE
	return false


func total_damage() -> float:
	return damage + burn_damage


func damage_text() -> String:
	return "%d + %d" % [roundi(damage), roundi(burn_damage)] if burn_damage > 0.0 else str(roundi(damage))


func speed_text() -> String:
	return "Fast" if travel_time < 0.85 else ("Slow" if travel_time > 1.05 else "Normal")


## What the spell does, in short lines made from the numbers above, so they are always right.
func effects() -> PackedStringArray:
	var out := PackedStringArray()
	if burn_damage > 0.0:
		out.append("%d extra damage over %s s" % [roundi(burn_damage), _seconds(burn_time)])
	if root_time > 0.0:
		out.append("Freezes the feet for %s s: no dodging" % _seconds(root_time))
	if brittle_time > 0.0:
		out.append("The next hit does double damage (up to %d extra)" % roundi(DuelState.BRITTLE_MAX))
	if lift_time > 0.0:
		out.append("Lifts the target for %s s: no dodging" % _seconds(lift_time))
	if stun_time > 0.0:
		out.append(("Turns the target into a barrel for %s s" if morph else "Target cannot do anything for %s s") % _seconds(stun_time))
	if slow_time > 0.0:
		out.append("Slow steps and half the MP return for %s s" % _seconds(slow_time))
	if confuse_time > 0.0:
		out.append("Steps go the wrong way for %s s" % _seconds(confuse_time))
	if interrupts:
		out.append("Stops the spell that is being cast")
	if mana_burn > 0.0:
		out.append("Takes away %d MP" % roundi(mana_burn))
	if homing:
		out.append("Follows the target to other lanes")
	if pulls:
		out.append("Pulls the target to your lane")
	if pushes:
		out.append("Pushes the target to another lane")
	if lifted_bonus > 1.0:
		out.append("%d damage against a floating wizard" % roundi(damage * lifted_bonus))
	if splash > 0.0:
		out.append("%d damage in the lanes beside it" % roundi(damage * splash))
	if unblockable:
		out.append("No shield stops it")
	if shield_time > 0.0:
		out.append("Blocks one spell within %s s" % _seconds(shield_time))
		out.append("At the last moment it also stuns the attacker")
	if out.is_empty():
		out.append(description)
	return out


func _seconds(t: float) -> String:
	return str(snappedf(t, 0.1)).trim_suffix(".0")
