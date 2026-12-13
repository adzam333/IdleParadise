class_name ParadiseMeadow
extends Control

signal plot_selected(plot: int)
signal tend_requested(plot: int)

const State = preload("res://scripts/game_state.gd")
const Hero = preload("res://scripts/caretaker.gd")
const Art = preload("res://scripts/pixel_art.gd")
const PIXEL_SCALE: int = 2
const CLUSTER_OFFSETS: Array[Vector2] = [
	Vector2(-8, 12),
	Vector2(4, 0),
	Vector2(8, 24),
	Vector2(0, 0),
	Vector2(-6, 14),
	Vector2(-8, -8),
	Vector2(-6, -12),
	Vector2(6, -4),
	Vector2(3, 0),
]
var state: State
var selected: int = 0
var clock: float = 0.0
var reduced_motion: bool = false
var hero := Hero.new()
var _art: Art
var _stages: Array[int] = []
var _sparkles: Dictionary = {}
var _play_area := Rect2(16, 90, 208, 220)
var _last_start: int = 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	tooltip_text = "Tap to walk or tend. Arrow keys select plots; Tab reaches the actions."
	_art = Art.new(self)
	hero.position = _campfire_position() + Vector2(16, 5)
	hero.target = hero.position
	hero.tended.connect(func(plot: int) -> void: tend_requested.emit(plot))


func _process(delta: float) -> void:
	hero.advance(delta)
	if not reduced_motion:
		clock += delta
	for plot: int in _sparkles.keys():
		_sparkles[plot] = maxf(0.0, float(_sparkles[plot]) - delta)
		if _sparkles[plot] == 0:
			_sparkles.erase(plot)
	queue_redraw()


func sync() -> void:
	if _last_start != visible_start():
		_last_start = visible_start()
		_reset_hero()
	_stages.resize(state.buildings.size())
	for plot: int in _stages.size():
		var next: int = state.stage(plot)
		if next > _stages[plot]:
			_sparkles[plot] = 1.5
		_stages[plot] = next
	queue_redraw()


func centre(plot: int) -> Vector2:
	var rows: int = visible_capacity() / 3
	var row: int = (plot % visible_capacity()) / 3
	var spacing: float = (_play_area.size.y - 116) / maxi(rows - 1, 1)
	var variation: Vector2 = CLUSTER_OFFSETS[plot % visible_capacity()]
	if rows > 1:
		var freedom: float = maxf(0, (spacing - 84) / 2)
		variation.y = clampf(variation.y, -freedom, freedom)
		if row == 0:
			variation.y = absf(variation.y)
		elif row == rows - 1:
			variation.y = -absf(variation.y)
	else:
		variation.y = absf(variation.y)
	var x: float = floorf(size.x / (2 * PIXEL_SCALE)) + (plot % 3 - 1) * 72 + variation.x
	return Vector2(
		clampf(x, _play_area.position.x + 32, _play_area.end.x - 32),
		floorf(_play_area.position.y + 96 + row * spacing + variation.y)
	)


func _campfire_position() -> Vector2:
	return Vector2(size.x / (2 * PIXEL_SCALE) - 36, _play_area.position.y + 22)


func set_play_area(area: Rect2) -> void:
	var next := Rect2((area.position - global_position) / PIXEL_SCALE, area.size / PIXEL_SCALE)
	if next.size.x <= 0 or next.size.y <= 0 or next == _play_area:
		return
	_play_area = next
	_reset_hero()
	queue_redraw()


func _reset_hero() -> void:
	hero.position = _campfire_position() + Vector2(16, 5)
	hero.walk_to(hero.position)


func visible_capacity() -> int:
	return clampi(floori(_play_area.size.y / 100), 1, 3) * 3


func visible_start() -> int:
	return floori(selected / float(visible_capacity())) * visible_capacity()


func plot_art_rect(plot: int) -> Rect2:
	return Rect2(
		global_position + (centre(plot) - Vector2(31, 94)) * PIXEL_SCALE,
		Vector2(62, 112) * PIXEL_SCALE
	)


func plot_screen_position(plot: int) -> Vector2:
	return global_position + centre(plot) * PIXEL_SCALE


func plot_touch_rect(plot: int) -> Rect2:
	return Rect2(
		global_position + (centre(plot) - Vector2(30, 74)) * PIXEL_SCALE,
		Vector2(60, 84) * PIXEL_SCALE
	)


func walk_to_selected() -> void:
	hero.walk_to(centre(selected) + Vector2(0, 12), selected if state.stage(selected) > 0 else -1)


func _gui_input(event: InputEvent) -> void:
	var directions: Dictionary = {
		"ui_left": Vector2i.LEFT,
		"ui_right": Vector2i.RIGHT,
		"ui_up": Vector2i.UP,
		"ui_down": Vector2i.DOWN,
	}
	for action: String in directions:
		if event.is_action_pressed(action):
			var cell: Vector2i = Vector2i(selected % 3, floori(selected / 3.0)) + directions[action]
			cell = cell.clamp(
				Vector2i.ZERO, Vector2i(2, floori((state.buildings.size() - 1) / 3.0))
			)
			_select_plot(cell.y * 3 + cell.x)
			return
	var local: Vector2
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		local = event.position
	elif event is InputEventScreenTouch and event.pressed:
		local = event.position
	else:
		return
	grab_focus()
	var point: Vector2 = local / PIXEL_SCALE
	for plot: int in range(
		visible_start(), mini(visible_start() + visible_capacity(), state.buildings.size())
	):
		if plot_touch_rect(plot).has_point(global_position + local):
			_select_plot(plot)
			walk_to_selected()
			return
	hero.walk_to(point.clamp(Vector2(20, 70), size / PIXEL_SCALE - Vector2(20, 20)))
	accept_event()


func _select_plot(plot: int) -> void:
	selected = plot
	plot_selected.emit(plot)
	queue_redraw()
	accept_event()


func _draw() -> void:
	if _art == null or state == null:
		return
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE * PIXEL_SCALE)
	var frame: int = 0 if reduced_motion else floori(clock * 6)
	_draw_land(frame)
	for plot: int in range(
		visible_start(), mini(visible_start() + visible_capacity(), state.buildings.size())
	):
		_draw_plot(plot, frame)
	_draw_neighbours(frame)
	var tending: bool = hero.position == hero.target and hero.gesture_left > 0
	_art.person(
		hero.position, frame if hero.position != hero.target or tending else 0, true, tending
	)
	if tending:
		_art.origin = hero.position.round()
		_art.box(-4, -29, 8, 5, "cream")
		_art.box(-1, -28, 2, 3, "rose")
	draw_set_transform(Vector2.ZERO)
	if has_focus():
		draw_rect(Rect2(Vector2.ONE * 2, size - Vector2.ONE * 4), Color(Art.PALETTE.ink), false, 2)


func _draw_land(frame: int) -> void:
	var world: Vector2 = size / PIXEL_SCALE
	_art.origin = Vector2.ZERO
	_art.box(0, 0, world.x, world.y, "grass")
	for y: int in range(0, ceili(world.y), 16):
		for x: int in range(0, ceili(world.x), 16):
			var seed_value: int = (x * 17 + y * 31) % 97
			_art.box(x, y, 16, 16, "grass_light" if seed_value % 5 == 0 else "grass")
			_art.box(x + seed_value % 12, y + 5, 2, 1, "grass_dark")
			_art.box(x + seed_value % 12 + 1, y + 3, 1, 2, "grass_dark")
			if seed_value % 9 == 0:
				_art.flower(Vector2(x + 8, y + 12), "cream")
				_art.origin = Vector2.ZERO
	# The river is drawn in stepped bands on the same one-pixel grid as the sprites.
	for y: int in range(0, ceili(world.y), 4):
		var river_x: int = 5 + floori(sin(y / 47.0) * 5)
		_art.box(river_x - 3, y, 19, 4, "sand")
		_art.box(river_x, y, 13, 4, "water_dark")
		_art.box(river_x + 2, y, 10, 4, "water")
		if y % 12 == 0:
			_art.box(river_x + (frame / 3 + y) % 5, y, 5, 1, "water_light")
	var middle: float = floorf(world.x / 2)
	var previous: Vector2 = _campfire_position()
	for row: int in visible_capacity() / 3:
		var first: int = visible_start() + row * 3
		if first >= state.buildings.size():
			break
		var junction := Vector2(middle + (14 if row % 2 == 0 else -18), centre(first + 1).y + 17)
		_path(previous, junction, (previous + junction) / 2 + Vector2(-16, 0))
		for column: int in 3:
			var plot: int = first + column
			if plot < state.buildings.size():
				var doorstep: Vector2 = centre(plot) + Vector2(0, 12)
				_path(doorstep, junction, (doorstep + junction) / 2 + Vector2(0, 12))
		previous = junction
	var river_path := Vector2(25, centre(visible_start()).y + 14)
	_path(river_path, centre(visible_start()) + Vector2(0, 12), river_path + Vector2(22, 10))
	_art.origin = Vector2.ZERO
	var bridge_y: int = int(centre(0).y) + 12
	_art.box(0, bridge_y + 1, 28, 9, "bark")
	for plank: int in 7:
		_art.box(plank * 4, bridge_y, 3, 9, "plank")
	_art.box(0, bridge_y - 1, 28, 2, "wood")
	_art.box(0, bridge_y + 10, 28, 2, "wood")
	for side: int in 2:
		for index: int in range(0, ceili(world.y / 54)):
			_art.tree(Vector2(8 if side == 0 else world.x - 4, index * 54 + 51), frame / 8)
	for index: int in 6:
		_art.tree(Vector2(25 + index * 43, 61 + index % 2 * 8), frame / 8)
	_art.campfire(_campfire_position(), frame)
	_art.origin = _campfire_position()
	_art.box(-33, -3, 15, 6, "bark")
	_art.box(-33, -4, 15, 4, "timber")
	_art.box(20, -3, 15, 6, "bark")
	_art.box(20, -4, 15, 4, "timber")
	for index: int in 7:
		_art.flower(
			Vector2(35 + index * 28, _campfire_position().y + 14 + index % 3 * 5),
			"rose" if index % 2 else "cream"
		)


func _path(start: Vector2, finish: Vector2, bend: Vector2) -> void:
	_art.origin = Vector2.ZERO
	var steps: int = maxi(1, ceili((start.distance_to(bend) + bend.distance_to(finish)) / 2))
	for edge: bool in [true, false]:
		var width: int = 9 if edge else 7
		for step: int in range(steps + 1):
			var weight: float = float(step) / steps
			var point: Vector2 = start.lerp(bend, weight).lerp(bend.lerp(finish, weight), weight)
			_art.box(
				point.x - width / 2,
				point.y - width / 2,
				width,
				width,
				"path_dark" if edge else "path"
			)


func _draw_plot(plot: int, frame: int) -> void:
	var point: Vector2 = centre(plot)
	var building: Dictionary = state.buildings[plot]
	_art.origin = point
	if selected == plot:
		for x: int in [-30, 26]:
			_art.box(x, 7, 5, 2, "cream")
			_art.box(x, 3, 2 if x < 0 else 5, 4, "cream")
			_art.box(x, -51, 5, 2, "cream")
	if building.is_empty():
		_art.box(-4, -16, 2, 17, "wood")
		_art.box(-13, -27, 23, 14, "bark")
		_art.box(-12, -26, 21, 11, "plank")
		_art.box(-4, -24, 3, 8, "leaf_dark")
		_art.box(-7, -21, 9, 2, "leaf_dark")
		return
	if building.remaining > 0:
		_art.scaffold(point, frame)
	else:
		_art.building(point, building.kind, state.stage(plot), frame)
		_art.origin = point
		for level: int in int(building.level):
			_art.box(-5 + level * 4, 6, 2, 2, "cream")
		if building.tended > 0:
			_art.box(23, -49, 7, 7, "cream")
			_art.box(25, -48, 3, 5, "leaf")
	if _sparkles.has(plot) and not reduced_motion:
		_art.origin = point
		for spark: int in 5:
			var y: float = -20 - (1.5 - float(_sparkles[plot])) * 18
			_art.box(-24 + spark * 11, y - spark % 2 * 12, 2, 3, "sun")


func _draw_neighbours(frame: int) -> void:
	for scene: Dictionary in state.shared_scenes():
		var pair := Vector2i(scene.a, scene.b)
		if (
			pair.x < visible_start()
			or pair.y < visible_start()
			or pair.x >= visible_start() + visible_capacity()
			or pair.y >= visible_start() + visible_capacity()
		):
			continue
		var phase: float = fmod(float(state.elapsed) + fmod(clock, 1.0), 10.0) / 10.0
		var travel: float = clampf(minf(phase * 3, (1.0 - phase) * 3), 0, 1)
		var position_on_path: Vector2 = (centre(pair.x) + Vector2(0, 15)).lerp(
			centre(pair.y) + Vector2(0, 15), travel
		)
		if reduced_motion:
			position_on_path = centre(pair.y) + Vector2(0, 15)
		_art.person(
			position_on_path,
			frame,
			false,
			scene.id == "gardening" and phase > 0.34 and phase < 0.66
		)
		_art.origin = position_on_path.round()
		match scene.id:
			"firewood":
				_art.box(3, -8, 7, 4, "bark")
				_art.box(4, -8, 6, 1, "timber")
				_art.box(3, -7, 1, 2, "plank")
			"flour":
				_art.box(4, -10, 6, 7, "cream")
				_art.box(5, -11, 4, 2, "plank")
				_art.box(6, -7, 2, 2, "gold")
			"gathering":
				_art.box(6, -10, 3, 4, "gold")
				_art.box(6, -10, 3, 1, "cream")
