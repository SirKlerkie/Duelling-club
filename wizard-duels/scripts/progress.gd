class_name Progress
## Saves the ladder, the daily duel and the settings (user://progress.json).

const PATH := "user://progress.json"
static var beaten := 0
static var sound := true
## How loud, 0 to 1: everything, duels, buttons (see Sfx).
const VOLUME_START := {&"all": 0.75, &"duel": 1.0, &"menu": 1.0}
static var volume := VOLUME_START.duplicate()
static var tutorial_seen := false
static var loadout: Array[StringName] = SpellBook.START.duplicate()
static var counts := {}           ## challenge counters (see Challenges)
static var ladder_losses := 0       ## against the wizard you have to beat now
static var player_wins := {}      ## player id -> times beaten
static var daily_date := ""       ## last day the daily duel was started
static var daily_score := 0
static var daily_share := ""
static var daily_streak := 0
static var daily_best := 0
## Tests switch this off so they never touch a real save.
static var save_enabled := true


static func load_file() -> void:
	if not save_enabled or not FileAccess.file_exists(PATH):
		return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if d is Dictionary:
		beaten = int(d.get("beaten", 0))
		sound = bool(d.get("sound", true))
		volume = _volumes(d.get("volume"))
		tutorial_seen = bool(d.get("tutorial_seen", false))
		ladder_losses = int(d.get("ladder_losses", 0))
		counts = _numbers(d.get("counts"))
		player_wins = _numbers(d.get("player_wins"))
		var saved: Variant = d.get("loadout", [])
		loadout = SpellBook.clean_loadout(saved if saved is Array else [], open_spells())
		daily_date = str(d.get("daily_date", ""))
		daily_score = int(d.get("daily_score", 0))
		daily_share = str(d.get("daily_share", ""))
		daily_streak = int(d.get("daily_streak", 0))
		daily_best = int(d.get("daily_best", 0))


static func _volumes(saved: Variant) -> Dictionary:
	var out := VOLUME_START.duplicate()
	if saved is Dictionary:
		for key: StringName in out:
			if saved.get(String(key)) is float:
				out[key] = clampf(saved[String(key)], 0.0, 1.0)
	return out


static func _numbers(saved: Variant) -> Dictionary:
	var out := {}
	if saved is Dictionary:
		for key: Variant in saved:
			if saved[key] is float:
				out[str(key)] = int(saved[key])
	return out


## Every loss makes the next try against a new wizard a bit easier (see OpponentData.eased).
static func ladder_ease() -> float:
	return minf(1.0, ladder_losses * 0.25)


## Members start mild and fight harder with every member you beat.
static func player_ease() -> float:
	var wins := 0
	for id: String in player_wins:
		wins += player_wins[id]
	return maxf(0.0, 1.0 - wins * 0.15)


static func add_count(what: StringName) -> void:
	counts[String(what)] = count(what) + 1


static func count(what: StringName) -> int:
	return beaten if what == &"ladder" else int(counts.get(String(what), 0))


static func is_open(id: StringName) -> bool:
	var s := SpellBook.get_spell(id)
	return s.challenge == &"" or count(s.challenge) >= s.goal


static func open_spells() -> Array[StringName]:
	return SpellBook.CHOICE.filter(is_open)


static func save_file() -> void:
	if not save_enabled:
		return
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"beaten": beaten, "sound": sound, "volume": volume, "tutorial_seen": tutorial_seen,
				"loadout": loadout, "ladder_losses": ladder_losses, "counts": counts, "player_wins": player_wins, "daily_date": daily_date, "daily_score": daily_score, "daily_share": daily_share,
				"daily_streak": daily_streak, "daily_best": daily_best}))


## Call this when a daily duel starts. Only the first try of a day counts, and it counts at once,
## so closing the game does not give a new try. Returns false for a practice run.
static func begin_daily(date: String, foe: String) -> bool:
	if daily_date == date:
		return false
	daily_streak = daily_streak + 1 if Daily.is_next_day(daily_date, date) else 1
	daily_date = date
	daily_score = 0
	daily_share = Daily.share_text(date, "Left the duel with %s" % foe, 0, daily_streak)
	save_file()
	return true


## The result of the try that begin_daily() started.
static func finish_daily(points: int, foe: String, won: bool, seconds: int) -> void:
	daily_score = points
	daily_best = maxi(daily_best, points)
	var line := "Beat %s in %d s" % [foe, seconds] if won else "Lost to %s after %d s" % [foe, seconds]
	daily_share = Daily.share_text(daily_date, line, points, daily_streak)
	save_file()
