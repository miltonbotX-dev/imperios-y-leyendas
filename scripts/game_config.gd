extends Node
## Single source of truth for the public name. Also set in project.godot and the Android export preset.

const GAME_NAME := "Imperios y Leyendas"
const GAME_VERSION := "0.11.0"
const PACKAGE_NAME := "dev.miltonbotx.imperiosyleyendas"

const COLS := 9
const ROWS := 9
const TILE_W := 160
const TILE_H := 80

const BASE_STORAGE := 80
const QOLLQA_STORAGE := 40
const BASE_POPULATION := 0
const OFFLINE_CAP_SEC := 4 * 3600

const START_RESOURCES := {"comida": 56, "piedra": 80, "lana": 24, "madera": 8}
const RESOURCE_ORDER := ["comida", "piedra", "lana", "madera"]

const COST_SCALE := 1.75

const DISPLAY_NAME := {
	"centro": "Centro",
	"vivienda": "Vivienda",
	"anden": "Andén",
	"qollqa": "Qollqa",
	"cantera": "Cantera",
	"corral": "Corral",
	"kallanka": "Kallanka",
	"templo": "Templo",
	"comida": "Comida",
	"piedra": "Piedra",
	"lana": "Lana",
	"guerrero": "Guerrero",
	"hondero": "Hondero",
	"ukuku": "Ukuku",
	"muqui": "Muqui",
	"amaru": "Amaru",
	"chullachaqui": "Chullachaqui",
	"tambo": "Tambo",
	"camino": "Camino",
	"chaski": "Chaski",
	"madera": "Madera",
	"chacra": "Chacra",
	"orilla": "Orilla",
	"claro": "Claro",
	"selva": "Ceja de selva",
	"sierra": "Sierra",
	"yacumama": "Yacumama",
	"supay": "Supay",
}

## Minimum centro level required to place each building.
const UNLOCK_AT := {
	"centro": 1,
	"vivienda": 1,
	"anden": 1,
	"qollqa": 2,
	"cantera": 3,
	"corral": 3,
	"templo": 3,
	"kallanka": 4,
	"camino": 3,
	"tambo": 5,
	"claro": 5,
	"chacra": 5,
	"orilla": 5,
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
		"cost": {"comida": 14, "piedra": 18, "lana": 5},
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
		"cost": {"comida": 8, "piedra": 12, "lana": 2},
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
	"kallanka": {
		"produces": "",
		"population": 0,
		"storage": 0,
		"workers": 1,
		"period": 0.0,
		"yield": 0,
		"unique": true,
		"max_level": 3,
		"cost": {"comida": 16, "piedra": 22, "lana": 6},
	},
	"templo": {
		"produces": "",
		"population": 0,
		"storage": 0,
		"workers": 1,
		"period": 0.0,
		"yield": 0,
		"unique": true,
		"max_level": 3,
		"cost": {"comida": 14, "piedra": 22, "lana": 6},
	},
	"tambo": {
		"produces": "",
		"population": 0,
		"storage": 0,
		"workers": 1,
		"period": 0.0,
		"yield": 0,
		"unique": true,
		"max_level": 3,
		"cost": {"comida": 14, "piedra": 20, "lana": 6},
	},
	"camino": {
		"produces": "",
		"population": 0,
		"storage": 0,
		"workers": 0,
		"period": 0.0,
		"yield": 0,
		"unique": false,
		"max_level": 1,
		"cost": {"comida": 0, "piedra": 3, "lana": 0},
	},
	"claro": {
		"produces": "",
		"population": 2,
		"storage": 10,
		"workers": 0,
		"period": 0.0,
		"yield": 0,
		"unique": true,
		"max_level": 1,
		"cost": {"comida": 0, "piedra": 0, "lana": 0, "madera": 0},
	},
	"chacra": {
		"produces": "madera",
		"population": 0,
		"storage": 0,
		"workers": 1,
		"period": 13.0,
		"yield": 4,
		"unique": false,
		"max_level": 3,
		"cost": {"comida": 8, "piedra": 4, "lana": 0, "madera": 6},
	},
	"orilla": {
		"produces": "comida",
		"population": 0,
		"storage": 0,
		"workers": 1,
		"period": 13.0,
		"yield": 5,
		"unique": false,
		"max_level": 3,
		"cost": {"comida": 6, "piedra": 8, "lana": 0, "madera": 8},
	},
}

const BUILD_ORDER := ["vivienda", "anden", "qollqa", "cantera", "corral", "templo", "kallanka", "tambo", "camino"]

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
		"reward": {"comida": 8, "piedra": 6},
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
		"reward": {"lana": 4, "piedra": 6},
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
		"reward": {"comida": 10, "piedra": 6},
	},
	{
		"id": "cantera_gate",
		"title": "Abrir la cantera",
		"desc": "Mejora el centro a nivel 3.",
		"reward": {"piedra": 10, "lana": 6},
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
		"reward": {"lana": 8, "piedra": 8},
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
	{
		"id": "templo1",
		"title": "La mesa de los Apus",
		"desc": "Construye el templo de ofrendas.",
		"reward": {"comida": 8, "lana": 4},
	},
	{
		"id": "ofrenda1",
		"title": "Honrar la ladera",
		"desc": "Haz una ofrenda en el templo.",
		"reward": {"piedra": 8},
	},
	{
		"id": "kallanka1",
		"title": "Casa de los defensores",
		"desc": "Construye una kallanka.",
		"reward": {"comida": 10, "lana": 6},
	},
	{
		"id": "train1",
		"title": "Primera guardia",
		"desc": "Entrena un guerrero o un hondero.",
		"reward": {"comida": 8},
	},
	{
		"id": "raid1",
		"title": "Proteger el ayllu",
		"desc": "Rechaza una incursión.",
		"reward": {"piedra": 12, "lana": 6},
	},
	{
		"id": "centro5",
		"title": "Abrir el camino",
		"desc": "Mejora el centro a nivel 5.",
		"reward": {"piedra": 14, "comida": 8},
	},
	{
		"id": "camino3",
		"title": "El Qhapaq Ñan",
		"desc": "Coloca tres tramos de camino.",
		"reward": {"piedra": 6},
	},
	{
		"id": "tambo1",
		"title": "La posada",
		"desc": "Construye un tambo.",
		"reward": {"comida": 8, "lana": 4},
	},
	{
		"id": "chaski1",
		"title": "El chaski parte",
		"desc": "Envía un chaski y espera su regreso.",
		"reward": {"comida": 8, "piedra": 8},
	},
	{
		"id": "selva1",
		"title": "La ceja de selva",
		"desc": "Viaja a la ceja de selva.",
		"reward": {"madera": 12, "comida": 8},
	},
	{
		"id": "chacra1",
		"title": "Abrir la chacra",
		"desc": "Construye una chacra en la selva.",
		"reward": {"madera": 8},
	},
	{
		"id": "orilla1",
		"title": "La orilla del río",
		"desc": "Construye una orilla.",
		"reward": {"comida": 10},
	},
	{
		"id": "yacumama1",
		"title": "La madre del agua",
		"desc": "Encuentra a la Yacumama.",
		"reward": {"comida": 12},
	},
	{
		"id": "chulla1",
		"title": "Pies desiguales",
		"desc": "Encuentra al Chullachaqui.",
		"reward": {"madera": 10},
	},
	{
		"id": "supay1",
		"title": "El mundo de adentro",
		"desc": "Enfrenta o pacta con el Supay.",
		"reward": {"piedra": 16, "madera": 8},
	},
]

const UNITS := {
	"guerrero": {"cost": {"comida": 10, "lana": 4, "piedra": 0}, "time": 8.0, "power": 4},
	"hondero": {"cost": {"comida": 8, "lana": 6, "piedra": 0}, "time": 9.0, "power": 3},
}

const UNIT_ORDER := ["guerrero", "hondero"]

const OFRENDA_COST := {"comida": 10, "lana": 4, "piedra": 0}
const OFRENDA_CALM := 80.0
const RAID_FIRST := 70.0
const RAID_PERIOD := 140.0
const RAID_WARN := 18.0
const RAID_BATTLE := 8.5
const RAID_TAP_MAX := 10

const LEGENDS := {
	"ukuku": {
		"title": "Ukuku",
		"lore": "El ukuku es un ser de las laderas nevadas, a la vez oso y gente. En las fiestas andinas se le recuerda con respeto. Aquí baja a probar la fuerza del ayllu, como un desafío de la montaña, no como un monstruo de cuento.",
	},
	"muqui": {
		"title": "Muqui",
		"lore": "El muqui habita los socavones. Los mineros de la sierra cuentan que pide respeto y ofrenda a cambio del mineral. Si se rompe el pacto, la piedra se niega o el cerro se queja.",
	},
	"amaru": {
		"title": "Amaru",
		"lore": "El amaru es una serpiente sagrada de lagunas y valles. Su paso puede ser tormenta o fertilidad. En este imperio de ficción aparece para recordar que el agua y la tierra no se toman a la ligera.",
	},
	"chullachaqui": {
		"title": "Chullachaqui",
		"lore": "Guardián de la selva, de pies desiguales, que puede tomar la forma de un conocido y extraviar a quien no respeta el monte. En la ceja de selva aparece como una prueba: hay que reconocer el camino y no seguir la voz que imita a un pariente.",
	},
	"yacumama": {
		"title": "Yacumama",
		"lore": "La Yacumama, madre del agua, habita ríos y quebradas. Si se la respeta, el río da pesca; si se la ofende, el agua crece y barre la orilla. En este imperio de ficción es una presencia a honrar, no un monstruo de película.",
	},
	"supay": {
		"title": "Supay",
		"lore": "El Supay no es el diablo de la traducción colonial. Es un señor del Ukhu Pacha, el mundo de adentro: ambiguo, poderoso, ligado a minas y profundidades. Aquí se le trata con respeto, como un pacto o una prueba, nunca como caricatura.",
	},
}

const LEGEND_ORDER := ["ukuku", "muqui", "amaru", "chullachaqui", "yacumama", "supay"]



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
		factor = pow(1.5, max(to_level - 1, 0))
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
	if type == "camino":
		t = 0.8
	return t


func unlock_centro_level(type: String) -> int:
	return int(UNLOCK_AT.get(type, 1))


func required_centro_for_level(_type: String, to_level: int) -> int:
	if to_level <= 1:
		return 1
	if to_level == 2:
		return 2
	return 3


func unit_cost(kind: String) -> Dictionary:
	return UNITS[kind]["cost"]


func unit_time(kind: String) -> float:
	return float(UNITS[kind]["time"])


func unit_power(kind: String) -> int:
	return int(UNITS[kind]["power"])


func unit_cap_for(kallanka_level: int) -> int:
	if kallanka_level <= 0:
		return 0
	return 2 + kallanka_level * 2


func raid_power_for(kind: String, wave: int) -> int:
	if kind == "supay":
		return 18 + wave
	if kind == "yacumama":
		return 15 + wave
	if kind == "amaru":
		return 14 + wave * 2
	return 5 + wave * 3


func raid_reward_for(kind: String) -> Dictionary:
	if kind == "supay":
		return {"piedra": 20, "madera": 10, "comida": 10}
	if kind == "yacumama":
		return {"comida": 20, "madera": 6}
	if kind == "amaru":
		return {"comida": 18, "piedra": 16, "lana": 8}
	return {"comida": 8, "piedra": 8, "lana": 4}


const MISSIONS := {
	"trueque_piedra": {
		"title": "Trueque de piedra",
		"desc": "El chaski lleva comida y vuelve con piedra.",
		"cost": {"comida": 12, "piedra": 0, "lana": 0},
		"reward": {"piedra": 16},
		"time": 22.0,
	},
	"trueque_lana": {
		"title": "Trueque de lana",
		"desc": "Lleva lana y vuelve con comida.",
		"cost": {"comida": 0, "piedra": 0, "lana": 8},
		"reward": {"comida": 14},
		"time": 24.0,
	},
	"mensaje": {
		"title": "Mensaje a la ladera",
		"desc": "Un recado corto por el camino.",
		"cost": {"comida": 4, "piedra": 0, "lana": 2},
		"reward": {"comida": 6, "piedra": 6},
		"time": 16.0,
	},
}

const MISSION_ORDER := ["trueque_piedra", "trueque_lana", "mensaje"]


func mission_time(id: String, tambo_level: int, roads: int) -> float:
	var base := float(MISSIONS[id]["time"])
	var factor := 1.0 - float(clampi(tambo_level - 1, 0, 2)) * 0.1
	factor -= float(mini(roads, 10)) * 0.03
	return maxf(8.0, base * factor)


const SELVA_BUILD_ORDER := ["chacra", "orilla", "camino"]

const SELVA_RIVER := [
	Vector2i(0, 3), Vector2i(0, 4), Vector2i(0, 5),
	Vector2i(1, 4), Vector2i(1, 5), Vector2i(2, 5),
	Vector2i(2, 6), Vector2i(3, 6), Vector2i(3, 7),
	Vector2i(4, 7), Vector2i(5, 7),
]

const SELVA_START := Vector2i(4, 4)


func is_selva_type(typ: String) -> bool:
	return typ in ["claro", "chacra", "orilla"]


func is_river_cell(cell: Vector2i) -> bool:
	return cell in SELVA_RIVER


func build_order_for(region: String) -> Array:
	if region == "selva":
		return SELVA_BUILD_ORDER
	return BUILD_ORDER
