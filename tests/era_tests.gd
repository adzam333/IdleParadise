extends SceneTree

const State = preload("res://scripts/game_state.gd")
const Catalog = preload("res://scripts/catalog.gd")
const Store = preload("res://scripts/save_store.gd")
var failures: int = 0
var assertions: int = 0


func _initialize() -> void:
	_test_land_and_roster()
	_test_old_tended_save()
	_test_shared_scenes()
	print("ERA %s: %d assertions" % ["PASS" if failures == 0 else "FAIL", assertions])
	quit(1 if failures else 0)


func _test_land_and_roster() -> void:
	var state := State.new()
	check(Catalog.ORDER.size() == 7, "Era 1 contains seven building lines")
	check(state.has_method("expand_land"), "earning coins can unlock more land")
	if not state.has_method("expand_land"):
		return
	check(state.call("expand_land") != "", "unaffordable land is rejected")
	check(state.buildings.size() == 6 and state.coins == 55, "rejected land changes nothing")
	state.coins = 100000
	for count: int in [9, 12, 15]:
		var before: int = state.coins
		var cost: int = state.call("land_cost")
		check(state.call("expand_land") == "", "funded land expansion succeeds")
		check(state.buildings.size() == count, "each expansion adds three empty plots")
		check(state.coins == before - cost, "land is charged exactly once")
	check(state.call("expand_land") != "", "Era 1 land is capped")
	var progression: Array[String] = [
		"cottage", "garden", "bakery", "woodcutter", "forager", "windmill", "tavern"
	]
	for plot: int in progression.size():
		var kind: String = progression[plot]
		check(state.build(kind, plot) == "", "every Era 1 line is reachable: " + kind)
		state.advance(2000)
		check(state.stage(plot) == 3, "every Era 1 line reaches three visual stages: " + kind)
		check(state.upgrade(plot) == "", "Era 1 lines can be upgraded: " + kind)
	var loaded: Dictionary = Store.new().decode(Store.new().encode(state, 100), 100)
	check(loaded.error == "", "expanded land saves and loads")
	if loaded.error == "":
		check(loaded.state.buildings == state.buildings, "save preserves every plot and new line")
	var malformed: Dictionary = JSON.parse_string(Store.new().encode(state, 100))
	malformed.state.buildings.append({})
	check(
		Store.new().decode(JSON.stringify(malformed), 100).error != "", "invalid land size rejected"
	)


func _test_old_tended_save() -> void:
	var text := FileAccess.get_file_as_string("res://tests/fixtures/v2_tended_meadow.json")
	var loaded: Dictionary = Store.new().decode(text, 1000)
	check(loaded.error == "", "v2 tending snapshot remains loadable")
	if loaded.error == "":
		check(loaded.state.buildings.size() == 6, "migration does not grant unpurchased land")
		check(loaded.state.buildings[0].tended == 300, "migration preserves existing tending")
		check(
			loaded.state.buildings[0].bonus_quarters == 3, "migration preserves fractional income"
		)


func _test_shared_scenes() -> void:
	var state := State.new()
	check(state.has_method("shared_scenes"), "neighbours expose data-driven shared scenes")
	if not state.has_method("shared_scenes"):
		return
	state.buildings = [
		_settled("woodcutter"),
		_settled("cottage"),
		_settled("tavern"),
		_settled("windmill"),
		_settled("bakery"),
		{},
	]
	var scenes: Array = state.call("shared_scenes")
	check(scenes.size() == 3, "firewood, flour and gathering scenes coexist")
	var identifiers: Array[String] = []
	for scene: Dictionary in scenes:
		identifiers.append(scene.id)
	check(
		identifiers.has("firewood") and identifiers.has("flour") and identifiers.has("gathering"),
		"scene identifiers describe the cooperating lines"
	)
	var before: int = state.coins
	var income: int = state.total_income()
	state.advance(10)
	check(
		state.coins == before + income * 10 + 26,
		"shared scene rewards occur once per ten-second beat"
	)
	state.buildings[0].remaining = 1
	state.buildings[0].age = 0
	check(
		state.call("shared_scenes").size() == 2, "unfinished buildings cannot join a shared scene"
	)
	state.buildings = [{}, {}, _settled("woodcutter"), _settled("cottage"), {}, {}]
	check(state.call("shared_scenes").is_empty(), "shared scene adjacency never wraps a row")
	state.buildings = [_settled("woodcutter"), {}, {}, {}, _settled("cottage"), {}]
	check(state.call("shared_scenes").is_empty(), "diagonal neighbours do not form a scene")


func _settled(kind: String) -> Dictionary:
	return {"kind": kind, "age": 2000, "level": 1, "remaining": 0, "tended": 0, "bonus_quarters": 0}


func check(condition: bool, message: String) -> void:
	assertions += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + message)
