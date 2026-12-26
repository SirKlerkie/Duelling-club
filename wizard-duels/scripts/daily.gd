class_name Daily
## The daily duel: the date decides the opponent, the twist and the opponent's dice,
## so everybody plays the same duel. Days change at midnight UTC.

const TWISTS := [
	{"name": "Classic", "text": "No twist today."},
	{"name": "Thin air", "text": "Mana returns slowly for both wizards.", "regen": 0.7},
	{"name": "Overflow", "text": "Mana returns fast for both wizards.", "regen": 1.5},
	{"name": "Glass wands", "text": "Both wizards have only 60 health.", "health": 60.0},
	{"name": "Tailwind", "text": "All spells fly 25% faster.", "speed": 1.25},
]
const MONTHS := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]


static func today() -> String:
	return Time.get_date_string_from_system(true)


static func _number(date: String, what: String) -> int:
	return ("wizard-duels/%s/%s" % [date, what]).sha256_text().left(8).hex_to_int()


static func opponent_index(date: String, count: int) -> int:
	# The first wizard is too easy for a daily duel.
	return 1 + _number(date, "opponent") % (count - 1)


static func twist(date: String) -> Dictionary:
	return TWISTS[_number(date, "twist") % TWISTS.size()]


static func dice(date: String) -> int:
	return 1 + _number(date, "dice")


static func apply(state: DuelState, t: Dictionary) -> void:
	state.bolt_speed = t.get("speed", 1.0)
	for f in state.fighters:
		f.mana_regen *= t.get("regen", 1.0)
		if t.has("health"):
			f.max_hp = t.health
			f.hp = t.health


## Win: 500 + up to 500 for health + up to 500 for speed. Loss: up to 300 for damage done.
static func score(state: DuelState) -> int:
	var me := state.fighters[0]
	var foe := state.fighters[1]
	if state.winner == 0:
		return 500 + roundi(500.0 * maxf(0.0, me.hp) / me.max_hp) + maxi(0, 500 - roundi(state.time * 5.0))
	return roundi(300.0 * (1.0 - clampf(foe.hp / foe.max_hp, 0.0, 1.0)))


static func nice_date(date: String) -> String:
	var p := date.split("-")
	return "%d %s" % [int(p[2]), MONTHS[int(p[1]) - 1]]


static func share_text(date: String, line: String, points: int, streak: int) -> String:
	var out := "Wizard Duels - Daily %s (%s)\n%s\nScore: %d" % [nice_date(date), twist(date).name, line, points]
	if streak > 1:
		out += "\nStreak: %d days" % streak
	out += "\nPlay: " + Challenge.SITE + "#game"
	return out


static func is_next_day(before: String, after: String) -> bool:
	if before == "":
		return false
	return Time.get_unix_time_from_datetime_string(after) - Time.get_unix_time_from_datetime_string(before) == 86400
