extends SceneTree

const State = preload("res://scripts/game_state.gd")
const SaveStore = preload("res://scripts/save_store.gd")


class TrackingStore:
	extends "res://scripts/save_store.gd"
	var catch_up_seconds: int = 0

	func decode(text: String, now: int) -> Dictionary:
		var result := super.decode(text, now)
		catch_up_seconds += int(result.get("offline_seconds", 0))
		return result


var failures: int = 0
var assertions: int = 0


func _initialize() -> void:
	test_build_transaction()
	test_plot_capacity_preserves_progression()
	test_construction_growth_and_income()
	test_chunk_independence()
	test_upgrade_and_sunshine()
	test_neighbours_and_last_unlock()
	test_save_round_trip_and_offline()
	test_save_validation()
	test_save_files_and_recovery()
	test_backup_validation_does_not_replay()
	test_optional_tending()
	test_tending_save_migration()
	var args := OS.get_cmdline_user_args()
	if args.size() == 3 and args[0] == "--android-snapshots":
		test_android_offline_snapshot(args[1], args[2])
	if failures == 0:
		print("PASS: %d assertions" % assertions)
	else:
		printerr("FAIL: %d of %d assertions" % [failures, assertions])
	quit(1 if failures > 0 else 0)


func check(condition: bool, message: String) -> void:
	assertions += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + message)


func test_android_offline_snapshot(before_path: String, after_path: String) -> void:
	check(FileAccess.file_exists(before_path), "Android before snapshot exists")
	check(FileAccess.file_exists(after_path), "Android after snapshot exists")
	if not FileAccess.file_exists(before_path) or not FileAccess.file_exists(after_path):
		return
	var store := SaveStore.new()
	var after_text := FileAccess.get_file_as_string(after_path)
	var payload: Variant = JSON.parse_string(after_text)
	if not payload is Dictionary or not payload.has("saved_at"):
		check(false, "Android after snapshot is a valid save")
		return
	var after: Dictionary = store.decode(after_text, int(payload.saved_at))
	var expected: Dictionary = store.decode(
		FileAccess.get_file_as_string(before_path), int(payload.saved_at)
	)
	check(after.error == "" and expected.error == "", "both Android saves validate")
	if after.error != "" or expected.error != "":
		return
	check(expected.offline_seconds >= 5, "Android snapshots bracket real offline time")
	check(after.state.elapsed == expected.state.elapsed, "Android catch-up has no duplicated ticks")
	check(
		after.state.coins == expected.state.coins, "Android offline coins match deterministic model"
	)
	check(after.state.buildings == expected.state.buildings, "Android offline growth matches model")


func test_backup_validation_does_not_replay() -> void:
	var path: String = "user://test_replay_%d.json" % OS.get_process_id()
	var store := TrackingStore.new()
	var state := State.new()
	state.build("cottage", 0)
	state.advance(24)
	check(store.save_game(state, 1000, path) == "", "offline fixture saves successfully")
	var now: int = 1000 + SaveStore.MAX_OFFLINE
	var loaded: Dictionary = store.load_game(now, path)
	check(loaded.error == "", "eight-hour save loads")
	if loaded.error == "":
		check(
			store.catch_up_seconds == SaveStore.MAX_OFFLINE, "load simulates one offline interval"
		)
		check(store.save_game(loaded.state, now, path) == "", "caught-up state saves successfully")
		check(
			store.catch_up_seconds == SaveStore.MAX_OFFLINE,
			"backup validation does not replay the eight-hour simulation"
		)
		check(store.save_game(loaded.state, 900, path) == "", "clock rollback can still save")
		var payload: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		check(int(payload.saved_at) == now, "validation-only read preserves future time watermark")
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)


func test_build_transaction() -> void:
	var state := State.new()
	check(state.build("cottage", 0) == "", "a cottage can be placed on an empty plot")
	check(state.coins == 15, "building charges exactly 40 coins")
	check(state.buildings[0].get("kind", "") == "cottage", "building occupies chosen plot")
	check(state.build("cottage", 0) != "", "occupied plot is rejected")
	check(state.coins == 15, "failed build never charges coins")
	check(state.build("cottage", 1) != "", "unaffordable build is rejected")
	check(state.build("garden", 1) != "", "locked line is rejected")
	check(state.build("unknown", 1) != "", "unknown building is rejected")
	check(state.build("cottage", -1) != "", "negative plot is rejected")
	check(state.build("cottage", 6) != "", "outside plot is rejected")


func test_optional_tending() -> void:
	var state := State.new()
	check(state.has_method("tend"), "Caretaker can tend completed buildings")
	if not state.has_method("tend"):
		return
	check(state.call("tend", -1) != "", "tending rejects invalid plots")
	check(state.call("tend", 0) != "", "tending rejects empty plots")
	state.build("cottage", 0)
	check(state.call("tend", 0) != "", "tending cannot bypass construction")
	state.advance(74)
	var before: int = state.coins
	var age: int = state.buildings[0].age
	check(state.call("tend", 0) == "", "finished cottage can be tended")
	state.advance(4)
	check(state.coins == before + 15, "quarter-coins accumulate to an exact 25 percent bonus")
	check(state.buildings[0].age == age + 6, "tending adds familiarity on each third world tick")
	state.advance(596)
	check(state.coins == before + 2250, "tending lasts exactly six hundred productive ticks")
	state.advance(1)
	check(state.coins == before + 2253, "expired tending returns to ordinary idle income")
	state.call("tend", 0)
	state.advance(100)
	check(state.call("tend", 0) == "", "tending can be refreshed")
	check(state.buildings[0].tended == 600, "refresh resets duration rather than stacking")
	before = state.coins
	state.advance(4)
	check(state.coins == before + 15, "refreshing never stacks income multipliers")


func test_tending_save_migration() -> void:
	var store := SaveStore.new()
	var old_text := FileAccess.get_file_as_string("res://tests/fixtures/v1_meadow.json")
	var migrated: Dictionary = store.decode(old_text, 1000)
	check(migrated.error == "", "real v1 fixture migrates without losing progress")
	if migrated.error != "":
		return
	check(migrated.state.coins == 321, "migration preserves existing coins")
	check(migrated.state.buildings[0].get("tended", -1) == 0, "legacy buildings start untended")
	check(
		migrated.state.buildings[0].get("bonus_quarters", -1) == 0,
		"legacy buildings start with no fractional bonus"
	)
	if not migrated.state.has_method("tend"):
		return
	migrated.state.tend(0)
	migrated.state.advance(1)
	var text: String = store.encode(migrated.state, 1001)
	var payload: Dictionary = JSON.parse_string(text)
	check(payload.version == 3, "new snapshots use version three")
	var loaded: Dictionary = store.decode(text, 1602)
	migrated.state.advance(601)
	check(loaded.error == "", "tended save validates")
	if loaded.error == "":
		check(
			loaded.state.buildings == migrated.state.buildings,
			"offline catch-up preserves tending expiry and fractional income"
		)
		check(
			loaded.state.coins == migrated.state.coins, "offline tending matches foreground coins"
		)
	payload.state.buildings[0].tended = 601
	check(
		store.decode(JSON.stringify(payload), 1001).error != "", "invalid tending duration rejected"
	)
	payload.state.buildings[0].tended = 0
	payload.state.buildings[0].bonus_quarters = 4
	check(
		store.decode(JSON.stringify(payload), 1001).error != "", "invalid fractional bonus rejected"
	)


func test_construction_growth_and_income() -> void:
	var state := State.new()
	state.build("cottage", 0)
	state.advance(3)
	check(state.stage(0) == 0, "construction stays scaffolding before completion")
	check(state.coins == 15, "construction does not produce income")
	state.advance(1)
	check(state.stage(0) == 1, "construction completes on its exact boundary")
	check(state.coins == 15, "completion tick does not double count income")
	state.advance(19)
	check(state.stage(0) == 1, "stage 1 lasts until the growth threshold")
	check(not state.is_unlocked("garden"), "garden waits for stage 2")
	state.advance(1)
	check(state.stage(0) == 2, "building grows at age 20")
	check(state.coins == 36, "stage changes affect income on the boundary")
	check(state.is_unlocked("garden"), "stage 2 cottage unlocks garden")
	check(not state.is_unlocked("bakery"), "bakery still needs a grown garden")
	state.advance(50)
	check(state.stage(0) == 3, "third visual stage unlocks at age 70")
	var before: int = state.coins
	state.advance(-10)
	check(state.coins == before, "negative elapsed time cannot rewind or award coins")
	check(state.stage(5) == 0, "empty plots have no stage")


func test_plot_capacity_preserves_progression() -> void:
	var state := State.new()
	state.coins = 1000
	check(state.build("cottage", 0) == "", "first copy is permitted")
	check(state.build("cottage", 1) == "", "second copy is permitted")
	check(state.coins == 880, "second copy has a scaled eighty-coin price")
	check(state.build("cottage", 2) != "", "two-copy limit reserves plots for later lines")
	check(state.coins == 880, "copy-limit rejection never charges coins")
	check(state.buildings[2].is_empty(), "copy-limit rejection leaves plot free")


func test_chunk_independence() -> void:
	var whole := State.new()
	var chunks := State.new()
	whole.build("cottage", 0)
	chunks.build("cottage", 0)
	whole.advance(120)
	for duration: int in [1, 3, 17, 39, 60]:
		chunks.advance(duration)
	check(whole.coins == chunks.coins, "income is independent of update chunk size")
	check(whole.buildings == chunks.buildings, "growth is independent of update chunk size")
	check(whole.elapsed == chunks.elapsed, "elapsed simulation time is exact")


func test_upgrade_and_sunshine() -> void:
	var state := State.new()
	check(state.collect_sunshine() == 10, "five sunshine charges award ten coins")
	check(state.collect_sunshine() == 0, "repeated taps cannot duplicate sunshine")
	state.advance(4)
	check(state.collect_sunshine() == 2, "one charge regrows every four seconds")
	state.advance(100)
	check(state.collect_sunshine() == 10, "stored sunshine is capped at five charges")
	check(state.upgrade(0) != "", "empty plots cannot be upgraded")
	check(state.upgrade(-1) != "", "negative upgrade plot is rejected")
	check(state.upgrade(6) != "", "outside upgrade plot is rejected")
	state.build("cottage", 0)
	check(state.upgrade(0) != "", "construction cannot be upgraded")
	state.advance(4)
	check(state.upgrade(0) != "", "unaffordable upgrade is rejected")
	state.advance(60)
	var before: int = state.coins
	check(state.upgrade_cost(0) == 80, "first cottage upgrade costs eighty")
	check(state.upgrade(0) == "", "funded upgrade succeeds")
	check(state.coins == before - 80, "upgrade charges once")
	check(state.income(0) == 4, "level two doubles stage two income")
	state.advance(40)
	check(state.upgrade(0) == "", "second upgrade succeeds")
	check(state.upgrade(0) != "", "upgrade level is capped at three")


func test_neighbours_and_last_unlock() -> void:
	var state := State.new()
	state.build("cottage", 0)
	state.advance(24)
	state.coins = 1000
	check(state.build("garden", 1) == "", "grown cottage permits garden placement")
	check(state.neighbour_pairs().is_empty(), "unfinished gardens cannot host a neighbour")
	state.advance(6)
	check(
		state.neighbour_pairs() == [Vector2i(0, 1)], "adjacent cottage and garden share a routine"
	)
	var before: int = state.coins
	state.advance(10)
	check(state.coins == before + 43, "shared gardening awards three coins every ten seconds")
	state.advance(15)
	check(state.is_unlocked("bakery"), "garden stage 2 unlocks bakery")
	check(state.build("bakery", 4) == "", "third starter line is playable")
	state.advance(98)
	check(state.stage(4) == 3, "bakery has three organic stages")
	var far := State.new()
	far.build("cottage", 2)
	far.advance(24)
	far.coins = 1000
	far.build("garden", 3)
	far.advance(6)
	check(far.neighbour_pairs().is_empty(), "adjacency never wraps between grid rows")
	var before_far: int = far.coins
	far.advance(10)
	check(far.coins == before_far + 40, "distant buildings receive no shared bonus")


func test_save_round_trip_and_offline() -> void:
	var store := SaveStore.new()
	var state := State.new()
	state.build("cottage", 0)
	state.advance(24)
	var text: String = store.encode(state, 1000)
	var exact: Dictionary = store.decode(text, 1000)
	check(exact.error == "", "versioned save decodes")
	if exact.error != "":
		return
	check(exact.state.buildings == state.buildings, "save round-trip preserves buildings")
	check(exact.state.coins == state.coins, "save round-trip preserves coins")
	check(exact.state.sunshine == state.sunshine, "save round-trip preserves active charges")
	var offline: Dictionary = store.decode(text, 1060)
	state.advance(60)
	check(offline.state.coins == state.coins, "offline production matches online simulation")
	check(offline.state.buildings == state.buildings, "offline growth matches online simulation")
	check(offline.offline_seconds == 60, "offline duration is reported")
	var capped: Dictionary = store.decode(text, 1000 + 86400)
	check(capped.offline_seconds == 28800, "offline production is capped at eight hours")
	var backwards: Dictionary = store.decode(text, 900)
	check(backwards.offline_seconds == 0, "clock rollback never awards offline coins")
	check(backwards.saved_at == 1000, "clock rollback preserves the last time watermark")
	var reloaded: Dictionary = store.decode(store.encode(offline.state, 1060), 1060)
	check(reloaded.offline_seconds == 0, "saving catch-up prevents repeat rewards")
	var fresh := State.new()
	fresh.build("cottage", 0)
	var constructed: Dictionary = store.decode(store.encode(fresh, 100), 124)
	check(constructed.state.stage(0) == 2, "offline catch-up also completes construction")


func test_save_validation() -> void:
	var store := SaveStore.new()
	check(store.decode("not json", 100).error != "", "malformed save is rejected explicitly")
	check(store.decode("[]", 100).error != "", "wrong root shape is rejected")
	check(store.decode("{}", 100).error != "", "missing version is rejected")
	var valid: Dictionary = JSON.parse_string(store.encode(State.new(), 100))
	valid.version = 99
	check(
		store.decode(JSON.stringify(valid), 100).error != "", "future schema is not silently loaded"
	)
	valid.version = 1
	if not valid.has("state"):
		check(false, "encoded save contains state")
		return
	valid.state.coins = -1
	check(store.decode(JSON.stringify(valid), 100).error != "", "negative economy is rejected")
	valid.state.coins = 2.5
	check(store.decode(JSON.stringify(valid), 100).error != "", "fractional currency is rejected")
	valid.state.coins = 55
	valid.state.buildings = [{}]
	check(store.decode(JSON.stringify(valid), 100).error != "", "wrong plot count is rejected")
	valid.state.buildings = [
		{"kind": "unknown", "age": 0, "level": 1, "remaining": 0}, {}, {}, {}, {}, {}
	]
	check(store.decode(JSON.stringify(valid), 100).error != "", "unknown saved line is rejected")
	valid.state.buildings[0].kind = "cottage"
	valid.state.buildings[0].level = 4
	check(store.decode(JSON.stringify(valid), 100).error != "", "invalid saved level is rejected")
	valid.state.buildings[0].level = 1
	valid.state.buildings[0].remaining = 400
	check(
		store.decode(JSON.stringify(valid), 100).error != "",
		"invalid construction time is rejected"
	)


func test_save_files_and_recovery() -> void:
	var path: String = "user://test_paradise_%d.json" % OS.get_process_id()
	var store := SaveStore.new()
	var state := State.new()
	check(store.load_game(100, path).error == "", "missing save starts a new meadow")
	check(store.save_game(state, 100, path) == "", "save writes to disk")
	var loaded: Dictionary = store.load_game(100, path)
	check(loaded.error == "", "saved game loads from disk")
	if loaded.error != "":
		return
	check(loaded.state.coins == 55, "disk round-trip preserves economy")
	state.build("cottage", 0)
	check(store.save_game(state, 101, path) == "", "subsequent save replaces primary atomically")
	check(FileAccess.file_exists(path + ".bak"), "previous good save survives as backup")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("broken")
	file.close()
	var recovered: Dictionary = store.load_game(100, path)
	check(recovered.error == "", "corrupt primary recovers a valid backup")
	check(recovered.state.coins == 55, "backup restores last good snapshot")
	check(recovered.read_only, "recovery never silently overwrites damaged original")
	check(not recovered.warning.is_empty(), "recovery is visible to the player")
	check(store.save_game(state, 102, path) != "", "invalid original cannot be overwritten")
	check(FileAccess.get_file_as_string(path) == "broken", "damaged original is preserved")
	check(
		store.save_game(state, 100, "user://missing_directory/save.json") != "",
		"write failure is explicit"
	)
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)
