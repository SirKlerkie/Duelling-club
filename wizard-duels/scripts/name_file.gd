class_name NameFile
## Reads balance/spell_names.txt and balance/names.txt: lines "key = first | second".
## The line "use = 1" or "use = 2" decides which column counts.


static func parse(text: String) -> Dictionary:
	var column := 0
	var out := {}
	for line in text.split("\n"):
		if line.strip_edges() == "" or line.begins_with("#") or not line.contains("="):
			continue
		var key := line.get_slice("=", 0).strip_edges()
		var value := line.get_slice("=", 1)
		if key == "use":
			column = clampi(int(value) - 1, 0, 1)
		else:
			out[key] = value.get_slice("|", column).strip_edges()
	return out
