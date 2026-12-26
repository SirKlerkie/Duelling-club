extends SceneTree
## Lets a "decent player" bot duel every opponent many times and prints the results.
## godot --headless --path . --script res://tests/balance_sim.gd

const DUELS := 60
## With "-- loadouts" the bot plays these against the whole ladder, to compare combos with single spells.
const LOADOUTS := {
	"start": {"spark": 3, "fire": 3, "ice": 2, "push": 3, "disarm": 2},
	"only slash": {"spark": 1, "slash": 4},
	"only fire": {"spark": 1, "fire": 4},
	"only pain": {"spark": 1, "pain": 4},
	"lift + slam": {"spark": 1, "lift": 4},
	"ice + slash": {"spark": 1, "ice": 4},
	"ice + fire": {"spark": 1, "ice": 4},
}
## The second spell of a combo: only cast, and at once, when the first one has hit.
const FINISHERS := {"lift + slam": "slam", "ice + slash": "slash", "ice + fire": "fire"}
var _finisher := ""


func _initialize() -> void:
	var bot := OpponentData.new()
	bot.windup = 0.75   # about the time to draw a rune
	bot.react_time = 0.35
	bot.think_min = 0.5
	bot.think_max = 1.2
	bot.dodge_chance = 0.45
	bot.shield_chance = 0.12
	bot.counter_chance = 0.1
	bot.aim_chance = 0.8
	bot.spell_weights = {"spark": 3, "fire": 3, "ice": 2, "push": 3, "disarm": 2}   # the starting spells
	if "loadouts" in OS.get_cmdline_user_args():
		for title: String in LOADOUTS:
			bot.spell_weights = LOADOUTS[title]
			_finisher = FINISHERS.get(title, "")
			print("%s:" % title)
			_ladder(bot, 25)
	else:
		_ladder(bot, DUELS)
	# The debug menu starts a thread at boot; quitting before the first frames hangs on it.
	await create_timer(0.3).timeout
	quit()


func _ladder(bot: OpponentData, duels: int) -> void:
	var all_wins := 0
	for data in Ladder.load_all():
		var wins := 0
		var total := 0.0
		for i in duels:
			var d := DuelState.new()
			d.setup(data)
			var a := DuelAI.new(d, bot, 0, i * 2 + 1)
			var b := DuelAI.new(d, data, 1, i * 2 + 2)
			while not d.is_over() and d.time < 300.0:
				if _finisher != "":
					_combo(d, a, bot)
				a.step(1.0 / 60.0)
				b.step(1.0 / 60.0)
				d.step(1.0 / 60.0)
			wins += int(d.winner == 0)
			total += d.time
		print("%s: player bot wins %d%%, average duel %.0f s" % [data.display_name, wins * 100 / duels, total / duels])
		all_wins += wins
	print("total: %d%%" % (all_wins * 100 / (duels * Ladder.FILES.size())))


func _combo(d: DuelState, ai: DuelAI, bot: OpponentData) -> void:
	var foe := d.fighters[1]
	var spell := SpellBook.get_spell(StringName(_finisher))
	var time_needed := bot.windup + spell.travel_time
	if maxf(foe.lift_left, foe.brittle_left) < time_needed or not d.can_cast(0, spell):
		return
	if d.fighters[0].lane != foe.lane:
		d.move(0, foe.lane - d.fighters[0].lane)
	if d.fighters[0].lane == foe.lane and d.cast(0, spell, bot.windup):
		ai._think = bot.think_min
