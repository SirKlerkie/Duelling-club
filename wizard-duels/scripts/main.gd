extends Node
## Switches between the start screen, the menus and a duel.

var opponents: Array[OpponentData] = []
var sfx := Sfx.new()
var screen: Node


func _ready() -> void:
	Progress.load_file()
	add_child(sfx)
	opponents = Ladder.load_all()
	Players.connect_site(_on_players_changed)
	show_start()


func _switch(node: Node) -> void:
	if screen:
		screen.queue_free()
	screen = node
	add_child(node)


func _on_players_changed() -> void:
	if screen.has_method(&"players_changed"):
		screen.players_changed()


func show_start() -> void:
	var s := StartScreen.new()
	s.sfx = sfx
	s.ladder_size = opponents.size()
	s.ladder_chosen.connect(show_menu)
	s.players_chosen.connect(show_players)
	s.random_chosen.connect(start_random)
	s.spell_chosen.connect(show_spells)
	s.practice_chosen.connect(_practise.bind(show_start))
	_switch(s)


func show_players() -> void:
	var p := PlayersScreen.new()
	p.opponents = opponents
	p.sfx = sfx
	p.chosen.connect(start_player_duel)
	p.leave.connect(show_start)
	_switch(p)


func show_menu() -> void:
	var m := MenuScreen.new()
	m.opponents = opponents
	m.sfx = sfx
	m.chosen.connect(start_duel)
	m.daily_chosen.connect(start_daily)
	m.leave.connect(show_start)
	_switch(m)


func show_spells(id: StringName = &"") -> void:
	var p := SpellScreen.new()
	p.sfx = sfx
	p.shown = id
	p.leave.connect(show_start)
	_switch(p)


func start_duel(index: int) -> void:
	var d := DuelScreen.new()
	d.opponent = opponents[index]
	if index == Progress.beaten:
		d.opponent = d.opponent.eased(Progress.ladder_ease())
		d.gets_easier = Progress.ladder_ease() < 1.0
	d.finished.connect(_on_finished.bind(index))
	d.retry.connect(start_duel.bind(index))
	_open(d)


func start_random() -> void:
	if Players.list.is_empty():
		show_players()   # explains where the players come from
	else:
		start_player_duel(Players.random())


func start_player_duel(player: Dictionary) -> void:
	var d := DuelScreen.new()
	d.opponent = Players.opponent(player, opponents).eased(Progress.player_ease())
	d.against_player = true
	d.next_player.connect(start_random)
	d.finished.connect(func(won: bool) -> void:
		if won:
			Progress.player_wins[player.id] = int(Progress.player_wins.get(player.id, 0)) + 1
			Progress.save_file())
	d.retry.connect(start_player_duel.bind(player))
	_open(d, show_players)


func start_daily() -> void:
	var d := DuelScreen.new()
	d.daily_date = Daily.today()
	d.opponent = opponents[Daily.opponent_index(d.daily_date, opponents.size())]
	d.retry.connect(start_daily)
	_open(d)


func _open(d: DuelScreen, back := show_menu) -> void:
	d.sfx = sfx
	d.leave.connect(back)
	if Progress.tutorial_seen:
		_switch(d)
	else:
		_practise(_switch.bind(d))


## The practice duel; next is called when it is done or skipped.
func _practise(next: Callable) -> void:
	var p := PracticeScreen.new()
	p.sfx = sfx
	p.opponent = opponents[0]
	p.done.connect(func() -> void:
		Progress.tutorial_seen = true
		Progress.save_file()
		next.call())
	_switch(p)


func _on_finished(won: bool, index: int) -> void:
	if index != Progress.beaten:
		return
	if won:
		Progress.beaten = index + 1
		Progress.ladder_losses = 0
	else:
		Progress.ladder_losses += 1
	Progress.save_file()
