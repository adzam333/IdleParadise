class_name ParadiseState
extends RefCounted

const Catalog = preload("res://scripts/catalog.gd")
const TEND_SECONDS: int = 600

var coins: int = 55
var elapsed: int = 0
var sunshine: int = 5
var buildings: Array[Dictionary] = [{}, {}, {}, {}, {}, {}]


func build(kind: String, plot: int) -> String:
	if not Catalog.LINES.has(kind):
		return "Unknown building."
	if plot < 0 or plot >= buildings.size():
		return "Choose a meadow plot."
	if not buildings[plot].is_empty():
		return "This plot already has a building."
	if not is_unlocked(kind):
		return Catalog.LINES[kind].hint
	if owned_count(kind) >= Catalog.MAX_COPIES:
		return "Two of each building leaves room for every neighbour."
	var price := build_cost(kind)
	if coins < price:
		return "Not enough coins yet."
	coins -= price
	buildings[plot] = {
		"kind": kind,
		"level": 1,
		"age": 0,
		"remaining": Catalog.LINES[kind].seconds,
		"tended": 0,
		"bonus_quarters": 0,
	}
	return ""


func build_cost(kind: String) -> int:
	return int(Catalog.LINES[kind].cost) * (owned_count(kind) + 1)


func land_cost() -> int:
	if buildings.size() >= Catalog.MAX_PLOTS:
		return 0
	return Catalog.LAND_COSTS[floori((buildings.size() - Catalog.PLOT_COUNT) / 3.0)]


func expand_land() -> String:
	if buildings.size() >= Catalog.MAX_PLOTS:
		return "All meadow clearings are open."
	var price: int = land_cost()
	if coins < price:
		return "Not enough coins to open the next clearing."
	coins -= price
	for plot: int in 3:
		buildings.append({})
	return ""


func owned_count(kind: String) -> int:
	var copies: int = 0
	for building: Dictionary in buildings:
		if building.get("kind", "") == kind:
			copies += 1
	return copies


func is_unlocked(kind: String) -> bool:
	if not Catalog.LINES.has(kind):
		return false
	var requirement: String = Catalog.LINES[kind].requires
	if requirement.is_empty():
		return true
	for plot: int in buildings.size():
		if buildings[plot].get("kind", "") == requirement and stage(plot) >= 2:
			return true
	return false


func advance(seconds: int) -> void:
	for _second: int in maxi(seconds, 0):
		elapsed += 1
		if elapsed % 4 == 0:
			sunshine = mini(sunshine + 1, 5)
		for plot: int in buildings.size():
			var building: Dictionary = buildings[plot]
			if building.is_empty():
				continue
			if building.remaining > 0:
				building.remaining -= 1
				continue
			building.age += 1
			if building.tended > 0 and elapsed % 3 == 0:
				building.age += 1
			coins += income(plot)
			if building.tended > 0:
				building.bonus_quarters += income(plot)
				coins += floori(float(building.bonus_quarters) / 4)
				building.bonus_quarters %= 4
				building.tended -= 1
		if elapsed % 10 == 0:
			for scene: Dictionary in shared_scenes():
				coins += int(scene.coins)


func stage(plot: int) -> int:
	var building: Dictionary = buildings[plot]
	if building.is_empty() or building.remaining > 0:
		return 0
	var ages: Array = Catalog.LINES[building.kind].ages
	var result: int = 1
	for threshold: int in ages.slice(1):
		if building.age >= threshold:
			result += 1
	return result


func income(plot: int) -> int:
	if stage(plot) == 0:
		return 0
	var building: Dictionary = buildings[plot]
	return int(Catalog.LINES[building.kind].income) * int(building.level) * stage(plot)


func total_income() -> int:
	var result: int = 0
	for plot: int in buildings.size():
		result += income(plot)
	return result


func upgrade(plot: int) -> String:
	if plot < 0 or plot >= buildings.size():
		return "Choose a meadow plot."
	if stage(plot) == 0:
		return "Wait for a finished building."
	var building: Dictionary = buildings[plot]
	if building.level >= Catalog.MAX_LEVEL:
		return "This building is fully upgraded."
	var price := upgrade_cost(plot)
	if coins < price:
		return "Not enough coins yet."
	coins -= price
	building.level += 1
	return ""


func upgrade_cost(plot: int) -> int:
	var building: Dictionary = buildings[plot]
	return int(Catalog.LINES[building.kind].cost) * (int(building.level) + 1)


func tend(plot: int) -> String:
	if plot < 0 or plot >= buildings.size():
		return "Choose a meadow plot."
	if stage(plot) == 0:
		return "Wait for a finished building."
	buildings[plot].tended = TEND_SECONDS
	return ""


func collect_sunshine() -> int:
	var reward: int = sunshine * 2
	sunshine = 0
	coins += reward
	return reward


func neighbour_pairs() -> Array[Vector2i]:
	return _pairs("cottage", "garden")


func shared_scenes() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for rule: Dictionary in Catalog.SHARED_SCENES:
		for pair: Vector2i in _pairs(rule.a, rule.b):
			result.append(
				{"id": rule.id, "a": pair.x, "b": pair.y, "coins": rule.coins, "name": rule.name}
			)
	return result


func _pairs(first_kind: String, second_kind: String) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for home: int in buildings.size():
		if buildings[home].get("kind", "") != first_kind or stage(home) == 0:
			continue
		for garden: int in buildings.size():
			if buildings[garden].get("kind", "") != second_kind or stage(garden) == 0:
				continue
			var from := Vector2i(home % 3, floori(home / 3.0))
			var to := Vector2i(garden % 3, floori(garden / 3.0))
			if absi(from.x - to.x) + absi(from.y - to.y) == 1:
				result.append(Vector2i(home, garden))
	return result
