extends SceneTree


func _initialize() -> void:
	var ledger: Dictionary = {}
	if FileAccess.file_exists("res://art_licenses.json"):
		var parsed: Variant = JSON.parse_string(
			FileAccess.get_file_as_string("res://art_licenses.json")
		)
		if parsed is Dictionary:
			ledger = parsed
	var files := _assets("res://assets")
	files.append_array(["scripts/pixel_art.gd", "scripts/meadow.gd"])
	var problems := _validate(files, ledger)
	var art_script: GDScript = load("res://scripts/pixel_art.gd")
	var emblems: Dictionary = art_script.get_script_constant_map().get("EMBLEMS", {})
	var seen: Array[String] = []
	for kind: String in BuildingCatalog.ORDER:
		if not emblems.has(kind):
			problems.append("Missing readable building emblem: " + kind)
			continue
		var rows: Variant = emblems[kind]
		if not rows is Array or rows.is_empty():
			problems.append("Building emblem must contain pixel rows: " + kind)
			continue
		for row: String in rows:
			if row.length() != str(rows[0]).length():
				problems.append("Building emblem rows must share a width: " + kind)
			for pixel: String in row:
				if (
					pixel != "."
					and not art_script.get_script_constant_map().EMBLEM_COLORS.has(pixel)
				):
					problems.append("Unknown building emblem colour: " + kind)
		var signature: String = JSON.stringify(emblems[kind])
		if signature in seen:
			problems.append("Building emblem duplicates another line: " + kind)
		seen.append(signature)
	if _validate(["unlisted.png"], {}).is_empty():
		problems.append("Licence validator accepts an unlisted asset.")
	var forbidden: Dictionary = {"test.png": {"license": "CC-BY-NC-4.0", "source": "test"}}
	if _validate(["test.png"], forbidden).is_empty():
		problems.append("Licence validator accepts noncommercial artwork.")
	for path: String in ledger:
		if not FileAccess.file_exists("res://" + path):
			problems.append("Ledger references missing file: " + path)
	for problem: String in problems:
		printerr("FAIL: " + problem)
	print(
		(
			"CONTENT %s: %d licensed art files"
			% ["PASS" if problems.is_empty() else "FAIL", files.size()]
		)
	)
	quit(0 if problems.is_empty() else 1)


func _assets(directory: String) -> PackedStringArray:
	var result := PackedStringArray()
	for file: String in DirAccess.get_files_at(directory):
		if not file.ends_with(".import"):
			result.append((directory + "/" + file).trim_prefix("res://"))
	for subdirectory: String in DirAccess.get_directories_at(directory):
		result.append_array(_assets(directory + "/" + subdirectory))
	return result


func _validate(files: PackedStringArray, ledger: Dictionary) -> PackedStringArray:
	var problems := PackedStringArray()
	for file: String in files:
		if not ledger.has(file):
			problems.append("Missing artwork licence: " + file)
			continue
		var entry: Variant = ledger[file]
		if not entry is Dictionary or entry.get("license", "") != "CC0-1.0":
			problems.append("Artwork must have an allowed CC0 licence: " + file)
		elif str(entry.get("source", "")).is_empty():
			problems.append("Artwork must identify its provenance: " + file)
	return problems
