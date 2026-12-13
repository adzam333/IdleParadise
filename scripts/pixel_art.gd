class_name ParadisePixelArt
extends RefCounted

# Original pixel artwork. Visuals CC0; implementation MIT (see art_licenses.json).
const PALETTE: Dictionary = {
	"ink": "#343f40",
	"bark": "#664d43",
	"wood": "#9b7155",
	"timber": "#c39a68",
	"plank": "#e3bf86",
	"cream": "#fff2ce",
	"paper": "#fffae8",
	"sand": "#e9cf98",
	"path": "#d8b980",
	"path_dark": "#bf9f70",
	"earth": "#866547",
	"soil": "#aa7a50",
	"grass": "#98bd6b",
	"grass_light": "#a8c878",
	"grass_dark": "#85aa60",
	"moss": "#739451",
	"leaf_dark": "#416d51",
	"leaf": "#568359",
	"leaf_mid": "#70a160",
	"leaf_light": "#8eba6c",
	"leaf_gold": "#b1cd7a",
	"pine": "#365d4e",
	"roof_dark": "#874d4b",
	"roof": "#b56559",
	"roof_light": "#d57e67",
	"rose": "#e7a089",
	"pink": "#f5c3a6",
	"gold_dark": "#b58a4c",
	"gold": "#e9b85f",
	"sun": "#ffdb81",
	"water_dark": "#4b8897",
	"water": "#6caab3",
	"water_light": "#92c8c7",
	"foam": "#c1e1d2",
	"blue_dark": "#4c657b",
	"blue": "#7297ad",
	"blue_light": "#a6bec4",
	"purple": "#86718d",
	"lavender": "#b09cba",
	"skin_dark": "#c18d6b",
	"skin": "#edbd8a",
	"skin_light": "#ffdaa3",
	"hair": "#59433d",
	"rust": "#b47951",
	"stone_dark": "#78817b",
	"stone": "#a0a997",
	"stone_light": "#c2c8ae",
	"white": "#fffce8",
}

var canvas: CanvasItem
var origin := Vector2.ZERO


func _init(target: CanvasItem) -> void:
	canvas = target


func box(x: float, y: float, width: float, height: float, color: String) -> void:
	canvas.draw_rect(
		Rect2(origin + Vector2(x, y).round(), Vector2(width, height)), Color(PALETTE[color])
	)


func flower(point: Vector2, color: String = "cream") -> void:
	origin = point.round()
	box(0, 0, 1, 4, "leaf_dark")
	box(-2, -2, 5, 3, color)
	box(-1, -3, 3, 5, color)
	box(0, -1, 1, 1, "gold")


func tree(point: Vector2, frame: int = 0, small: bool = false) -> void:
	origin = point.round()
	var sway: int = frame % 2
	box(-12, -1, 25, 4, "grass_dark")
	box(-3, -16, 7, 18, "bark")
	box(-2, -15, 3, 16, "wood")
	box(3, -3, 3, 4, "wood")
	var layers: Array[Vector4i] = [
		Vector4i(-15, -26, 30, 11),
		Vector4i(-20, -37, 39, 13),
		Vector4i(-17, -46, 34, 12),
		Vector4i(-11, -53, 22, 11),
		Vector4i(-5, -57, 11, 9),
	]
	if small:
		layers = [Vector4i(-10, -23, 20, 12), Vector4i(-12, -32, 24, 13), Vector4i(-6, -38, 12, 10)]
	for layer: Vector4i in layers:
		box(layer.x + sway, layer.y, layer.z, layer.w, "leaf_dark")
		box(layer.x + sway + 1, layer.y, layer.z - 3, layer.w - 3, "leaf")
		box(layer.x + sway + 2, layer.y, layer.z - 7, 4, "leaf_mid")
		box(layer.x + sway + 4, layer.y, 5, 2, "leaf_light")
	box(-6, -29, 3, 2, "leaf_light")
	box(8, -34, 2, 2, "leaf_gold")
	box(-13, -22, 4, 2, "leaf_mid")


func person(point: Vector2, frame: int, caretaker: bool = false, tending: bool = false) -> void:
	origin = point.round()
	var bob: int = frame % 2
	box(-4, 0, 9, 2, "grass_dark")
	box(-3, -3, 2, 4 - bob, "ink")
	box(1, -3 + bob, 2, 3, "ink")
	box(-4, -10, 8, 7, "blue_dark" if caretaker else "roof_dark")
	box(-3, -10, 6, 5, "blue" if caretaker else "rose")
	box(-1, -9, 2, 6, "cream")
	box(-5, -9, 2, 5, "skin")
	box(4, -9, 2, 5, "skin")
	box(-4, -17, 8, 7, "hair")
	box(-3, -15, 6, 5, "skin")
	box(-2, -13, 1, 1, "ink")
	box(2, -13, 1, 1, "ink")
	if caretaker:
		box(-6, -17, 12, 2, "gold_dark")
		box(-4, -21, 8, 5, "plank")
		box(-4, -18, 8, 1, "roof")
		box(-3, -21, 5, 1, "cream")
	if tending:
		box(5, -9, 5, 5, "water_dark")
		box(6, -10, 3, 1, "water_light")
		box(10, -8, 3, 2, "water")
		for drop: int in 3:
			box(13 + drop * 2, -6 + drop * 2 + bob, 1, 2, "foam")


func campfire(point: Vector2, frame: int) -> void:
	origin = point.round()
	box(-11, -1, 22, 5, "path_dark")
	for rock: Vector2i in [Vector2i(-9, 0), Vector2i(-5, 3), Vector2i(3, 3), Vector2i(7, 0)]:
		box(rock.x, rock.y, 4, 3, "stone_dark")
		box(rock.x, rock.y, 3, 1, "stone_light")
	box(-5, -2, 11, 3, "bark")
	box(-4, -3, 9, 2, "wood")
	box(-3, -8, 6, 6, "roof_light")
	box(-2, -12 - frame % 2, 4, 9, "gold")
	box(-1, -9, 2, 6, "sun")
	box(1, -16 - frame % 3, 1, 2, "cream")


func building(point: Vector2, kind: String, stage: int, frame: int) -> void:
	origin = point.round()
	box(-25, -8, 51, 13, "grass_dark")
	box(-24, -10, 48, 11, "stone_dark")
	box(-23, -10, 46, 8, "stone")
	if kind == "garden":
		_garden(stage, frame)
	elif kind == "bakery" and stage == 1:
		_stall()
	else:
		_house(stage, kind, frame)
	if stage == 3:
		for offset: Vector2 in [Vector2(-22, -2), Vector2(24, -6)]:
			flower(point + offset, "rose")
	origin = point.round()


func scaffold(point: Vector2, frame: int) -> void:
	origin = point.round()
	box(-22, -9, 44, 12, "soil")
	for x: int in [-23, 0, 23]:
		box(x, -46, 2, 49, "bark")
		box(x, -46, 1, 48, "plank")
	for y: int in [-42, -25, -8]:
		box(-26, y, 53, 3, "wood")
		box(-26, y, 53, 1, "plank")
	for step: int in 6:
		box(-17 + step * 6, -7 - step * 6, 7, 2, "timber")
	box(-12, -9, 20, 9, "stone")
	box(-12, -9, 20, 1, "stone_light")
	person(point + Vector2(14, 3), frame, true, frame % 2 == 0)


func _house(stage: int, kind: String, frame: int) -> void:
	var height: int = 22 + stage * 5
	var roof_color: String = "blue" if kind == "bakery" else "roof"
	var roof_dark: String = "blue_dark" if kind == "bakery" else "roof_dark"
	var roof_light: String = "blue_light" if kind == "bakery" else "roof_light"
	box(-21, -height, 43, height - 3, "wood")
	box(-20, -height, 32, height - 5, "cream")
	box(12, -height, 9, height - 5, "sand")
	for x: int in [-20, 9, 19]:
		box(x, -height, 2, height - 4, "timber")
	box(-20, -8, 40, 2, "timber")
	for row: int in 10:
		var extent: int = 9 + row * 2
		box(-extent, -height - 21 + row * 2, extent * 2 + 1, 3, roof_dark)
		box(-extent + 1, -height - 21 + row * 2, extent * 2 - 2, 2, roof_color)
		for tile: int in range(-extent + 3, extent - 2, 7):
			box(tile, -height - 21 + row * 2, 4, 1, roof_light)
	box(-29, -height - 1, 59, 3, roof_dark)
	box(-6, -19, 11, 15, "bark")
	box(-5, -18, 8, 14, "wood")
	box(1, -11, 1, 2, "gold")
	_window(-15, -22)
	_window(12, -22)
	box(-8, -4, 15, 3, "stone_light")
	if stage >= 2:
		box(14, -height - 27, 7, 16, "roof_dark")
		box(15, -height - 27, 5, 15, "rose")
		box(13, -height - 29, 9, 3, "sand")
		for puff: int in 3:
			var drift: int = (frame + puff * 3) % 12
			box(15 + drift / 4, -height - 30 - drift * 2, 4 + puff, 2, "cream")
	if kind == "bakery":
		for stripe: int in 9:
			box(-23 + stripe * 5, -19, 5, 6, "cream" if stripe % 2 == 0 else "rose")
		box(-23, -13, 45, 2, "roof_dark")
		box(-18, -10, 11, 6, "wood")
		for bread: int in 3:
			box(-17 + bread * 3, -12, 3, 2, "gold")
	if stage == 3:
		box(-7, -height - 15, 14, 13, "sand")
		for row: int in 5:
			box(-2 - row * 2, -height - 23 + row * 2, 5 + row * 4, 2, roof_dark)
		_window(-3, -height - 11)
		for x: int in [-17, 12]:
			box(x - 2, -13, 11, 3, "bark")
			box(x - 1, -14, 9, 2, "leaf")
			box(x, -16, 2, 2, "rose")
			box(x + 5, -16, 2, 2, "cream")
		box(-23, -25, 2, 20, "leaf_dark")
		for leaf: int in 5:
			box(-25 + leaf % 2 * 3, -26 + leaf * 4, 4, 2, "leaf_mid")


func _window(x: int, y: int) -> void:
	box(x, y, 7, 8, "bark")
	box(x + 1, y + 1, 5, 5, "water_dark")
	box(x + 1, y + 1, 2, 2, "foam")
	box(x + 3, y + 1, 1, 6, "cream")
	box(x + 1, y + 4, 5, 1, "cream")


func _stall() -> void:
	box(-21, -22, 42, 19, "wood")
	box(-20, -21, 40, 3, "plank")
	for x: int in [-22, 20]:
		box(x, -38, 2, 36, "bark")
	for stripe: int in 10:
		box(-24 + stripe * 5, -39, 5, 8, "cream" if stripe % 2 == 0 else "rose")
	box(-25, -32, 52, 2, "roof_dark")
	for bread: int in 5:
		box(-17 + bread * 8, -26, 6, 4, "gold_dark")
		box(-16 + bread * 8, -27, 4, 3, "gold")
		box(-15 + bread * 8, -27, 1, 2, "cream")


func _garden(stage: int, frame: int) -> void:
	var base: Vector2 = origin
	for row: int in 3:
		box(-23, -26 + row * 10, 33, 7, "earth")
		box(-22, -25 + row * 10, 31, 2, "soil")
		for column: int in 4:
			var point: Vector2 = base + Vector2(-20 + column * 8, -25 + row * 10)
			if stage >= 2:
				flower(point, ["rose", "gold", "cream"][(row + column) % 3])
			else:
				origin = point
				box(0, -3, 1, 5, "leaf")
				box(-2, -3, 5, 2, "leaf_light")
			origin = base
	if stage >= 2:
		box(14, -24, 10, 17, "stone_dark")
		box(15, -25, 9, 14, "stone")
		box(16, -25, 7, 3, "water_dark")
		box(13, -34, 2, 13, "wood")
		box(24, -34, 2, 13, "wood")
		box(11, -37, 17, 4, "roof_dark")
		box(13, -40, 13, 3, "roof")
		box(18, -32, 1, 10, "cream")
	if stage == 3:
		for x: int in [-25, 9]:
			box(x, -48, 2, 26, "cream")
		box(-25, -49, 36, 3, "plank")
		for leaf: int in 8:
			box(-24 + leaf * 4, -49 + leaf % 2 * 2, 4, 3, "leaf")
			box(-23 + leaf * 4, -50 + (leaf + frame / 4) % 2, 2, 2, "rose")
