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
	"woodcutter":
	{
		"name": "Woodcutter Hut",
		"cost": 120,
		"seconds": 8,
		"income": 3,
		"ages": [0, 90, 360],
		"stages": ["Log shelter", "Timber workshop", "Woodland lodge"],
		"requires": "cottage",
		"hint": "Unlock: grow a cottage to stage 2.",
	},
	"forager":
	{
		"name": "Forager Hut",
		"cost": 320,
		"seconds": 10,
		"income": 5,
		"ages": [0, 180, 720],
		"stages": ["Berry camp", "Forager hut", "Wild pantry"],
		"requires": "woodcutter",
		"hint": "Unlock: grow a woodcutter to stage 2.",
	},
	"windmill":
	{
		"name": "Clover Windmill",
		"cost": 900,
		"seconds": 12,
		"income": 9,
		"ages": [0, 300, 1050],
		"stages": ["Little mill", "Village windmill", "Golden mill"],
		"requires": "forager",
		"hint": "Unlock: grow a forager to stage 2.",
	},
	"tavern":
	{
		"name": "Firefly Tavern",
		"cost": 3800,
		"seconds": 15,
		"income": 18,
		"ages": [0, 480, 1800],
		"stages": ["Tea shelter", "Village tavern", "Firefly inn"],
		"requires": "windmill",
		"hint": "Unlock: grow a windmill to stage 2.",
	},
}
const ORDER: Array[String] = [
	"cottage", "garden", "bakery", "woodcutter", "forager", "windmill", "tavern"
]
const PLOT_COUNT: int = 6
const MAX_PLOTS: int = 15
const LAND_COSTS: Array[int] = [400, 2200, 9000]
const MAX_LEVEL: int = 3
const MAX_COPIES: int = 2
const SHARED_SCENES: Array[Dictionary] = [
	{"id": "gardening", "a": "cottage", "b": "garden", "coins": 3, "name": "Garden visit"},
	{"id": "firewood", "a": "woodcutter", "b": "cottage", "coins": 5, "name": "Firewood delivery"},
	{"id": "flour", "a": "windmill", "b": "bakery", "coins": 9, "name": "Flour delivery"},
	{"id": "gathering", "a": "tavern", "b": "cottage", "coins": 12, "name": "Evening gathering"},
]
