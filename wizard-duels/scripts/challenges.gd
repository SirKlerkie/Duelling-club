class_name Challenges
## Counts what the player does in duels. The goals are in balance/spells/*.tres (challenge and goal).

const TEXTS := {
	&"wins": "Win %d duels",
	&"ladder": "Beat %d wizards of the ladder",
	&"burns": "Set your opponent on fire %d times",
	&"lifted_hits": "Hit a floating wizard %d times",
	&"frozen_hits": "Hit a frozen wizard %d times",
	&"dodges": "Let %d spells fly past you",
	&"blocks": "Block %d spells with your shield",
	&"perfects": "Block %d spells at the last moment",
	&"counters": "Beat %d spells in the air with the right colour",
}


## Which counters go up by one for this event of a DuelState.
static func counts(what: StringName, info: Dictionary) -> Array[StringName]:
	var out: Array[StringName] = []
	var side: int = info.get("side", -1)
	match what:
		&"hit":
			if side == 1:
				if info.spell.burn_time > 0.0:
					out.append(&"burns")
				if info.lifted:
					out.append(&"lifted_hits")
				if info.brittle:
					out.append(&"frozen_hits")
		&"miss":
			if side == 0:
				out.append(&"dodges")
		&"block":
			if side == 0:
				out.append(&"blocks")
		&"perfect":
			if side == 0:
				out.append_array([&"blocks", &"perfects"])
		&"clash":
			if info.winner == 0:
				out.append(&"counters")
		&"over":
			if info.winner == 0:
				out.append(&"wins")
	return out


static func text(spell: SpellData) -> String:
	var line: String = TEXTS[spell.challenge] % spell.goal
	return line.replace("1 duels", "a duel") if spell.goal == 1 else line


## The locked spell that is closest to its goal, or null.
static func nearest() -> SpellData:
	var best: SpellData = null
	var best_part := -1.0
	for id in SpellBook.CHOICE:
		var s := SpellBook.get_spell(id)
		var part := float(Progress.count(s.challenge)) / maxi(1, s.goal)
		if not Progress.is_open(id) and part > best_part:
			best = s
			best_part = part
	return best
