class_name Sfx
extends Node
## Sound effects (CC0, see audio/SOURCES.txt).

const SOUNDS := {
	&"cast": [["boost"], -10.0], &"move": [["jump"], -14.0], &"hit": [["hurt_0", "hurt_1", "hurt_2"], -4.0],
	&"clash": [["explosion_0", "explosion_1"], -8.0], &"block": [["land"], -3.0], &"reflect": [["streak"], -5.0],
	&"no_mana": [["select"], -10.0], &"button": [["select"], -5.0], &"start": [["reveal"], -5.0],
	&"win": [["win"], -4.0], &"lose": [["lose"], -4.0],
}
## Loudness at full volume. The start setting (75%) gives exactly the levels of the list above.
const BOOST := 1.0 / (0.75 * 0.75)

var _players: Array[AudioStreamPlayer] = []
var _streams := {}
var _next := 0


func _ready() -> void:
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	for key: StringName in SOUNDS:
		_streams[key] = []
		for f: String in SOUNDS[key][0]:
			_streams[key].append(load("res://audio/sfx/%s.ogg" % f))


func play(key: StringName, pitch := 1.0) -> void:
	if not Progress.sound or not _streams.has(key):
		return
	var loud := loudness(key)
	if loud <= 0.0:
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _streams[key].pick_random()
	p.volume_db = minf(SOUNDS[key][1] + linear_to_db(loud), 0.0)
	p.pitch_scale = pitch * randf_range(0.95, 1.05)
	p.play()


## How much louder or softer than the list above. Squared, because ears hear it that way.
static func loudness(key: StringName) -> float:
	var v: float = Progress.volume[&"all"] * Progress.volume[&"menu" if key == &"button" else &"duel"]
	return v * v * BOOST
