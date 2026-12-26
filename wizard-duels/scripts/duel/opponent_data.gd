class_name OpponentData
extends Resource
## One computer wizard. Numbers live in balance/opponents/*.tres.

@export var display_name := ""
@export var title := ""
## Which pictures to use: art/sprites/<sprite>_<pose>.webp, see DuelScreen.POSES.
@export var sprite := "pip"
@export var style_name := ""
@export_multiline var style_hint := ""
@export var max_hp := 100.0
@export var mana_regen := 14.0
## Seconds the rune glows above the wizard before the spell leaves the wand (= your warning).
@export var windup := 0.8
## Seconds before an incoming bolt is noticed.
@export var react_time := 0.4
## Pause between two actions.
@export var think_min := 0.6
@export var think_max := 1.2
## Chances (0-1) for the answer to a bolt that is going to hit.
@export var dodge_chance := 0.3
@export var shield_chance := 0.1
@export var counter_chance := 0.1
## Chance to step towards your lane before casting.
@export var aim_chance := 0.7
## Spell id -> how often it is picked.
@export var spell_weights: Dictionary = {}

@export_group("Fighting style")
## Chance that a glowing rune fades (a feint) or changes into another one.
@export var feint_chance := 0.0
## Chance to step sideways while the rune glows, so the spell comes from another lane.
@export var windup_step_chance := 0.0
## Waits with the shield until the last moment, so a stunning bolt comes back.
@export var late_shield := false
## Spells in a row before the next pause.
@export var volley := 1
## Steps to another lane between the spells of a volley.
@export var volley_moves := false
## Casts the strongest spell at once when you are held or slowed.
@export var exploits_chill := false
## Below half health the wizard continues with these numbers and this style.
@export var second_form: OpponentData


## A slower and milder copy for beginners. amount 0 = the same, 1 = as easy as it gets.
func eased(amount: float) -> OpponentData:
	var o: OpponentData = duplicate()
	o.max_hp = roundf(max_hp * (1.0 - 0.2 * amount))
	o.mana_regen = mana_regen * (1.0 - 0.3 * amount)
	o.windup = windup * (1.0 + 0.6 * amount)
	o.think_min = think_min * (1.0 + 0.6 * amount)
	o.think_max = think_max * (1.0 + 0.6 * amount)
	o.dodge_chance = dodge_chance * (1.0 - 0.4 * amount)
	o.counter_chance = counter_chance * (1.0 - 0.5 * amount)
	o.shield_chance = shield_chance * (1.0 - 0.4 * amount)
	if second_form:
		o.second_form = second_form.eased(amount)
	return o
