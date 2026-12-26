class_name Ladder
## The wizards of the ladder, in order. Names, titles and the ladder's own name are in balance/names.txt.

const FILES := ["1_pip", "2_dash", "3_morwen", "4_mirra", "5_fenn", "6_sylla", "7_oswin", "8_ember", "9_thorne"]
const NAMES_FILE := "res://balance/names.txt"
const MAX_NAME := 20


static func load_all() -> Array[OpponentData]:
	return load_with(NameFile.parse(FileAccess.get_file_as_string(NAMES_FILE)))


static func load_with(names: Dictionary) -> Array[OpponentData]:
	var out: Array[OpponentData] = []
	for i in FILES.size():
		var o: OpponentData = load("res://balance/opponents/%s.tres" % FILES[i]).duplicate()
		var parts: PackedStringArray = str(names.get(str(i + 1), "")).split(";")
		if parts[0].strip_edges() != "":
			o.display_name = parts[0].strip_edges().left(MAX_NAME)
		if parts.size() > 1:
			o.title = parts[1].strip_edges()
		if parts.size() > 2:
			o.sprite = parts[2].strip_edges()
		out.append(o)
	return out


static func title() -> String:
	return NameFile.parse(FileAccess.get_file_as_string(NAMES_FILE)).get("ladder", "The ladder")
