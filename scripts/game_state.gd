extends Node

signal state_changed
signal hud_changed
signal quest_changed
signal toast_requested(text: String)
signal float_requested(cell: Vector2i, text: String, color: Color)
signal offline_report(report: Dictionary)
signal sfx_needed(kind: String)

const SAVE_PATH := "user://save.json"
const SAVE_PATH_LEGACY := "user://save_v01.json"
const SAVE_VERSION := 2

var resources: Dictionary = {}
var buildings: Array = []
var quests_done: Array = []
var collected_total: Dictionary = {"comida": 0, "piedra": 0, "lana": 0}
var last_save_unix: int = 0
var pending_offline: Dictionary = {}


func _is_shot_mode() -> bool:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			return true
	return false


func _ready() -> void:
	if not _load_from_disk():
		new_game()
	elif not _is_shot_mode():
		_apply_offline_if_needed()


func new_game() -> void:
	resources = GameConfig.START_RESOURCES.duplicate()
	collected_total = {"comida": 0, "piedra": 0, "lana": 0}
	quests_done = []
	pending_offline = {}
	buildings = [_make_building("centro", GameConfig.START_CELL, 1, false)]
	last_save_unix = int(Time.get_unix_time_from_system())
	_backfill_quests()
	state_changed.emit()
	hud_changed.emit()
	quest_changed.emit()
	save()


func reset_game() -> void:
	new_game()
	toast_requested.emit("Nuevo ayllu")


func _make_building(type: String, cell: Vector2i, level: int, constructing: bool) -> Dictionary:
	var t := GameConfig.build_time(type, level) if constructing else 0.0
	return {
		"type": type,
		"cell": cell,
		"level": 1 if constructing and level == 1 else level,
		"pending_level": level,
		"constructing": constructing,
		"construct_time": t,
		"construct_left": t,
		"progress": 0.0,
		"ready": 0,
	}


func _effective_level(b: Dictionary) -> int:
	if bool(b.get("constructing", false)) and int(b.get("pending_level", 1)) == 1 and int(b.get("level", 1)) == 1:
		return 0
	return int(b["level"])


func storage_cap() -> int:
	var cap := GameConfig.BASE_STORAGE
	for b in buildings:
		var lv := _effective_level(b)
		if lv <= 0:
			continue
		cap += GameConfig.storage_for(b["type"], lv)
	return cap


func population_cap() -> int:
	var cap := GameConfig.BASE_POPULATION
	for b in buildings:
		var lv := _effective_level(b)
		if lv <= 0:
			continue
		cap += GameConfig.population_for(b["type"], lv)
	return cap


func workers_used() -> int:
	var n := 0
	for b in buildings:
		var typ: String = b["type"]
		var need := GameConfig.workers_for(typ, 1)
		if need <= 0:
			continue
		if bool(b.get("constructing", false)) and int(b.get("pending_level", 1)) == 1 and int(b.get("level", 1)) == 1:
			n += need
		else:
			n += GameConfig.workers_for(typ, maxi(_effective_level(b), 1))
		if bool(b.get("constructing", false)) and int(b.get("pending_level", 1)) > int(b.get("level", 1)):
			var extra := GameConfig.workers_for(typ, int(b["pending_level"])) - GameConfig.workers_for(typ, int(b["level"]))
			n += maxi(extra, 0)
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
		var n := int(cost[k])
		if n <= 0:
			continue
		resources[k] = amount(k) - n


func _grant(reward: Dictionary, cell: Vector2i = GameConfig.START_CELL) -> void:
	for k in reward:
		var n := int(reward[k])
		if n <= 0:
			continue
		var space: int = storage_cap() - amount(k)
		var got: int = mini(n, maxi(space, 0))
		if space < 0:
			got = 0
		resources[k] = amount(k) + got
		if got > 0:
			float_requested.emit(cell, "+%d %s" % [got, GameConfig.display_name(k)], Color(0.7, 0.95, 0.55))


func building_at(cell: Vector2i) -> Dictionary:
	for b in buildings:
		if b["cell"] == cell:
			return b
	return {}


func has_building(cell: Vector2i) -> bool:
	return not building_at(cell).is_empty()


func centro_level() -> int:
	for b in buildings:
		if b["type"] == "centro":
			return maxi(_effective_level(b), 1)
	return 0


func count_type(type: String, min_level: int = 1, completed_only: bool = true) -> int:
	var n := 0
	for b in buildings:
		if b["type"] != type:
			continue
		if completed_only and bool(b.get("constructing", false)) and int(b.get("pending_level", 1)) == 1 and int(b.get("level", 1)) == 1:
			continue
		if _effective_level(b) >= min_level or (not completed_only and int(b.get("pending_level", 1)) >= min_level):
			n += 1
	return n


func is_blocked(cell: Vector2i) -> bool:
	if cell.x < 0 or cell.y < 0 or cell.x >= GameConfig.COLS or cell.y >= GameConfig.ROWS:
		return true
	return cell in GameConfig.BLOCKED_CELLS


func is_unlocked(type: String) -> bool:
	return centro_level() >= GameConfig.unlock_centro_level(type)


func unlock_hint(type: String) -> String:
	var need := GameConfig.unlock_centro_level(type)
	if centro_level() >= need:
		return ""
	return "Requiere Centro %d" % need


func _has_unique(type: String) -> bool:
	for b in buildings:
		if b["type"] == type:
			return true
	return false


func place_reason(type: String, cell: Vector2i) -> String:
	if is_blocked(cell) or has_building(cell):
		return "No se puede construir aquí"
	if GameConfig.is_unique(type) and _has_unique(type):
		return "Solo hay un %s" % GameConfig.display_name(type)
	if not is_unlocked(type):
		return unlock_hint(type)
	if not can_afford(GameConfig.cost_for(type, 1)):
		return "Faltan recursos"
	var need := GameConfig.workers_for(type, 1)
	if need > workers_free():
		return "Faltan trabajadores"
	return ""


func can_place(type: String, cell: Vector2i) -> bool:
	return place_reason(type, cell) == ""


func place(type: String, cell: Vector2i) -> bool:
	var reason := place_reason(type, cell)
	if reason != "":
		toast_requested.emit(reason)
		sfx_needed.emit("alert")
		return false
	_pay(GameConfig.cost_for(type, 1))
	buildings.append(_make_building(type, cell, 1, true))
	state_changed.emit()
	hud_changed.emit()
	save()
	toast_requested.emit("Construyendo %s" % GameConfig.display_name(type))
	sfx_needed.emit("build")
	return true


func upgrade_reason(cell: Vector2i) -> String:
	var b := building_at(cell)
	if b.is_empty():
		return "Nada que mejorar"
	if bool(b.get("constructing", false)):
		return "Aún se está construyendo"
	var typ: String = b["type"]
	var next_lv: int = int(b["level"]) + 1
	if next_lv > GameConfig.max_level(typ):
		return "Nivel máximo"
	if centro_level() < GameConfig.required_centro_for_level(typ, next_lv) and typ != "centro":
		return "Requiere Centro %d" % GameConfig.required_centro_for_level(typ, next_lv)
	if not can_afford(GameConfig.cost_for(typ, next_lv)):
		return "Faltan recursos"
	var extra := GameConfig.workers_for(typ, next_lv) - GameConfig.workers_for(typ, b["level"])
	if extra > workers_free():
		return "Faltan trabajadores"
	return ""


func can_upgrade(cell: Vector2i) -> bool:
	return upgrade_reason(cell) == ""


func upgrade(cell: Vector2i) -> bool:
	var reason := upgrade_reason(cell)
	if reason != "":
		toast_requested.emit(reason)
		sfx_needed.emit("alert")
		return false
	var b := building_at(cell)
	if b.is_empty():
		return false
	var next_lv: int = int(b["level"]) + 1
	_pay(GameConfig.cost_for(b["type"], next_lv))
	b["pending_level"] = next_lv
	b["constructing"] = true
	b["construct_time"] = GameConfig.build_time(b["type"], next_lv)
	b["construct_left"] = b["construct_time"]
	b["progress"] = 0.0
	state_changed.emit()
	hud_changed.emit()
	save()
	toast_requested.emit("Mejorando a nivel %d" % next_lv)
	sfx_needed.emit("upgrade")
	return true


func collect(cell: Vector2i) -> int:
	var b := building_at(cell)
	if b.is_empty():
		return 0
	if bool(b.get("constructing", false)):
		return 0
	var typ: String = b["type"]
	var produces: String = GameConfig.BUILDINGS[typ]["produces"]
	if produces == "" or int(b["ready"]) <= 0:
		return 0
	var space: int = storage_cap() - amount(produces)
	if space <= 0:
		toast_requested.emit("Qollqas llenas")
		sfx_needed.emit("alert")
		return 0
	var got: int = mini(int(b["ready"]), space)
	resources[produces] = amount(produces) + got
	collected_total[produces] = int(collected_total.get(produces, 0)) + got
	b["ready"] = int(b["ready"]) - got
	float_requested.emit(cell, "+%d" % got, Color(0.85, 0.95, 0.6))
	sfx_needed.emit("collect")
	hud_changed.emit()
	_check_quests()
	save()
	return got


func tick(delta: float) -> void:
	var structure := false
	var hud := false
	for b in buildings:
		if bool(b.get("constructing", false)):
			b["construct_left"] = maxf(float(b["construct_left"]) - delta, 0.0)
			if float(b["construct_left"]) <= 0.0:
				b["constructing"] = false
				b["level"] = int(b["pending_level"])
				b["construct_left"] = 0.0
				b["progress"] = 0.0
				structure = true
				hud = true
				float_requested.emit(b["cell"], "Listo", Color(0.95, 0.85, 0.45))
				toast_requested.emit("%s nivel %d" % [GameConfig.display_name(b["type"]), int(b["level"])])
				sfx_needed.emit("ready")
		var typ: String = b["type"]
		var produces: String = String(GameConfig.BUILDINGS[typ]["produces"])
		if produces == "" or bool(b.get("constructing", false)):
			continue
		if int(b["ready"]) > 0:
			continue
		if _effective_level(b) <= 0:
			continue
		var period := GameConfig.period_for(typ, b["level"])
		b["progress"] = float(b["progress"]) + delta
		if float(b["progress"]) >= period:
			b["progress"] = 0.0
			b["ready"] = GameConfig.yield_for(typ, b["level"])
			hud = true
	if structure:
		_check_quests()
		state_changed.emit()
		save()
	if hud:
		hud_changed.emit()
		if not structure:
			save()


func current_quest() -> Dictionary:
	for q in GameConfig.QUESTS:
		if not (q["id"] in quests_done):
			return q
	return {}


func _quest_satisfied(id: String) -> bool:
	match id:
		"anden1":
			return count_type("anden") >= 1
		"collect_comida":
			return int(collected_total.get("comida", 0)) >= 1
		"vivienda1":
			return count_type("vivienda") >= 1
		"centro2":
			return centro_level() >= 2
		"qollqa1":
			return count_type("qollqa") >= 1
		"cantera_gate":
			return centro_level() >= 3
		"cantera1":
			return count_type("cantera") >= 1
		"corral_gate":
			return centro_level() >= 4
		"corral1":
			return count_type("corral") >= 1
		"upgrade_anden":
			return count_type("anden", 2) >= 1
		_:
			return false


func _check_quests() -> void:
	var changed := false
	for q in GameConfig.QUESTS:
		var id: String = q["id"]
		if id in quests_done:
			continue
		# only complete the current (sequential)
		if not _quest_satisfied(id):
			break
		quests_done.append(id)
		_grant(q.get("reward", {}), GameConfig.START_CELL)
		toast_requested.emit("Objetivo: %s" % q["title"])
		sfx_needed.emit("quest")
		changed = true
		break
	if changed:
		quest_changed.emit()
		hud_changed.emit()


func all_quests_done() -> bool:
	return quests_done.size() >= GameConfig.QUESTS.size()


func _apply_offline_if_needed() -> void:
	if last_save_unix <= 0:
		return
	var now := int(Time.get_unix_time_from_system())
	var elapsed: int = now - last_save_unix
	if elapsed < 8:
		return
	var used: int = mini(elapsed, GameConfig.OFFLINE_CAP_SEC)
	var report := {"seconds": used, "capped": elapsed > GameConfig.OFFLINE_CAP_SEC, "gains": {"comida": 0, "piedra": 0, "lana": 0}}
	_simulate(float(used), report)
	last_save_unix = now
	pending_offline = report
	var total := 0
	for k in report["gains"]:
		total += int(report["gains"][k])
	if total > 0 or int(report["seconds"]) >= 600:
		offline_report.emit(report)
	save()
	hud_changed.emit()
	state_changed.emit()


func _simulate(seconds: float, report: Dictionary) -> void:
	# Each building gets the full offline window. Construction consumes part of it first.
	for b in buildings:
		var remain := seconds
		if bool(b.get("constructing", false)):
			if remain >= float(b["construct_left"]):
				remain -= float(b["construct_left"])
				b["constructing"] = false
				b["level"] = int(b["pending_level"])
				b["construct_left"] = 0.0
			else:
				b["construct_left"] = float(b["construct_left"]) - remain
				remain = 0.0
		if remain <= 0.0:
			continue
		var typ: String = b["type"]
		var produces: String = String(GameConfig.BUILDINGS[typ]["produces"])
		if produces == "" or _effective_level(b) <= 0:
			continue
		var period := GameConfig.period_for(typ, b["level"])
		var yld := GameConfig.yield_for(typ, b["level"])
		var avail: float = float(b["progress"]) + remain
		var cycles := int(avail / period)
		b["progress"] = avail - float(cycles) * period
		var add := cycles * yld
		if int(b["ready"]) <= 0 and add > 0:
			# one yield waits on the building, the rest goes to storage
			b["ready"] = yld
			add -= yld
		var space: int = storage_cap() - amount(produces)
		var got: int = mini(add, maxi(space, 0))
		resources[produces] = amount(produces) + got
		report["gains"][produces] = int(report["gains"][produces]) + got


func consume_offline_report() -> Dictionary:
	var r: Dictionary = pending_offline.duplicate(true)
	pending_offline = {}
	return r


func save() -> void:
	last_save_unix = int(Time.get_unix_time_from_system())
	var data := {
		"version": SAVE_VERSION,
		"resources": resources,
		"collected_total": collected_total,
		"quests_done": quests_done,
		"last_save_unix": last_save_unix,
		"buildings": [],
	}
	for b in buildings:
		data["buildings"].append({
			"type": b["type"],
			"x": int(b["cell"].x),
			"y": int(b["cell"].y),
			"level": int(b["level"]),
			"pending_level": int(b.get("pending_level", b["level"])),
			"constructing": bool(b.get("constructing", false)),
			"construct_time": float(b.get("construct_time", 0.0)),
			"construct_left": float(b.get("construct_left", 0.0)),
			"progress": float(b["progress"]),
			"ready": int(b["ready"]),
		})
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_warning("Could not save game")
		return
	f.store_string(JSON.stringify(data))


func _load_from_disk() -> bool:
	var path := SAVE_PATH
	if not FileAccess.file_exists(path) and FileAccess.file_exists(SAVE_PATH_LEGACY):
		path = SAVE_PATH_LEGACY
	if not FileAccess.file_exists(path):
		return false
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var data: Dictionary = parsed
	var ver := int(data.get("version", 0))
	if ver < 1 or ver > SAVE_VERSION:
		return false
	resources = {"comida": 0, "piedra": 0, "lana": 0}
	var src: Dictionary = data.get("resources", {})
	for k in resources:
		resources[k] = int(src.get(k, 0))
	collected_total = {"comida": 0, "piedra": 0, "lana": 0}
	var col: Dictionary = data.get("collected_total", {})
	for k in collected_total:
		collected_total[k] = int(col.get(k, 0))
	quests_done = []
	for id in data.get("quests_done", []):
		quests_done.append(String(id))
	last_save_unix = int(data.get("last_save_unix", 0))
	buildings = []
	for item in data.get("buildings", []):
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var typ := String(item.get("type", "vivienda"))
		if typ == "anden":
			typ = "anden"
		buildings.append({
			"type": typ,
			"cell": Vector2i(int(item.get("x", 0)), int(item.get("y", 0))),
			"level": clampi(int(item.get("level", 1)), 1, GameConfig.max_level(typ) if GameConfig.BUILDINGS.has(typ) else 3),
			"pending_level": int(item.get("pending_level", item.get("level", 1))),
			"constructing": bool(item.get("constructing", false)),
			"construct_time": float(item.get("construct_time", 0.0)),
			"construct_left": float(item.get("construct_left", 0.0)),
			"progress": float(item.get("progress", 0.0)),
			"ready": int(item.get("ready", 0)),
		})
	if buildings.is_empty():
		return false
	_migrate_from_v1(ver)
	_backfill_quests()
	state_changed.emit()
	hud_changed.emit()
	quest_changed.emit()
	return true


func _migrate_from_v1(ver: int) -> void:
	if ver >= SAVE_VERSION:
		return
	var has_centro := false
	for b in buildings:
		if b["type"] == "centro":
			has_centro = true
			break
	if not has_centro:
		var start := building_at(GameConfig.START_CELL)
		if not start.is_empty() and start["type"] == "vivienda":
			start["type"] = "centro"
			start["pending_level"] = start["level"]
		else:
			# find a free cell near the start
			var placed := false
			for y in range(3, 6):
				for x in range(3, 6):
					var c := Vector2i(x, y)
					if not has_building(c) and not is_blocked(c):
						buildings.append(_make_building("centro", c, 1, false))
						placed = true
						break
				if placed:
					break
	# If the player already has advanced buildings, auto-complete earlier quests
	_backfill_quests()


func _backfill_quests() -> void:
	for q in GameConfig.QUESTS:
		var id: String = q["id"]
		if id in quests_done:
			continue
		if _quest_satisfied(id):
			quests_done.append(id)
		else:
			break


func load_demo_village() -> void:
	resources = {"comida": 34, "piedra": 26, "lana": 14}
	collected_total = {"comida": 12, "piedra": 5, "lana": 0}
	quests_done = ["anden1", "collect_comida", "vivienda1"]
	pending_offline = {}
	buildings = [
		_make_building("centro", Vector2i(4, 4), 2, false),
		_make_building("vivienda", Vector2i(5, 3), 1, false),
		_make_building("anden", Vector2i(3, 4), 2, false),
		_make_building("anden", Vector2i(3, 5), 1, true),
		_make_building("qollqa", Vector2i(5, 4), 1, false),
	]
	var a := building_at(Vector2i(3, 4))
	if not a.is_empty():
		a["ready"] = 8
	var building := building_at(Vector2i(3, 5))
	if not building.is_empty():
		building["construct_left"] = 3.0
		building["construct_time"] = 8.0
	_backfill_quests()
	state_changed.emit()
	hud_changed.emit()
	quest_changed.emit()
