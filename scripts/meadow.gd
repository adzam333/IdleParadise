class_name ParadiseMeadow
extends Control

signal plot_selected(plot: int)

const State = preload("res://scripts/game_state.gd")
const CENTRES: Array[Vector2] = [
	Vector2(112, 132),
	Vector2(222, 104),
	Vector2(332, 132),
	Vector2(112, 248),
	Vector2(222, 220),
	Vector2(332, 248),
]
const INK := Color("#405e52")
const CREAM := Color("#fff2cf")
const ROSE := Color("#d87970")
const LEAF := Color("#5c9871")

var state: State
var selected: int = 0
var clock: float = 0.0
var reduced_motion: bool = false
var _stages: Array[int] = [0, 0, 0, 0, 0, 0]
var _bounce: Array[float] = [0, 0, 0, 0, 0, 0]


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	tooltip_text = "Arrow keys select a plot. Tab moves to the action controls."
	custom_minimum_size = Vector2(0, 300)
	size_flags_vertical = Control.SIZE_EXPAND_FILL


func _process(delta: float) -> void:
	if not reduced_motion:
		clock += delta
	for plot: int in _bounce.size():
		_bounce[plot] = maxf(0.0, _bounce[plot] - delta)
	queue_redraw()


func sync() -> void:
	for plot: int in _stages.size():
		var next: int = state.stage(plot)
		if next > _stages[plot]:
			_bounce[plot] = 1.0
		_stages[plot] = next
	queue_redraw()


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
			cell = cell.clamp(Vector2i.ZERO, Vector2i(2, 1))
			_select_plot(cell.y * 3 + cell.x)
			return
	var position_on_meadow: Vector2
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		position_on_meadow = event.position
	elif event is InputEventScreenTouch and event.pressed:
		position_on_meadow = event.position
	else:
		return
	var point := (position_on_meadow - _offset()) / _scale()
	for plot: int in CENTRES.size():
		if Rect2(CENTRES[plot] - Vector2(49, 73), Vector2(98, 102)).has_point(point):
			grab_focus()
			_select_plot(plot)
			return


func _select_plot(plot: int) -> void:
	selected = plot
	plot_selected.emit(plot)
	queue_redraw()
	accept_event()


func _scale() -> float:
	return minf(size.x / 444.0, size.y / 340.0)


func _offset() -> Vector2:
	return (size - Vector2(444, 340) * _scale()) / 2.0


func plot_screen_position(plot: int) -> Vector2:
	return global_position + _offset() + CENTRES[plot] * _scale()


func _draw() -> void:
	draw_set_transform(_offset(), 0, Vector2.ONE * _scale())
	_draw_land()
	if state == null:
		return
	for plot: int in CENTRES.size():
		_draw_plot(plot)
	_draw_neighbours()
	draw_set_transform(Vector2.ZERO)
	if has_focus():
		var focus := _box(Color.TRANSPARENT, 12)
		focus.border_color = INK
		focus.set_border_width_all(2)
		draw_style_box(focus, Rect2(Vector2.ONE, size - Vector2.ONE * 2))


func _draw_land() -> void:
	_cloud(Vector2(65 + sin(clock * 0.08) * 12, 25), 0.8)
	_cloud(Vector2(360 + sin(clock * 0.06) * 15, 40), 1.0)
	var outline := PackedVector2Array(
		[
			Vector2(9, 130),
			Vector2(220, 58),
			Vector2(434, 132),
			Vector2(424, 276),
			Vector2(222, 334),
			Vector2(20, 276),
		]
	)
	var lower := outline.duplicate()
	for index: int in lower.size():
		lower[index].y += 9
	draw_colored_polygon(lower, Color("#9abb87"))
	draw_colored_polygon(outline, Color("#c8dfa5"))
	draw_polyline(
		PackedVector2Array(
			[
				Vector2(36, 183),
				Vector2(113, 178),
				Vector2(221, 148),
				Vector2(333, 178),
				Vector2(405, 183),
			]
		),
		Color("#e8d8af"),
		20,
		true
	)
	draw_polyline(
		PackedVector2Array(
			[
				Vector2(221, 148),
				Vector2(222, 285),
				Vector2(222, 329),
			]
		),
		Color("#e8d8af"),
		18,
		true
	)
	for index: int in 42:
		var point := Vector2(32 + (index * 73) % 375, 144 + (index * 47) % 140)
		if absf(point.x - 222) < 18:
			continue
		draw_line(point, point + Vector2(-2, -5), Color("#9ebe87"), 1.5, true)
		draw_line(point, point + Vector2(3, -4), Color("#9ebe87"), 1.5, true)
		if index % 6 == 0:
			_flower(point - Vector2(0, 5), Color("#fff4c9"), 2)
	_tree(Vector2(36, 126), 0.7)
	_tree(Vector2(404, 133), 0.9)
	_tree(Vector2(45, 276), 0.65)
	_tree(Vector2(389, 275), 0.7)
	for index: int in 6:
		var x: float = 156 + index * 22
		draw_line(Vector2(x, 305), Vector2(x, 317), CREAM, 4, true)
	draw_line(Vector2(153, 309), Vector2(270, 309), CREAM, 3, true)
	_flower(Vector2(285, 310), ROSE, 4)
	_flower(Vector2(297, 302), Color("#ecc965"), 3)
	var butterfly := Vector2(290 + sin(clock * 0.7) * 25, 60 + cos(clock) * 8)
	draw_circle(butterfly + Vector2(-3, -1), 4, Color("#f0b078"))
	draw_circle(butterfly + Vector2(3, -1), 4, Color("#f0b078"))
	draw_line(butterfly - Vector2(0, 3), butterfly + Vector2(0, 4), INK, 1.5)


func _draw_plot(plot: int) -> void:
	var centre: Vector2 = CENTRES[plot]
	var building: Dictionary = state.buildings[plot]
	_ellipse(centre + Vector2(0, 3), Vector2(47, 17), Color("#a9c78f"))
	if plot == selected:
		_ellipse(centre + Vector2(0, 3), Vector2(49, 19), Color("#ffefb8"))
		_ellipse(centre + Vector2(0, 3), Vector2(44, 15), Color("#b3cc95"))
	if building.is_empty():
		_draw_empty(centre, plot == selected)
		return
	var bounce: float = sin(_bounce[plot] * PI) * 0.1 if not reduced_motion else 0.0
	draw_set_transform(_offset() + centre * _scale(), 0, Vector2(1, 1 + bounce) * _scale())
	if building.remaining > 0:
		_scaffolding(building)
	else:
		match building.kind:
			"cottage":
				_cottage(state.stage(plot))
			"garden":
				_garden(state.stage(plot))
			"bakery":
				_bakery(state.stage(plot))
		for level: int in int(building.level):
			draw_circle(Vector2(-6 + level * 6, 15), 2, Color("#fff5d6"))
	draw_set_transform(_offset(), 0, Vector2.ONE * _scale())
	if _bounce[plot] > 0.0 and not reduced_motion:
		for spark: int in 5:
			var angle: float = spark * TAU / 5
			var radius: float = 20 + (1 - _bounce[plot]) * 35
			draw_circle(
				centre + Vector2(cos(angle), sin(angle)) * radius - Vector2(0, 25),
				2,
				Color(1, 0.94, 0.6, _bounce[plot])
			)


func _draw_empty(centre: Vector2, active: bool) -> void:
	draw_line(centre + Vector2(0, -5), centre + Vector2(0, -30), Color("#b79973"), 4)
	var sign := Rect2(centre - Vector2(17, 44), Vector2(34, 27))
	draw_style_box(_box(Color("#fff4d8") if active else Color("#e7eed0"), 7), sign)
	draw_line(centre + Vector2(-6, -30), centre + Vector2(6, -30), LEAF, 2.5, true)
	draw_line(centre + Vector2(0, -36), centre + Vector2(0, -24), LEAF, 2.5, true)


func _scaffolding(building: Dictionary) -> void:
	_rect(Rect2(-31, -22, 62, 23), Color("#b8a37e"), 3)
	for x: int in [-35, 0, 35]:
		draw_line(Vector2(x, 4), Vector2(x, -62), Color("#aa8762"), 4, true)
	for y: int in [-56, -28]:
		draw_line(Vector2(-39, y), Vector2(39, y), Color("#d9b58a"), 4, true)
	draw_line(Vector2(-35, 2), Vector2(35, -58), Color("#d9b58a"), 3, true)
	var bob: float = sin(clock * 8) * 2 if not reduced_motion else 0.0
	_person(Vector2(20, -5 + bob), Color("#eebd63"), true)
	_rect(Rect2(-24, -72, 48, 7), Color("#e8edd6"), 3)
	var total: float = float(State.Catalog.LINES[building.kind].seconds)
	_rect(Rect2(-24, -72, 48 * (1 - float(building.remaining) / total), 7), LEAF, 3)


func _cottage(stage: int) -> void:
	var height: float = 27 if stage == 1 else 40
	_rect(Rect2(-31, -height, 62, height + 3), CREAM, 4)
	draw_colored_polygon(
		PackedVector2Array(
			[
				Vector2(1, -height),
				Vector2(31, -height),
				Vector2(31, 3),
				Vector2(1, 3),
			]
		),
		Color("#eddaad")
	)
	draw_colored_polygon(
		PackedVector2Array(
			[
				Vector2(-39, -height + 2),
				Vector2(0, -height - 29),
				Vector2(39, -height + 2),
			]
		),
		ROSE
	)
	draw_polyline(
		PackedVector2Array(
			[
				Vector2(-39, -height + 2),
				Vector2(0, -height - 29),
				Vector2(39, -height + 2),
			]
		),
		Color("#ac6059"),
		3,
		true
	)
	_rect(Rect2(-9, -23, 18, 26), Color("#789285"), 6)
	draw_circle(Vector2(4, -10), 1.5, CREAM)
	if stage >= 2:
		_window(Vector2(-23, -29))
		_window(Vector2(20, -29))
		_rect(Rect2(20, -73, 9, 22), Color("#e7c1a5"), 2)
		_smoke(Vector2(24, -76))
	if stage == 3:
		_rect(Rect2(-12, -68, 24, 17), CREAM, 2)
		draw_colored_polygon(
			PackedVector2Array(
				[
					Vector2(-16, -67),
					Vector2(0, -81),
					Vector2(16, -67),
				]
			),
			ROSE
		)
		_window(Vector2(0, -61))
		for x: int in [-26, 24]:
			_rect(Rect2(x - 9, -13, 18, 7), Color("#b88560"), 2)
			for petal: int in 3:
				_flower(Vector2(x - 6 + petal * 6, -17), Color("#eea291"), 3)
		draw_line(Vector2(-34, 2), Vector2(-34, -42), LEAF, 3, true)


func _garden(stage: int) -> void:
	for row: int in 3:
		_rect(Rect2(-36, -37 + row * 13, 72, 10), Color("#a47b60"), 4)
		for column: int in 5:
			var point := Vector2(-27 + column * 14, -32 + row * 13)
			var sway: float = sin(clock * 1.8 + column + row) * 2 if not reduced_motion else 0.0
			draw_line(point, point + Vector2(sway, -11), LEAF, 2, true)
			draw_line(point - Vector2(0, 4), point + Vector2(-5, -9), LEAF, 2, true)
			if stage >= 2:
				var colors: Array[Color] = [Color("#f3ce71"), ROSE, Color("#f8edcf")]
				_flower(point + Vector2(sway, -12), colors[(column + row) % 3], 3.5)
	if stage >= 3:
		draw_arc(Vector2(0, -39), 30, PI, TAU, 20, Color("#f9efd1"), 5, true)
		for x: int in [-30, 30]:
			draw_line(Vector2(x, -39), Vector2(x, -8), CREAM, 4, true)
			_flower(Vector2(x, -39), ROSE, 5)
		_flower(Vector2(0, -69), Color("#f6db87"), 5)
	_rect(Rect2(32, -15, 12, 15), Color("#81adb1"), 3)
	draw_arc(Vector2(43, -10), 6, -PI / 2, PI / 2, 10, Color("#81adb1"), 2, true)


func _bakery(stage: int) -> void:
	if stage == 1:
		_rect(Rect2(-30, -27, 60, 27), Color("#e4bc86"), 3)
		draw_circle(Vector2(-22, 3), 5, INK)
		draw_circle(Vector2(22, 3), 5, INK)
	else:
		_rect(Rect2(-34, -48, 68, 50), Color("#f5ddb3"), 4)
		_rect(Rect2(-40, -60, 80, 16), Color("#90afb0"), 5)
		_rect(Rect2(12, -26, 15, 28), Color("#73918b"), 3)
		_window(Vector2(-20, -36))
		for stripe: int in 6:
			var tint: Color = CREAM if stripe % 2 == 0 else ROSE
			_rect(Rect2(-35 + stripe * 12, -30, 12, 12), tint, 3)
	_rect(Rect2(-35, -9, 70, 9), Color("#b98b64"), 2)
	for bread: int in 4:
		_ellipse(Vector2(-23 + bread * 14, -14), Vector2(6, 5), Color("#e7b660"))
		draw_line(Vector2(-24 + bread * 14, -17), Vector2(-21 + bread * 14, -13), CREAM, 1)
	if stage >= 3:
		_rect(Rect2(22, -82, 11, 27), Color("#d69a80"), 2)
		_smoke(Vector2(27, -86))
		draw_line(Vector2(-30, -59), Vector2(-30, -86), INK, 2)
		draw_colored_polygon(
			PackedVector2Array(
				[
					Vector2(-30, -86),
					Vector2(-9, -80),
					Vector2(-30, -74),
				]
			),
			Color("#eabb66")
		)
		_flower(Vector2(-37, -4), ROSE, 5)


func _draw_neighbours() -> void:
	for pair: Vector2i in state.neighbour_pairs():
		var phase: float = fmod(float(state.elapsed) + fmod(clock, 1.0), 10.0) / 10.0
		var home: Vector2 = CENTRES[pair.x] + Vector2(0, 19)
		var garden: Vector2 = CENTRES[pair.y] + Vector2(0, 19)
		var travel: float = minf(phase * 3, (1.0 - phase) * 3)
		var position_on_path: Vector2 = home.lerp(garden, clampf(travel, 0, 1))
		if reduced_motion:
			position_on_path = garden
		_person(position_on_path, Color("#df977d"), false)
		if phase > 0.34 and phase < 0.66:
			for drop: int in 3:
				draw_circle(
					position_on_path + Vector2(8 + drop * 3, -4 + drop * 3), 1.5, Color("#6ba9b2")
				)
			_flower(garden + Vector2(0, -34), Color("#f7d16e"), 4)


func _person(point: Vector2, shirt: Color, hard_hat: bool) -> void:
	var bob: float = sin(clock * 6) if not reduced_motion else 0.0
	_ellipse(point + Vector2(0, 2), Vector2(6, 2), Color("#8ca57c"))
	draw_line(point + Vector2(-2, 0), point + Vector2(-2, -5), INK, 2.5)
	draw_line(point + Vector2(3, 0), point + Vector2(3, -5), INK, 2.5)
	_rect(Rect2(point + Vector2(-5, -13 + bob), Vector2(10, 10)), shirt, 3)
	draw_circle(point + Vector2(0, -17 + bob), 5, Color("#f1d1a7"))
	_rect(
		Rect2(point + Vector2(-6, -22 + bob), Vector2(12, 4)),
		Color("#f0c765") if hard_hat else Color("#7c7359"),
		2
	)


func _window(point: Vector2) -> void:
	_rect(Rect2(point - Vector2(5, 5), Vector2(10, 11)), Color("#7ba6a3"), 2)
	draw_line(point + Vector2(0, -5), point + Vector2(0, 6), CREAM, 1.5)


func _smoke(point: Vector2) -> void:
	for index: int in 3:
		var rise: float = fmod(clock * 9 + index * 12, 38)
		draw_circle(
			point + Vector2(sin(rise * 0.1) * 4, -rise),
			3 + rise * 0.07,
			Color(1, 0.97, 0.88, 0.5 * (1 - rise / 38))
		)


func _tree(point: Vector2, scale_factor: float) -> void:
	draw_line(point, point - Vector2(0, 30) * scale_factor, Color("#9b8962"), 6 * scale_factor)
	for offset: Vector2 in [Vector2(-10, -31), Vector2(9, -32), Vector2(0, -45)]:
		draw_circle(point + offset * scale_factor, 17 * scale_factor, Color("#79a77d"))
	draw_circle(point + Vector2(-6, -45) * scale_factor, 11 * scale_factor, Color("#94bc8a"))


func _flower(point: Vector2, color: Color, radius: float) -> void:
	for petal: int in 4:
		var angle: float = petal * PI / 2
		draw_circle(point + Vector2(cos(angle), sin(angle)) * radius * 0.6, radius * 0.6, color)
	draw_circle(point, radius * 0.4, Color("#e5b867"))


func _cloud(point: Vector2, scale_factor: float) -> void:
	for offset: Vector2 in [Vector2(-17, 0), Vector2(0, -8), Vector2(17, 0)]:
		draw_circle(point + offset * scale_factor, 17 * scale_factor, Color("#f8fbec"))


func _ellipse(point: Vector2, radius: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for index: int in 32:
		var angle: float = index * TAU / 32
		points.append(point + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	draw_colored_polygon(points, color)


func _rect(rect: Rect2, color: Color, radius: int) -> void:
	draw_style_box(_box(color, radius), rect)


func _box(color: Color, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	return box
