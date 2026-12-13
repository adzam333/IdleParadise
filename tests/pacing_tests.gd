extends SceneTree

const State = preload("res://scripts/game_state.gd")
const Catalog = preload("res://scripts/catalog.gd")
const Hero = preload("res://scripts/caretaker.gd")


func _initialize() -> void:
	var idle: int = _simulate(false)
	var active: int = _simulate(true)
	print(
		"PACING idle: %d:%02d; active: %d:%02d" % [idle / 60, idle % 60, active / 60, active % 60]
	)
	var passed: bool = (
		idle >= 40 * 60 and idle <= 55 * 60 and active >= 22 * 60 and active <= 32 * 60
	)
	if not passed:
		printerr("FAIL: Era 1 must finish in 40-55 idle minutes and 22-32 active minutes")
	quit(0 if passed else 1)


func _simulate(active: bool) -> int:
	var state := State.new()
	var hero := Hero.new()
	hero.tended.connect(func(plot: int) -> void: state.tend(plot))
	for second: int in 90 * 60:
		if _complete(state):
			return second
		_purchase(state)
		if active:
			if hero.destination_plot < 0:
				for plot: int in state.buildings.size():
					if state.stage(plot) > 0 and state.buildings[plot].tended < 120:
						hero.walk_to(Vector2(plot % 3 * 72, floori(plot / 3.0) * 100), plot)
						break
			hero.advance(1)
		state.advance(1)
	return 90 * 60


func _purchase(state: State) -> void:
	for kind: String in Catalog.ORDER:
		if state.owned_count(kind) > 0 or not state.is_unlocked(kind):
			continue
		var plot: int = state.buildings.find({})
		if plot < 0 and state.coins >= state.land_cost() and state.land_cost() > 0:
			state.expand_land()
			plot = state.buildings.find({})
		if plot >= 0 and state.coins >= state.build_cost(kind):
			state.build(kind, plot)
			return
	for plot: int in state.buildings.size():
		if state.stage(plot) > 0 and state.buildings[plot].level < Catalog.MAX_LEVEL:
			if state.coins >= state.upgrade_cost(plot):
				state.upgrade(plot)
				return


func _complete(state: State) -> bool:
	for kind: String in Catalog.ORDER:
		var finished: bool = false
		for plot: int in state.buildings.size():
			if state.buildings[plot].get("kind", "") == kind:
				finished = (
					state.stage(plot) == 3 and state.buildings[plot].level == Catalog.MAX_LEVEL
				)
		if not finished:
			return false
	return true
