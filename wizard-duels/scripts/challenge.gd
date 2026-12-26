class_name Challenge
## The text a winner can paste in Discord to dare the beaten member to a real duel on the site.

const SITE := "https://sirklerkie.github.io/Duelling-club/"
const LINK := SITE + "#duels"
const REMATCH := "%s, your wizard just beat me in Wizard Duels! The computer was playing you, so now I want a real duel. Are you up for it?"
const TEXT := "%s, I just beat your wizard in Wizard Duels! The computer was playing you, so show me how it's really done. Up for a real duel?"
const REMOVE := "@<>`|\\/"      ## these can ping somebody, make a link or start code
const ESCAPE := "*_~#[]()"       ## these format text


## The site may send another page of itself (see Players.read).
static var link := LINK


## Accepts only plain addresses on the site itself.
static func set_link(address: Variant) -> void:
	var ok: bool = address is String and address.begins_with(SITE) and address.length() < 200 \
			and address.replace(" ", "").strip_escapes() == address
	link = address if ok else LINK


## As shown in the game; the game font has no emoji.
static func shown_text(player_name: String, won := true) -> String:
	return (TEXT if won else REMATCH) % player_name + "\n" + link


static func discord_text(player_name: String, won := true) -> String:
	return "⚔️ " + (TEXT if won else REMATCH) % discord_name(player_name) + "\n" + link


## The name is free text of a member, so it must not ping or format anything.
static func discord_name(player_name: String) -> String:
	var out := ""
	for c in player_name:
		if c in REMOVE:
			continue
		out += "\\" + c if c in ESCAPE else c
	out = out.strip_edges()
	return out if out != "" else "Mystery wizard"
