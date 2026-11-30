extends Node
## Single source of truth for the public name. Also set in project.godot and the Android export preset.

const GAME_NAME := "Imperios y Leyendas"
const GAME_VERSION := "0.1.0"
const PACKAGE_NAME := "dev.miltonbotx.imperiosyleyendas"

const COLS := 9
const ROWS := 9
const TILE_W := 160
const TILE_H := 80

const BASE_STORAGE := 40
const QOLLQA_STORAGE := 30
const BASE_POPULATION := 0

const START_RESOURCES := {"comida": 40, "piedra": 40, "lana": 16}
const RESOURCE_ORDER := ["comida", "piedra", "lana"]

## type -> rules. cost is for level 1; later levels scale with COST_SCALE.
const COST_SCALE := 1.75

const BUILDINGS := {
	"vivienda": {
		"produces": "",
		"population": 2,
		"storage": 0,
		"workers": 0,
		"period": 0.0,
		"yield": 0,
		"cost": {"comida": 12, "piedra": 16, "lana": 4},
	},
	"anden": {
		"produces": "comida",
		"population": 0,
		"storage": 0,
		"workers": 1,
		"period": 11.0,
		"yield": 5,
		"cost": {"comida": 6, "piedra": 10, "lana": 0},
	},
	"qollqa": {
		"produces": "",
		"population": 0,
		"storage": QOLLQA_STORAGE,
		"workers": 0,
		"period": 0.0,
		"yield": 0,
		"cost": {"comida": 8, "piedra": 18, "lana": 2},
	},
	"cantera": {
		"produces": "piedra",
		"population": 0,
		"storage": 0,
		"workers": 1,
		"period": 12.0,
		"yield": 5,
		"cost": {"comida": 10, "piedra": 8, "lana": 0},
	},
	"corral": {
		"produces": "lana",
		"population": 0,
		"storage": 0,
		"workers": 1,
		"period": 14.0,
		"yield": 4,
		"cost": {"comida": 14, "piedra": 12, "lana": 6},
	},
}

const BUILD_ORDER := ["vivienda", "anden", "qollqa", "cantera", "corral"]

const BLOCKED_CELLS := [
	Vector2i(0, 0), Vector2i(8, 0), Vector2i(0, 8), Vector2i(8, 8),
	Vector2i(1, 0), Vector2i(7, 0), Vector2i(0, 1), Vector2i(8, 1),
	Vector2i(0, 7), Vector2i(8, 7), Vector2i(2, 8), Vector2i(6, 8),
	Vector2i(4, 0), Vector2i(3, 8),
]

const START_CELL := Vector2i(4, 4)


func cost_for(type: String, to_level: int) -> Dictionary:
	var base: Dictionary = BUILDINGS[type]["cost"]
	var factor := pow(COST_SCALE, max(to_level - 1, 0))
	var out := {}
	for k in base:
		out[k] = int(ceili(float(base[k]) * factor))
	return out


func period_for(type: String, level: int) -> float:
	var base := float(BUILDINGS[type]["period"])
	if base <= 0.0:
		return 0.0
	return max(5.0, base - float(level - 1) * 2.0)


func yield_for(type: String, level: int) -> int:
	var base := int(BUILDINGS[type]["yield"])
	if base <= 0:
		return 0
	return base + (level - 1) * 3


func population_for(type: String, level: int) -> int:
	return int(BUILDINGS[type]["population"]) * level


func storage_for(type: String, level: int) -> int:
	return int(BUILDINGS[type]["storage"]) * level


func workers_for(type: String, _level: int) -> int:
	return int(BUILDINGS[type]["workers"])
