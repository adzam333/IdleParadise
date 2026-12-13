extends SceneTree

const State = preload("res://scripts/game_state.gd")
const Store = preload("res://scripts/save_store.gd")
var failed: bool = false


func _initialize() -> void:
	var state := State.new()
	_save(state, "empty")
	_build(state, "cottage", 0)
	state.advance(64)
	_build(state, "garden", 1)
	state.advance(6)
	_save(state, "mid")
	state.advance(70)
	_build(state, "bakery", 4)
	state.advance(100)
	_build(state, "cottage", 3)
	_build(state, "garden", 2)
	_build(state, "bakery", 5)
	state.advance(100)
	_save(state, "grown")
	_era()
	print("ANDROID FIXTURES %s" % ("FAIL" if failed else "PASS"))
	quit(1 if failed else 0)


func _build(state: State, kind: String, plot: int) -> void:
	var problem := state.build(kind, plot)
	if not problem.is_empty():
		printerr("FAIL: fixture build: " + problem)
		failed = true


func _era() -> void:
	var state := State.new()
	_build(state, "cottage", 1)
	state.advance(220)
	var problem := state.expand_land()
	if problem != "":
		printerr("FAIL: fixture land: " + problem)
		failed = true
	_build(state, "garden", 4)
	state.advance(80)
	_build(state, "woodcutter", 0)
	state.advance(400)
	_build(state, "forager", 3)
	_build(state, "bakery", 7)
	state.advance(740)
	_build(state, "windmill", 6)
	state.advance(400)
	_build(state, "tavern", 2)
	_build(state, "cottage", 5)
	state.advance(1900)
	_save(state, "era")


func _save(state: State, name: String) -> void:
	var file := FileAccess.open("res://build/android-fixture-" + name + ".json", FileAccess.WRITE)
	if file == null:
		printerr("FAIL: cannot write Android fixture: " + error_string(FileAccess.get_open_error()))
		failed = true
		return
	file.store_string(Store.new().encode(state, int(Time.get_unix_time_from_system())))
	file.close()
