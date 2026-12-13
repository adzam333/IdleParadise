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
const EMBLEM_COLORS: Dictionary = {
	"r": "roof",
	"g": "wood",
	"d": "bark",
	"l": "leaf_dark",
	"b": "water_dark",
	"s": "stone_dark",
	"p": "purple",
	"w": "white",
	"i": "ink",
}
const EMBLEMS: Dictionary = {
	"cottage":
	[
		".rr...rr.",
		"rrrr.rrrr",
		"rrrrrrrrr",
		".rrrrrrr.",
		"..rrrrr..",
		"...rrr...",
		"....r....",
	],
	"garden":
	[
		"..bb.....",
		".b..b....",
		".bbbbbb..",
		".bwbbbb.b",
		".bbbbbbb.",
		"...bbb...",
		".......b.",
	],
	"bakery":
	[
		".ggg.ggg.",
		"gd.dg.dgd",
		"g..gdg..g",
		".g.gdg.g.",
		"..ggggg..",
		"..g.g.g..",
		".g.g.g.g.",
		".g..g..g.",
		"..gg.gg..",
	],
	"woodcutter":
	[
		"....ssss.",
		"...sssss.",
		"...sssss.",
		"....ss...",
		"...dd....",
		"..dd.....",
		".dd......",
		"dd.......",
	],
	"forager":
	[
		"...ll....",
		"..lll....",
		"..p.pp...",
		".pppppp..",
		".pppppp..",
		"..pppp...",
		"...pp....",
	],
	"windmill":
	[
		"....g....",
		"..g.g.g..",
		"...ggg...",
		"..g.g.g..",
		"...ggg...",
		"....g....",
		"...ddd...",
		"....d....",
	],
	"tavern":
	[
		".wwwww...",
		".gggggii.",
		".ggwggi.i",
		".gggggi.i",
		".gggggii.",
		".ggggg...",
		".ddddd...",
	],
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
	match kind:
		"garden":
			_garden(stage, frame)
		"bakery":
			_bakery(stage, frame)
		"woodcutter":
			_woodcutter(stage, frame)
		"forager":
			_forager(stage)
		"windmill":
			_windmill(stage, frame)
		"tavern":
			_tavern(stage, frame)
		_:
			_house(stage, kind, frame)
	if stage == 3:
		for offset: Vector2 in [Vector2(-22, -2), Vector2(24, -6)]:
			flower(point + offset, "rose")
	_emblem(point, kind, stage)
	origin = point.round()


func _emblem(point: Vector2, kind: String, stage: int) -> void:
	var pixels: int = 2 if kind == "bakery" else 1
	var rows: Array = EMBLEMS[kind]
	var width: int = str(rows[0]).length() * pixels + 4
	var height: int = rows.size() * pixels + 4
	origin = (
		point.round()
		+ (Vector2(5, -66 if stage >= 2 else -40) if kind == "bakery" else Vector2(14, -34))
	)
	box(width / 2, height, 2, 8, "bark")
	box(0, 0, width, height, "bark")
	box(1, 1, width - 2, height - 2, "plank")
	box(2, 2, width - 4, height - 4, "cream")
	for y: int in rows.size():
		var row: String = rows[y]
		for x: int in row.length():
			var pixel: String = row[x]
			if pixel != ".":
				box(2 + x * pixels, 2 + y * pixels, pixels, pixels, EMBLEM_COLORS[pixel])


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


func _bakery(stage: int, frame: int) -> void:
	if stage == 1:
		_stall()
		return
	box(-25, -34, 51, 30, "wood")
	box(-24, -34, 49, 27, "sand")
	box(-27, -40, 54, 7, "blue_dark")
	box(-24, -45, 48, 7, "blue")
	box(-22, -47, 44, 3, "blue_light")
	box(-19, -60, 12, 19, "roof_dark")
	box(-18, -60, 10, 18, "roof")
	for brick: int in 4:
		box(-18, -58 + brick * 4, 10, 1, "rose")
	box(-20, -62, 14, 3, "stone")
	for puff: int in 3:
		var drift: int = (frame + puff * 3) % 10
		box(-17 + drift / 3, -63 - drift * 2, 5, 3, "cream")
	box(-21, -21, 18, 17, "roof_dark")
	box(-18, -25, 12, 4, "roof")
	box(-17, -22, 10, 15, "bark")
	box(-15, -15, 7, 7, "gold_dark")
	box(-14, -12 - frame % 2, 5, 4 + frame % 2, "sun")
	box(1, -26, 21, 18, "wood")
	box(3, -24, 17, 13, "water_dark")
	box(4, -23, 6, 2, "foam")
	for bread: int in 3:
		box(4 + bread * 5, -15, 4, 3, "gold")
		box(5 + bread * 5, -16, 2, 2, "cream")
	box(2, -10, 20, 2, "plank")
	for stripe: int in 10:
		box(-25 + stripe * 5, -33, 5, 5, "cream" if stripe % 2 == 0 else "blue")
	if stage == 3:
		box(-27, -3, 55, 2, "plank")
		box(24, -21, 4, 18, "roof")


func _woodcutter(stage: int, frame: int) -> void:
	var height: int = 18 + stage * 5
	for log_row: int in range(-height, -3, 5):
		box(-21, log_row, 41, 5, "bark")
		box(-20, log_row, 39, 3, "wood")
		box(-20, log_row, 2, 3, "plank")
		box(17, log_row, 2, 3, "timber")
	for slope: int in 8:
		box(-25 + slope * 3, -height - 4 - slope * 2, 47 - slope * 3, 3, "leaf_dark")
		box(-24 + slope * 3, -height - 5 - slope * 2, 44 - slope * 3, 2, "leaf")
	box(-7, -23, 13, 20, "bark")
	box(-5, -22, 8, 18, "earth")
	box(-24, -8, 16, 7, "bark")
	for log_index: int in 3:
		box(-24 + log_index * 5, -8, 4, 4, "timber")
		box(-23 + log_index * 5, -7, 2, 2, "plank")
	box(15, -6, 9, 9, "bark")
	box(14, -7, 11, 3, "plank")
	var tilt: int = frame % 2 * 3
	box(18, -19 + tilt, 2, 12 - tilt, "wood")
	box(16, -21 + tilt, 7, 4, "stone")
	box(21, -21 + tilt, 3, 4, "stone_light")
	if stage >= 2:
		_window(9, -24)
		box(-23, -38, 9, 5, "plank")
	if stage == 3:
		box(-28, -28, 3, 26, "bark")
		box(-28, -28, 15, 2, "timber")
		box(-27, -24, 12, 7, "plank")
		box(-24, -23, 2, 5, "wood")


func _forager(stage: int) -> void:
	box(-18, -28, 36, 23, "wood")
	box(-16, -27, 32, 20, "plank")
	for layer: int in 10:
		var width: int = 6 + layer * 5
		box(-width / 2, -51 + layer * 2, width, 3, "leaf_dark")
		box(-width / 2 + 1, -51 + layer * 2, width - 2, 2, "leaf_mid")
	box(-6, -24, 12, 19, "bark")
	box(-4, -22, 8, 16, "earth")
	box(15, -12, 12, 9, "wood")
	box(16, -14, 10, 4, "purple")
	box(18, -15, 2, 2, "lavender")
	box(23, -13, 2, 2, "rose")
	if stage >= 2:
		box(-22, -17, 9, 13, "timber")
		box(-25, -19, 14, 3, "roof")
		box(-22, -20, 8, 2, "rose")
		box(-19, -20, 2, 2, "cream")
	if stage == 3:
		box(-24, -54, 2, 25, "wood")
		box(22, -54, 2, 25, "wood")
		box(-24, -54, 48, 2, "bark")
		for herbs: int in 6:
			box(-19 + herbs * 7, -52, 1, 4, "cream")
			box(-21 + herbs * 7, -49, 5, 5, "leaf" if herbs % 2 else "lavender")


func _windmill(stage: int, frame: int) -> void:
	var height: int = 31 + stage * 5
	box(-15, -height, 30, height - 3, "stone_dark")
	box(-13, -height, 26, height - 4, "sand")
	box(7, -height, 6, height - 4, "path_dark")
	for brick: int in 6:
		box(-12 + brick % 2 * 4, -height + brick * 6, 7, 1, "cream")
	for row: int in 6:
		box(-3 - row * 3, -height - 13 + row * 2, 6 + row * 6, 3, "roof_dark")
		box(-2 - row * 3, -height - 13 + row * 2, 4 + row * 6, 1, "roof_light")
	box(-4, -16, 8, 12, "wood")
	if stage >= 2:
		_window(-4, -30)
	var hub := Vector2(0, -height + 5)
	var angle: float = floori(frame / 2.0) * PI / 8
	for blade: int in 4:
		var direction := Vector2.from_angle(angle + blade * PI / 2)
		for length: int in range(4, 17 + stage * 4, 3):
			var point: Vector2 = (hub + direction * length).round()
			box(point.x - 2, point.y - 1, 5, 3, "cream")
			box(point.x - 1, point.y, 2, 1, "timber")
	box(-3, hub.y - 3, 6, 6, "bark")
	box(-1, hub.y - 1, 2, 2, "plank")
	if stage == 3:
		for sack: int in 3:
			box(14 + sack * 4, -8 - sack % 2 * 3, 5, 8, "plank")
			box(15 + sack * 4, -9 - sack % 2 * 3, 3, 2, "cream")


func _tavern(stage: int, frame: int) -> void:
	var height: int = 24 + stage * 6
	box(-25, -height, 50, height - 3, "bark")
	box(-23, -height, 46, height - 5, "cream")
	box(-1, -height, 3, height - 4, "wood")
	box(-23, -19, 46, 3, "wood")
	box(-23, -6, 46, 3, "timber")
	for row: int in 8:
		box(-10 - row * 3, -height - 18 + row * 2, 21 + row * 6, 3, "blue_dark")
		box(-9 - row * 3, -height - 18 + row * 2, 19 + row * 6, 1, "purple")
	box(-7, -17, 14, 13, "wood")
	_window(-19, -29)
	_window(12, -29)
	for lantern: int in [-25, 23]:
		box(lantern, -26, 3, 12, "bark")
		box(lantern - 2, -17, 7, 7, "gold_dark")
		box(lantern, -16, 3, 4, "sun" if frame % 2 else "gold")
	if stage >= 2:
		box(-28, -2, 56, 4, "wood")
		box(-28, -2, 56, 1, "plank")
		box(18, -44, 2, 16, "bark")
		box(16, -40, 12, 9, "plank")
		box(18, -38, 5, 5, "gold_dark")
		box(19, -38, 3, 1, "cream")
		box(23, -37, 2, 3, "gold_dark")
	if stage == 3:
		box(-12, -height - 9, 23, 12, "wood")
		box(-10, -height - 8, 19, 10, "plank")
		box(-7, -height - 7, 5, 7, "sun")
		box(2, -height - 7, 5, 7, "sun")
		box(-14, -height - 12, 27, 3, "blue_dark")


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
