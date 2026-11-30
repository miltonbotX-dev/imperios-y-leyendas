extends Node
## Single source of truth for the public name. Also set in project.godot and the Android export preset.

const GAME_NAME := "Imperios y Leyendas"
const GAME_VERSION := "0.4.0"
const PACKAGE_NAME := "dev.miltonbotx.imperiosyleyendas"

const COLS := 9
const ROWS := 9
const TILE_W := 160
const TILE_H := 80

const BASE_STORAGE := 40
const QOLLQA_STORAGE := 30
const BASE_POPULATION := 0
const OFFLINE_CAP_SEC := 4 * 3600

const START_RESOURCES := {"comida": 52, "piedra": 52, "lana": 18}
const RESOURCE_ORDER := ["comida", "piedra", "lana"]

const COST_SCALE := 1.75

const DISPLAY_NAME := {
	"centro": "Centro",
	"vivienda": "Vivienda",
	"anden": "Andén",
	"qollqa": "Qollqa",
	"cantera": "Cantera",
	"corral": "Corral",
	"comida": "Comida",
	"piedra": "Piedra",
	"lana": "Lana",
}

## Minimum centro level required to place each building.
const UNLOCK_AT := {
	"centro": 1,
	"vivienda": 1,
	"anden": 1,
	"qollqa": 2,
	"cantera": 3,
	"corral": 4,
}

const BUILDINGS := {
	"centro": {
		"produces": "",
		"population": 2,
		"storage": 0,
		"workers": 0,
		"period": 0.0,
		"yield": 0,
		"unique": true,
		"max_level": 5,
		"cost": {"comida": 20, "piedra": 28, "lana": 8},
	},
	"vivienda": {
		"produces": "",
		"population": 2,
		"storage": 0,
		"workers": 0,
		"period": 0.0,
		"yield": 0,
		"unique": false,
		"max_level": 3,
		"cost": {"comida": 12, "piedra": 16, "lana": 4},
	},
	"anden": {
		"produces": "comida",
		"population": 0,
		"storage": 0,
		"workers": 1,
		"period": 11.0,
		"yield": 5,
		"unique": false,
		"max_level": 3,
		"cost": {"comida": 6, "piedra": 10, "lana": 0},
	},
	"qollqa": {
		"produces": "",
		"population": 0,
		"storage": QOLLQA_STORAGE,
		"workers": 0,
		"period": 0.0,
		"yield": 0,
		"unique": false,
		"max_level": 3,
		"cost": {"comida": 8, "piedra": 18, "lana": 2},
	},
	"cantera": {
		"produces": "piedra",
		"population": 0,
		"storage": 0,
		"workers": 1,
		"period": 12.0,
		"yield": 5,
		"unique": false,
		"max_level": 3,
		"cost": {"comida": 10, "piedra": 8, "lana": 0},
	},
	"corral": {
		"produces": "lana",
		"population": 0,
		"storage": 0,
		"workers": 1,
		"period": 14.0,
		"yield": 4,
		"unique": false,
		"max_level": 3,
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

## First-run guided objectives. Checked in order.
const QUESTS := [
	{
		"id": "anden1",
		"title": "Siembra la ladera",
		"desc": "Construye un andén.",
		"reward": {"comida": 8},
	},
	{
		"id": "collect_comida",
		"title": "Primera cosecha",
		"desc": "Recoge la comida del andén.",
		"reward": {"comida": 5},
	},
	{
		"id": "vivienda1",
		"title": "Más manos",
		"desc": "Construye una vivienda.",
		"reward": {"lana": 4},
	},
	{
		"id": "centro2",
		"title": "El corazón del ayllu",
		"desc": "Mejora el centro del ayllu a nivel 2.",
		"reward": {"piedra": 12, "comida": 8},
	},
	{
		"id": "qollqa1",
		"title": "Guardar la cosecha",
		"desc": "Construye una qollqa.",
		"reward": {"comida": 10},
	},
	{
		"id": "cantera_gate",
		"title": "Abrir la cantera",
		"desc": "Mejora el centro a nivel 3.",
		"reward": {"piedra": 10},
	},
	{
		"id": "cantera1",
		"title": "Piedra de la montaña",
		"desc": "Construye una cantera.",
		"reward": {"piedra": 8},
	},
	{
		"id": "corral_gate",
		"title": "Preparar el rebaño",
		"desc": "Mejora el centro a nivel 4.",
		"reward": {"lana": 6},
	},
	{
		"id": "corral1",
		"title": "El rebaño",
		"desc": "Construye un corral de llamas.",
		"reward": {"lana": 8},
	},
	{
		"id": "upgrade_anden",
		"title": "Mejores terrazas",
		"desc": "Mejora un andén al nivel 2.",
		"reward": {"comida": 12},
	},
]


func display_name(key: String) -> String:
	return String(DISPLAY_NAME.get(key, key))


func max_level(type: String) -> int:
	return int(BUILDINGS[type]["max_level"])


func is_unique(type: String) -> bool:
	return bool(BUILDINGS[type]["unique"])


func cost_for(type: String, to_level: int) -> Dictionary:
	var base: Dictionary = BUILDINGS[type]["cost"]
	var factor := pow(COST_SCALE, max(to_level - 1, 0))
	if type == "centro":
		factor = pow(1.6, max(to_level - 1, 0))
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


func build_time(type: String, to_level: int) -> float:
	var t := 6.0 if to_level == 1 else 8.0 + float(to_level) * 3.0
	if type == "centro":
		t *= 1.35
	if type == "anden" and to_level == 1:
		t = 5.5
	return t


func unlock_centro_level(type: String) -> int:
	return int(UNLOCK_AT.get(type, 1))


func required_centro_for_level(_type: String, to_level: int) -> int:
	if to_level <= 1:
		return 1
	if to_level == 2:
		return 2
	return 3
