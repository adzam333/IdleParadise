class_name BuildingCatalog
extends RefCounted

const LINES: Dictionary = {
	"cottage":
	{
		"name": "Clover Cottage",
		"cost": 40,
		"seconds": 4,
		"income": 1,
		"ages": [0, 20, 70],
		"stages": ["Little shelter", "Cosy cottage", "Blooming home"],
		"requires": "",
		"hint": "A little home, a lovely beginning.",
	},
	"garden":
	{
		"name": "Petal Garden",
		"cost": 70,
		"seconds": 6,
		"income": 2,
		"ages": [0, 25, 80],
		"stages": ["Fresh seedlings", "Flower patch", "Wildflower haven"],
		"requires": "cottage",
		"hint": "Unlock: grow a cottage to stage 2.",
	},
	"bakery":
	{
		"name": "Honey Bakery",
		"cost": 180,
		"seconds": 8,
		"income": 4,
		"ages": [0, 30, 90],
		"stages": ["Bread stand", "Village bakery", "Honey patisserie"],
		"requires": "garden",
		"hint": "Unlock: grow a garden to stage 2.",
	},
}
const ORDER: Array[String] = ["cottage", "garden", "bakery"]
const PLOT_COUNT: int = 6
const MAX_LEVEL: int = 3
const MAX_COPIES: int = 2
