extends Node

signal state_changed

const SAVE_PATH := "user://save_v01.json"

var resources: Dictionary = {}
var buildings: Array = [] ## {type, cell: Vector2i, level, progress, ready}


func _ready() -> void:
	if not _load_from_disk():
		new_game()


func new_game() -> void:
	resources = GameConfig.START_RESOURCES.duplicate()
	buildings = [{
		"type": "vivienda",
		"cell": GameConfig.START_CELL,
		"level": 1,
		"progress": 0.0,
		"ready": 0,
	}]
	state_changed.emit()
	save()


func reset_game() -> void:
	new_game()


func storage_cap() -> int:
	var cap := GameConfig.BASE_STORAGE
	for b in buildings:
		cap += GameConfig.storage_for(b["type"], b["level"])
	return cap


func population_cap() -> int:
	var cap := GameConfig.BASE_POPULATION
	for b in buildings:
		cap += GameConfig.population_for(b["type"], b["level"])
	return cap


func workers_used() -> int:
	var n := 0
	for b in buildings:
		n += GameConfig.workers_for(b["type"], b["level"])
	return n


func workers_free() -> int:
	return population_cap() - workers_used()


func amount(res: String) -> int:
	return int(resources.get(res, 0))


func can_afford(cost: Dictionary) -> bool:
	for k in cost:
		if amount(k) < int(cost[k]):
			return false
	return true


func _pay(cost: Dictionary) -> void:
	for k in cost:
		resources[k] = amount(k) - int(cost[k])


func building_at(cell: Vector2i) -> Dictionary:
	for b in buildings:
		if b["cell"] == cell:
			return b
	return {}


func has_building(cell: Vector2i) -> bool:
	return not building_at(cell).is_empty()


func is_blocked(cell: Vector2i) -> bool:
	if cell.x < 0 or cell.y < 0 or cell.x >= GameConfig.COLS or cell.y >= GameConfig.ROWS:
		return true
	return cell in GameConfig.BLOCKED_CELLS


func can_place(type: String, cell: Vector2i) -> bool:
	if is_blocked(cell) or has_building(cell):
		return false
	if not can_afford(GameConfig.cost_for(type, 1)):
		return false
	var need := GameConfig.workers_for(type, 1)
	if need > workers_free():
		return false
	return true


func place(type: String, cell: Vector2i) -> bool:
	if not can_place(type, cell):
		return false
	_pay(GameConfig.cost_for(type, 1))
	buildings.append({
		"type": type,
		"cell": cell,
		"level": 1,
		"progress": 0.0,
		"ready": 0,
	})
	state_changed.emit()
	save()
	return true


func can_upgrade(cell: Vector2i) -> bool:
	var b := building_at(cell)
	if b.is_empty() or int(b["level"]) >= 3:
		return false
	var next_lv: int = int(b["level"]) + 1
	if not can_afford(GameConfig.cost_for(b["type"], next_lv)):
		return false
	var extra := GameConfig.workers_for(b["type"], next_lv) - GameConfig.workers_for(b["type"], b["level"])
	if extra > workers_free():
		return false
	return true


func upgrade(cell: Vector2i) -> bool:
	if not can_upgrade(cell):
		return false
	var b := building_at(cell)
	if b.is_empty():
		return false
	var next_lv: int = int(b["level"]) + 1
	_pay(GameConfig.cost_for(b["type"], next_lv))
	b["level"] = next_lv
	b["progress"] = 0.0
	state_changed.emit()
	save()
	return true


func collect(cell: Vector2i) -> int:
	var b := building_at(cell)
	if b.is_empty():
		return 0
	var typ: String = b["type"]
	var produces: String = GameConfig.BUILDINGS[typ]["produces"]
	if produces == "" or int(b["ready"]) <= 0:
		return 0
	var space: int = storage_cap() - amount(produces)
	if space <= 0:
		return 0
	var got: int = mini(int(b["ready"]), space)
	resources[produces] = amount(produces) + got
	b["ready"] = int(b["ready"]) - got
	state_changed.emit()
	save()
	return got


func tick_production(delta: float) -> void:
	var changed := false
	for b in buildings:
		var typ: String = b["type"]
		var produces: String = GameConfig.BUILDINGS[typ]["produces"]
		if produces == "":
			continue
		if int(b["ready"]) > 0:
			continue
		var period := GameConfig.period_for(typ, b["level"])
		b["progress"] = float(b["progress"]) + delta
		if float(b["progress"]) >= period:
			b["progress"] = 0.0
			b["ready"] = GameConfig.yield_for(typ, b["level"])
			changed = true
	if changed:
		state_changed.emit()
		save()


func save() -> void:
	var data := {
		"version": 1,
		"resources": resources,
		"buildings": [],
	}
	for b in buildings:
		data["buildings"].append({
			"type": b["type"],
			"x": int(b["cell"].x),
			"y": int(b["cell"].y),
			"level": int(b["level"]),
			"progress": float(b["progress"]),
			"ready": int(b["ready"]),
		})
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_warning("Could not save game")
		return
	f.store_string(JSON.stringify(data))


func _load_from_disk() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var data: Dictionary = parsed
	if int(data.get("version", 0)) != 1:
		return false
	resources = {"comida": 0, "piedra": 0, "lana": 0}
	var src: Dictionary = data.get("resources", {})
	for k in resources:
		resources[k] = int(src.get(k, 0))
	buildings = []
	for item in data.get("buildings", []):
		if typeof(item) != TYPE_DICTIONARY:
			continue
		buildings.append({
			"type": String(item.get("type", "vivienda")),
			"cell": Vector2i(int(item.get("x", 0)), int(item.get("y", 0))),
			"level": clampi(int(item.get("level", 1)), 1, 3),
			"progress": float(item.get("progress", 0.0)),
			"ready": int(item.get("ready", 0)),
		})
	if buildings.is_empty():
		return false
	state_changed.emit()
	return true


func load_demo_village() -> void:
	## Pretty layout used only for screenshots; not written until the player acts.
	resources = {"comida": 28, "piedra": 22, "lana": 11}
	buildings = [
		{"type": "vivienda", "cell": Vector2i(4, 4), "level": 2, "progress": 0.0, "ready": 0},
		{"type": "vivienda", "cell": Vector2i(5, 3), "level": 1, "progress": 0.0, "ready": 0},
		{"type": "anden", "cell": Vector2i(3, 4), "level": 2, "progress": 0.0, "ready": 8},
		{"type": "anden", "cell": Vector2i(3, 5), "level": 1, "progress": 4.0, "ready": 0},
		{"type": "qollqa", "cell": Vector2i(5, 4), "level": 1, "progress": 0.0, "ready": 0},
		{"type": "cantera", "cell": Vector2i(4, 5), "level": 1, "progress": 0.0, "ready": 5},
		{"type": "corral", "cell": Vector2i(6, 4), "level": 2, "progress": 2.0, "ready": 0},
	]
	state_changed.emit()
