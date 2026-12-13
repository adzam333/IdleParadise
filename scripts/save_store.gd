class_name ParadiseSaveStore
extends RefCounted

const State = preload("res://scripts/game_state.gd")
const Catalog = preload("res://scripts/catalog.gd")
const VERSION: int = 3
const MAX_OFFLINE: int = 8 * 60 * 60
const DEFAULT_PATH: String = "user://paradise.json"


func encode(state: State, now: int) -> String:
	return (
		JSON
		. stringify(
			{
				"version": VERSION,
				"saved_at": now,
				"state":
				{
					"coins": state.coins,
					"elapsed": state.elapsed,
					"sunshine": state.sunshine,
					"buildings": state.buildings,
				},
			}
		)
	)


func decode(text: String, now: int) -> Dictionary:
	var parser := JSON.new()
	if parser.parse(text) != OK:
		return {"error": "Save is not valid JSON. Original file was kept."}
	var payload: Variant = parser.data
	if not payload is Dictionary:
		return {"error": "Save root must be an object."}
	if not _whole(payload.get("version"), 1, VERSION):
		return {"error": "Unsupported save version. Original file was kept."}
	if not _whole(payload.get("saved_at"), 0, 4102444800):
		return {"error": "Save timestamp is invalid."}
	var data: Variant = payload.get("state")
	var problem := _validate_state(data, int(payload.version))
	if not problem.is_empty():
		return {"error": problem}
	var state := State.new()
	state.coins = int(data.coins)
	state.elapsed = int(data.elapsed)
	state.sunshine = int(data.sunshine)
	state.buildings.clear()
	for building: Dictionary in data.buildings:
		if building.is_empty():
			state.buildings.append({})
		else:
			(
				state
				. buildings
				. append(
					{
						"kind": building.kind,
						"level": int(building.level),
						"age": int(building.age),
						"remaining": int(building.remaining),
						"tended": int(building.tended) if payload.version >= 2 else 0,
						"bonus_quarters":
						int(building.bonus_quarters) if payload.version >= 2 else 0,
					}
				)
			)
	var seconds: int = clampi(now - int(payload.saved_at), 0, MAX_OFFLINE)
	var before: int = state.coins
	state.advance(seconds)
	return {
		"error": "",
		"state": state,
		"offline_seconds": seconds,
		"offline_coins": state.coins - before,
		"saved_at": maxi(now, int(payload.saved_at)),
	}


func _validate_state(data: Variant, version: int) -> String:
	if not data is Dictionary:
		return "Save has no game state."
	if not _whole(data.get("coins"), 0, 9000000000000):
		return "Saved coins are invalid."
	if not _whole(data.get("elapsed"), 0, 4102444800):
		return "Saved elapsed time is invalid."
	if not _whole(data.get("sunshine"), 0, 5):
		return "Saved sunshine is invalid."
	var buildings: Variant = data.get("buildings")
	if not buildings is Array:
		return "Save must contain meadow plots."
	var maximum: int = Catalog.MAX_PLOTS if version >= 3 else Catalog.PLOT_COUNT
	if (
		buildings.size() < Catalog.PLOT_COUNT
		or buildings.size() > maximum
		or buildings.size() % 3 != 0
	):
		return "Saved meadow land size is invalid."
	for building: Variant in buildings:
		var problem := _validate_building(building, version)
		if not problem.is_empty():
			return problem
	return ""


func _validate_building(building: Variant, version: int) -> String:
	if not building is Dictionary:
		return "Saved building must be an object."
	if building.is_empty():
		return ""
	var kind: Variant = building.get("kind")
	if not kind is String or not Catalog.LINES.has(kind):
		return "Saved building type is unknown."
	if not _whole(building.get("level"), 1, Catalog.MAX_LEVEL):
		return "Saved building level is invalid."
	if not _whole(building.get("age"), 0, 4102444800):
		return "Saved building age is invalid."
	if not _whole(building.get("remaining"), 0, int(Catalog.LINES[kind].seconds)):
		return "Saved construction time is invalid."
	if building.remaining > 0 and building.age != 0:
		return "Unfinished buildings cannot already have grown."
	if version >= 2:
		if not _whole(building.get("tended"), 0, State.TEND_SECONDS):
			return "Saved tending time is invalid."
		if not _whole(building.get("bonus_quarters"), 0, 3):
			return "Saved fractional income is invalid."
		if building.remaining > 0 and building.tended > 0:
			return "Unfinished buildings cannot be tended."
	return ""


func _whole(value: Variant, minimum: int, maximum: int) -> bool:
	if not (value is int or value is float):
		return false
	return (
		is_finite(float(value)) and value == floor(value) and value >= minimum and value <= maximum
	)


func save_game(state: State, now: int, path: String = DEFAULT_PATH) -> String:
	var text := encode(state, now)
	var validation := decode(text, now)
	if validation.error != "":
		return "Cannot save: " + str(validation.error)
	if FileAccess.file_exists(path):
		# Valid timestamps are nonnegative; epoch zero validates without simulating time.
		var previous := _read_save(path, 0)
		if previous.error != "":
			return "Save paused: existing file is damaged or from a newer version."
		now = maxi(now, int(previous.saved_at))
		text = encode(state, now)
		var backup_error := DirAccess.copy_absolute(path, path + ".bak")
		if backup_error != OK:
			return "Could not back up save: " + error_string(backup_error)
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		return "Could not open save: " + error_string(FileAccess.get_open_error())
	file.store_string(text)
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		return "Could not write save: " + error_string(write_error)
	var move_error := DirAccess.rename_absolute(path + ".tmp", path)
	if move_error != OK:
		return "Could not finish save: " + error_string(move_error)
	return ""


func load_game(now: int, path: String = DEFAULT_PATH) -> Dictionary:
	if not FileAccess.file_exists(path) and not FileAccess.file_exists(path + ".bak"):
		return {
			"error": "",
			"state": State.new(),
			"offline_seconds": 0,
			"offline_coins": 0,
			"saved_at": now,
			"warning": "",
			"read_only": false,
		}
	var primary := _read_save(path, now)
	if primary.error == "":
		primary.warning = ""
		primary.read_only = false
		return primary
	if FileAccess.file_exists(path + ".bak"):
		var backup := _read_save(path + ".bak", now)
		if backup.error == "":
			backup.warning = "Backup recovered. Saving paused; original file kept."
			backup.read_only = true
			return backup
	return primary


func _read_save(path: String, now: int) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"error": "Could not read save: " + error_string(FileAccess.get_open_error())}
	if file.get_length() > 1024 * 1024:
		file.close()
		return {"error": "Save is too large. Original file was kept."}
	var text := file.get_as_text()
	file.close()
	return decode(text, now)
