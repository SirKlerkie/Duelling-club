class_name Players
## Members of the Duelling Club site as opponents. The site sends the list to the web build
## (see tools/build_web.sh); everywhere else the list is empty.

const MAX_PLAYERS := 500
## Members have their own looks, so nobody is mistaken for a wizard of the ladder.
const LOOKS := ["member1", "member2", "member3", "member4", "member5", "member6", "member7", "member8", "member9", "member10"]

## {"id": String, "name": String}, sorted by name, without the player himself.
static var list: Array[Dictionary] = []
static var _last_random := ""
static var _keep_callback: JavaScriptObject


## Calls on_change when the list is different from before.
static func connect_site(on_change: Callable) -> void:
	if not OS.has_feature("web"):
		return
	var site := JavaScriptBridge.get_interface("wizardDuels")
	if site == null:
		return
	var receive := func(args: Array) -> void:
		if read(str(args[0])):
			on_change.call()
	_keep_callback = JavaScriptBridge.create_callback(receive)
	site.listen(_keep_callback)


## Reads the message of the site. Returns true when the list changed. Everything in it is untrusted.
static func read(json: String) -> bool:
	var data: Variant = JSON.parse_string(json)
	if not data is Dictionary or not data.get("players") is Array:
		return false
	Challenge.set_link(data.get("link"))
	var fresh: Array[Dictionary] = []
	var seen := {str(data.get("me", "")): true}
	for p: Variant in data.players:
		if fresh.size() >= MAX_PLAYERS:
			break
		if not p is Dictionary or not p.get("id") is String or not p.get("name") is String:
			continue
		if p.id == "" or p.id.length() > 64 or seen.has(p.id):
			continue
		seen[p.id] = true
		fresh.append({"id": p.id, "name": clean_name(p.name)})
	fresh.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.name.naturalnocasecmp_to(b.name) < 0)
	if fresh == list:
		return false
	list = fresh
	return true


## Not the same player twice in a row, unless there is only one.
static func random() -> Dictionary:
	var others := list.filter(func(p: Dictionary) -> bool: return p.id != _last_random)
	var pick: Dictionary = (others if not others.is_empty() else list).pick_random()
	_last_random = pick.id
	return pick


## Keeps only letters the game font can draw, so no empty boxes appear.
static func clean_name(text: String) -> String:
	var font := preload("res://art/fonts/body.tres")
	var out := ""
	for i in text.length():
		if text.unicode_at(i) >= 32 and font.has_char(text.unicode_at(i)):
			out += text[i]
	out = out.strip_edges().left(Ladder.MAX_NAME)
	return out if out != "" else "Mystery wizard"


## The id decides the look and the fighting style, so a player is the same wizard for everybody.
static func opponent(player: Dictionary, ladder: Array[OpponentData]) -> OpponentData:
	# The first wizard is a beginner and the last one is the champion: neither is a fair style for a member.
	var style := ladder[1 + _number(player.id, "style") % (ladder.size() - 2)]
	var o: OpponentData = style.duplicate()
	o.display_name = player.name
	o.title = "Duelling Club"
	o.sprite = LOOKS[_number(player.id, "look") % LOOKS.size()]
	return o


static func _number(id: String, what: String) -> int:
	return ("wizard-duels/%s/%s" % [id, what]).sha256_text().left(8).hex_to_int()
