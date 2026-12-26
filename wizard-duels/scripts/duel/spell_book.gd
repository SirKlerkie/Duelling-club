class_name SpellBook
## Loads all spells once. The basic bolt and the shield are always with you; four more are chosen.

const BASIC := &"spark"
const SHIELD := &"shield"
const STUN := &"stun"
const CHOICE: Array[StringName] = [&"fire", &"blast", &"slash", &"disarm", &"bomb", &"ice", &"lift", &"slow", &"morph",
		&"pull", &"push", &"slam", &"flip", &"pain", &"confuse", &"doom"]
const SLOTS := 4
const START: Array[StringName] = [&"fire", &"ice", &"push", &"disarm"]
const NAMES_FILE := "res://balance/spell_names.txt"
static var _spells := {}


static func get_spell(id: StringName) -> SpellData:
	if _spells.is_empty():
		for s: StringName in [BASIC] + CHOICE + [SHIELD, STUN]:
			_spells[s] = load("res://balance/spells/%s.tres" % s)
		var names := NameFile.parse(FileAccess.get_file_as_string(NAMES_FILE))
		for s: StringName in _spells:
			if names.has(String(s)):
				_spells[s].set_name_text(names[String(s)])
	return _spells.get(id)


## Bolt, the chosen four, shield: the order on screen.
static func strip(loadout: Array[StringName]) -> Array[StringName]:
	var out: Array[StringName] = [BASIC]
	out.append_array(loadout)
	out.append(SHIELD)
	return out


## Removes unknown, locked and double spells and fills up with the starting spells.
static func clean_loadout(wanted: Array, open: Array[StringName]) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: Variant in wanted + START:
		var key := StringName(str(id))
		if key in CHOICE and key not in out and out.size() < SLOTS and (key in open or key in START):
			out.append(key)
	return out


## The daily duel is without curses, so newcomers have a fair chance.
static func without_curses(loadout: Array[StringName]) -> Array[StringName]:
	return clean_loadout(loadout.filter(func(id: StringName) -> bool: return get_spell(id).kind != SpellData.Kind.CURSE), CHOICE)
