extends Node

signal state_changed
signal hud_changed
signal quest_changed
signal toast_requested(text: String)
signal float_requested(cell: Vector2i, text: String, color: Color)
signal offline_report(report: Dictionary)
signal sfx_needed(kind: String)
signal raid_updated
signal muqui_event
signal bestiary_changed
signal mission_changed
signal region_changed
signal world_event(kind: String)

const SAVE_PATH := "user://save.json"
const SAVE_PATH_LEGACY := "user://save_v01.json"
const SAVE_VERSION := 5

var resources: Dictionary = {}
var buildings: Array = []
var quests_done: Array = []
var collected_total: Dictionary = {"comida": 0, "piedra": 0, "lana": 0, "madera": 0}
var last_save_unix: int = 0
var pending_offline: Dictionary = {}

var units: Dictionary = {"guerrero": 0, "hondero": 0}
var training_type: String = ""
var train_left: float = 0.0
var train_time: float = 0.0
var raid_wave: int = 0
var raid_wins: int = 0
var raid_timer: float = 0.0
var raid_phase: String = "idle"
var raid_kind: String = ""
var raid_power: int = 0
var raid_taps: int = 0
var raid_elapsed: float = 0.0
var ofrenda_calm: float = 0.0
var ofrendas_done: int = 0
var muqui_cd: float = 0.0
var muqui_pending: bool = false
var bestiary: Array = []
var play_time: float = 0.0
var raids_ready := false
var missions: Array = []
var missions_done: int = 0
var _connected: Dictionary = {}
var _connected_selva: Dictionary = {}
var current_region := "sierra"
var selva_unlocked := false
var sim_mode := false
var selva_visited := false
var selva_time := 0.0
var yacumama_seen := false
var chulla_seen := false
var supay_done := false
var yacumama_pending := false
var chulla_pending := false
var yacumama_cd := 0.0
var chulla_cd := 0.0


func _is_sim_mode() -> bool:
	for a in OS.get_cmdline_user_args():
		if a == "--sim" or a.begins_with("--sim="):
			return true
	return false


func _is_shot_mode() -> bool:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			return true
	return false


func _ready() -> void:
	sim_mode = _is_sim_mode()
	if sim_mode:
		new_game()
		return
	if not _load_from_disk():
		new_game()
	elif not _is_shot_mode():
		_apply_offline_if_needed()


func new_game() -> void:
	_reset_legends()
	current_region = "sierra"
	resources = GameConfig.START_RESOURCES.duplicate()
	collected_total = {"comida": 0, "piedra": 0, "lana": 0, "madera": 0}
	quests_done = []
	pending_offline = {}
	buildings = [_make_building("centro", GameConfig.START_CELL, 1, false)]
	last_save_unix = int(Time.get_unix_time_from_system())
	_recompute_network()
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
		"region": current_region,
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
		if b["cell"] == cell and String(b.get("region", "sierra")) == current_region:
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
	if current_region == "selva":
		if GameConfig.is_river_cell(cell):
			return true
	return cell in GameConfig.BLOCKED_CELLS


func is_unlocked(type: String) -> bool:
	if GameConfig.is_selva_type(type):
		return selva_unlocked
	if current_region == "selva" and type == "camino":
		return selva_unlocked
	if current_region == "selva" and not GameConfig.is_selva_type(type) and type != "camino":
		return false
	return centro_level() >= GameConfig.unlock_centro_level(type)


func unlock_hint(type: String) -> String:
	if GameConfig.is_selva_type(type) and not selva_unlocked:
		return "Abre la ceja de selva"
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
	if GameConfig.is_selva_type(type) and current_region != "selva":
		return "Solo en la ceja de selva"
	if current_region == "selva" and not GameConfig.is_selva_type(type) and type != "camino":
		return "Eso se construye en la sierra"
	if type == "orilla" and not _adjacent_to_river(cell):
		return "La orilla nace junto al río"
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
	_recompute_network()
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
	var got := 0
	if space <= 0:
		toast_requested.emit("Qollqas llenas")
		sfx_needed.emit("alert")
		# Still count the visit so leyendas can appear even with the store full.
	else:
		got = mini(int(b["ready"]), space)
		resources[produces] = amount(produces) + got
		collected_total[produces] = int(collected_total.get(produces, 0)) + got
		b["ready"] = int(b["ready"]) - got
		float_requested.emit(cell, "+%d" % got, Color(0.85, 0.95, 0.6))
		sfx_needed.emit("collect")
	if typ == "cantera":
		_maybe_muqui()
	if typ == "orilla":
		_maybe_yacumama()
	if typ == "chacra":
		_maybe_chulla()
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
		var period := _period_for_building(b)
		b["progress"] = float(b["progress"]) + delta
		if float(b["progress"]) >= period:
			b["progress"] = 0.0
			b["ready"] = GameConfig.yield_for(typ, b["level"])
			hud = true
	var legends := _tick_legends(delta)
	var mission_tick := _tick_missions(delta)
	_tick_region(delta)
	_maybe_unlock_selva()
	if structure:
		_recompute_network()
		_check_quests()
		state_changed.emit()
		save()
	if hud or legends or mission_tick:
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
		"templo1":
			return count_type("templo") >= 1
		"ofrenda1":
			return ofrendas_done >= 1
		"kallanka1":
			return count_type("kallanka") >= 1
		"train1":
			return unit_count() >= 1
		"raid1":
			return raid_wins >= 1
		"centro5":
			return centro_level() >= 5
		"camino3":
			return count_type("camino") >= 3
		"tambo1":
			return count_type("tambo") >= 1
		"chaski1":
			return missions_done >= 1
		"selva1":
			return selva_visited
		"chacra1":
			return count_type("chacra") >= 1
		"orilla1":
			return count_type("orilla") >= 1
		"yacumama1":
			return yacumama_seen
		"chulla1":
			return chulla_seen
		"supay1":
			return supay_done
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
	var report := {"seconds": used, "capped": elapsed > GameConfig.OFFLINE_CAP_SEC, "gains": {"comida": 0, "piedra": 0, "lana": 0, "madera": 0}}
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
	# Legends timers keep moving while away; battles never start offline.
	if ofrenda_calm > 0.0:
		ofrenda_calm = maxf(ofrenda_calm - seconds, 0.0)
	if muqui_cd > 0.0:
		muqui_cd = maxf(muqui_cd - seconds, 0.0)
	if is_training():
		if seconds >= train_left:
			var kind := training_type
			training_type = ""
			train_left = 0.0
			if unit_count() < unit_cap():
				units[kind] = int(units.get(kind, 0)) + 1
		else:
			train_left -= seconds
	if raid_phase == "idle" or raid_phase == "warning":
		raid_timer = maxf(raid_timer - seconds, GameConfig.RAID_WARN + 1.0)
		raid_phase = "idle"
	var remain_m := seconds
	var finished: Array = []
	for m in missions:
		var left := float(m.get("left", 0.0))
		if remain_m >= left:
			remain_m -= left
			finished.append(m)
		else:
			m["left"] = left - remain_m
			remain_m = 0.0
	for m in finished:
		missions.erase(m)
		missions_done += 1
		_grant(m.get("reward", {}), GameConfig.START_CELL)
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
		var period := _period_for_building(b)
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
		report["gains"][produces] = int(report["gains"].get(produces, 0)) + got


func consume_offline_report() -> Dictionary:
	var r: Dictionary = pending_offline.duplicate(true)
	pending_offline = {}
	return r


func save() -> void:
	if sim_mode or _is_shot_mode():
		return
	last_save_unix = int(Time.get_unix_time_from_system())
	var data := {
		"version": SAVE_VERSION,
		"resources": resources,
		"collected_total": collected_total,
		"quests_done": quests_done,
		"last_save_unix": last_save_unix,
		"buildings": [],
		"units": units.duplicate(),
		"training_type": training_type,
		"train_left": train_left,
		"train_time": train_time,
		"raid_wave": raid_wave,
		"raid_wins": raid_wins,
		"raid_timer": raid_timer,
		"raid_phase": "idle" if raid_phase == "battle" else raid_phase,
		"ofrenda_calm": ofrenda_calm,
		"ofrendas_done": ofrendas_done,
		"muqui_cd": muqui_cd,
		"bestiary": bestiary.duplicate(),
		"play_time": play_time,
		"missions": missions.duplicate(true),
		"missions_done": missions_done,
		"current_region": current_region,
		"selva_unlocked": selva_unlocked,
		"selva_visited": selva_visited,
		"selva_time": selva_time,
		"yacumama_seen": yacumama_seen,
		"chulla_seen": chulla_seen,
		"supay_done": supay_done,
	}
	for b in buildings:
		data["buildings"].append({
			"type": b["type"],
			"region": String(b.get("region", "sierra")),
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
	resources = {"comida": 0, "piedra": 0, "lana": 0, "madera": 0}
	var src: Dictionary = data.get("resources", {})
	for k in resources:
		resources[k] = int(src.get(k, 0))
	collected_total = {"comida": 0, "piedra": 0, "lana": 0, "madera": 0}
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
			"region": String(item.get("region", "sierra")),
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
	_load_legends(data)
	_load_missions(data)
	_load_region(data)
	_recompute_network()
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
	_reset_legends()
	current_region = "sierra"
	resources = {"comida": 48, "piedra": 36, "lana": 22, "madera": 10}
	collected_total = {"comida": 20, "piedra": 12, "lana": 6, "madera": 0}
	quests_done = ["anden1", "collect_comida", "vivienda1", "centro2", "qollqa1", "cantera_gate", "cantera1", "corral_gate"]
	pending_offline = {}
	buildings = [
		_make_building("centro", Vector2i(4, 4), 5, false),
		_make_building("vivienda", Vector2i(5, 3), 1, false),
		_make_building("anden", Vector2i(3, 4), 2, false),
		_make_building("anden", Vector2i(3, 5), 1, true),
		_make_building("qollqa", Vector2i(5, 4), 1, false),
		_make_building("cantera", Vector2i(6, 4), 1, false),
		_make_building("corral", Vector2i(5, 5), 1, false),
		_make_building("templo", Vector2i(4, 3), 1, false),
		_make_building("kallanka", Vector2i(4, 5), 1, false),
		_make_building("tambo", Vector2i(6, 5), 1, false),
		_make_building("camino", Vector2i(4, 6), 1, false),
		_make_building("camino", Vector2i(3, 3), 1, false),
		_make_building("camino", Vector2i(6, 3), 1, false),
		_make_building("camino", Vector2i(2, 4), 1, false),
	]
	var a := building_at(Vector2i(3, 4))
	if not a.is_empty():
		a["ready"] = 8
	var building := building_at(Vector2i(3, 5))
	if not building.is_empty():
		building["construct_left"] = 3.0
		building["construct_time"] = 8.0
	units = {"guerrero": 1, "hondero": 1}
	ofrendas_done = 1
	bestiary = ["ukuku", "muqui"]
	missions = [{
		"id": "mensaje",
		"title": "Mensaje a la ladera",
		"left": 9.0,
		"time": 16.0,
		"reward": {"comida": 6, "piedra": 6},
	}]
	_recompute_network()
	_backfill_quests()
	state_changed.emit()
	hud_changed.emit()
	quest_changed.emit()
	bestiary_changed.emit()


func _reset_legends() -> void:
	units = {"guerrero": 0, "hondero": 0}
	training_type = ""
	train_left = 0.0
	train_time = 0.0
	raid_wave = 0
	raid_wins = 0
	raid_timer = 0.0
	raid_phase = "idle"
	raid_kind = ""
	raid_power = 0
	raid_taps = 0
	raid_elapsed = 0.0
	ofrenda_calm = 0.0
	ofrendas_done = 0
	muqui_cd = 0.0
	muqui_pending = false
	bestiary = []
	play_time = 0.0
	raids_ready = false
	missions = []
	missions_done = 0
	_connected = {}
	_connected_selva = {}
	current_region = "sierra"
	selva_unlocked = false
	selva_visited = false
	selva_time = 0.0
	yacumama_seen = false
	chulla_seen = false
	supay_done = false
	yacumama_pending = false
	chulla_pending = false
	yacumama_cd = 0.0
	chulla_cd = 0.0


func _load_legends(data: Dictionary) -> void:
	_reset_legends()
	var src: Dictionary = data.get("units", {})
	units["guerrero"] = int(src.get("guerrero", 0))
	units["hondero"] = int(src.get("hondero", 0))
	training_type = String(data.get("training_type", ""))
	train_left = float(data.get("train_left", 0.0))
	train_time = float(data.get("train_time", 0.0))
	raid_wave = int(data.get("raid_wave", 0))
	raid_wins = int(data.get("raid_wins", 0))
	raid_timer = float(data.get("raid_timer", 0.0))
	raid_phase = String(data.get("raid_phase", "idle"))
	if raid_phase == "battle":
		raid_phase = "idle"
	ofrenda_calm = float(data.get("ofrenda_calm", 0.0))
	ofrendas_done = int(data.get("ofrendas_done", 0))
	muqui_cd = float(data.get("muqui_cd", 0.0))
	play_time = float(data.get("play_time", 0.0))
	bestiary = []
	for id in data.get("bestiary", []):
		bestiary.append(String(id))


func unit_count() -> int:
	return int(units.get("guerrero", 0)) + int(units.get("hondero", 0))


func unit_cap() -> int:
	var lv := 0
	for b in buildings:
		if b["type"] == "kallanka":
			lv = maxi(lv, _effective_level(b))
	return GameConfig.unit_cap_for(lv)


func army_power() -> int:
	var p := centro_level()
	p += int(units.get("guerrero", 0)) * GameConfig.unit_power("guerrero")
	p += int(units.get("hondero", 0)) * GameConfig.unit_power("hondero")
	if centro_level() >= 4:
		p += 5
	if ofrenda_calm > 0.0:
		p += 2
	return p


func has_kallanka() -> bool:
	return count_type("kallanka") >= 1


func has_templo() -> bool:
	return count_type("templo") >= 1


func is_training() -> bool:
	return training_type != "" and train_left > 0.0


func train_reason(kind: String) -> String:
	if not GameConfig.UNITS.has(kind):
		return "No se puede entrenar"
	if not has_kallanka():
		return "Necesitas una kallanka"
	var kall := {}
	for b in buildings:
		if b["type"] == "kallanka":
			kall = b
			break
	if not kall.is_empty() and bool(kall.get("constructing", false)):
		return "La kallanka aún se construye"
	if is_training():
		return "Ya hay un recluta en adiestramiento"
	if unit_count() >= unit_cap():
		return "Cupo de defensores lleno"
	if not can_afford(GameConfig.unit_cost(kind)):
		return "Faltan recursos"
	return ""


func train(kind: String) -> bool:
	var reason := train_reason(kind)
	if reason != "":
		toast_requested.emit(reason)
		sfx_needed.emit("alert")
		return false
	_pay(GameConfig.unit_cost(kind))
	training_type = kind
	train_time = GameConfig.unit_time(kind)
	train_left = train_time
	toast_requested.emit("Entrenando %s" % GameConfig.display_name(kind))
	sfx_needed.emit("build")
	hud_changed.emit()
	save()
	return true


func ofrenda_reason() -> String:
	if not has_templo():
		return "Necesitas un templo"
	var tem := {}
	for b in buildings:
		if b["type"] == "templo":
			tem = b
			break
	if not tem.is_empty() and bool(tem.get("constructing", false)) and int(tem.get("pending_level", 1)) == 1:
		return "El templo aún se construye"
	if ofrenda_calm > 30.0:
		return "La ofrenda aún resuena"
	if not can_afford(GameConfig.OFRENDA_COST):
		return "Faltan recursos"
	return ""


func ofrenda() -> bool:
	var reason := ofrenda_reason()
	if reason != "":
		toast_requested.emit(reason)
		sfx_needed.emit("alert")
		return false
	_pay(GameConfig.OFRENDA_COST)
	ofrenda_calm = GameConfig.OFRENDA_CALM
	ofrendas_done += 1
	if raid_phase == "idle":
		raid_timer += 40.0
	toast_requested.emit("Los Apus escuchan")
	sfx_needed.emit("quest")
	var cell := GameConfig.START_CELL
	for b in buildings:
		if b["type"] == "templo":
			cell = b["cell"]
			break
	float_requested.emit(cell, "Ofrenda", Color(0.95, 0.82, 0.4))
	_check_quests()
	hud_changed.emit()
	save()
	return true


func is_legend_unlocked(id: String) -> bool:
	return id in bestiary


func unlock_legend(id: String) -> void:
	if id == "" or id in bestiary:
		return
	# Chullachaqui stays locked until later content; do not auto-unlock here
	if not GameConfig.LEGENDS.has(id):
		return
	bestiary.append(id)
	bestiary_changed.emit()


func _maybe_muqui() -> void:
	if _is_shot_mode():
		return
	if muqui_pending or muqui_cd > 0.0:
		return
	if randf() > 0.30:
		return
	muqui_pending = true
	muqui_cd = 100.0
	unlock_legend("muqui")
	sfx_needed.emit("alert")
	muqui_event.emit()


func muqui_honor() -> void:
	if not muqui_pending:
		return
	muqui_pending = false
	var cost := {"comida": 8}
	if can_afford(cost):
		_pay(cost)
		_grant({"piedra": 16}, GameConfig.START_CELL)
		toast_requested.emit("El Muqui acepta el pacto")
		sfx_needed.emit("quest")
	else:
		toast_requested.emit("No hay comida para el pacto")
		sfx_needed.emit("alert")
		_muqui_refuse_result()
	hud_changed.emit()
	save()


func muqui_refuse() -> void:
	if not muqui_pending:
		return
	muqui_pending = false
	_muqui_refuse_result()
	hud_changed.emit()
	save()


func _muqui_refuse_result() -> void:
	if randf() < 0.5:
		_grant({"piedra": 4}, GameConfig.START_CELL)
		toast_requested.emit("El cerro calla, por ahora")
	else:
		var lost: int = mini(6, amount("piedra"))
		if lost > 0:
			resources["piedra"] = amount("piedra") - lost
			toast_requested.emit("La cantera se queja (-%d Piedra)" % lost)
		else:
			toast_requested.emit("La cantera se queda en silencio")
		sfx_needed.emit("alert")
		for b in buildings:
			if b["type"] == "cantera":
				b["ready"] = 0
				b["progress"] = 0.0


func _tick_legends(delta: float) -> bool:
	var changed := false
	play_time += delta
	if ofrenda_calm > 0.0:
		ofrenda_calm = maxf(ofrenda_calm - delta, 0.0)
	if muqui_cd > 0.0:
		muqui_cd = maxf(muqui_cd - delta, 0.0)
	if is_training():
		train_left = maxf(train_left - delta, 0.0)
		if train_left <= 0.0:
			var kind := training_type
			training_type = ""
			train_left = 0.0
			if unit_count() < unit_cap():
				units[kind] = int(units.get(kind, 0)) + 1
			toast_requested.emit("%s listo" % GameConfig.display_name(kind))
			sfx_needed.emit("ready")
			_check_quests()
			changed = true
	_tick_raid(delta)
	if raid_phase != "idle":
		changed = true
	return changed


func _tick_raid(delta: float) -> void:
	if _is_shot_mode():
		return
	if centro_level() < 3:
		return
	if raid_phase == "battle":
		raid_elapsed += delta
		if raid_elapsed >= GameConfig.RAID_BATTLE:
			resolve_raid()
		return
	if raid_timer <= 0.0 and raid_phase == "idle":
		raid_timer = GameConfig.RAID_FIRST if raid_wave == 0 else GameConfig.RAID_PERIOD
		if ofrenda_calm > 0.0:
			raid_timer += 40.0
	raid_timer = maxf(raid_timer - delta, 0.0)
	if raid_phase == "idle" and raid_timer <= GameConfig.RAID_WARN and raid_timer > 0.0:
		_begin_raid_warning()
	elif raid_phase == "warning" and raid_timer <= 0.0:
		_begin_raid_battle()


func _pick_raid_kind() -> String:
	if raid_wins >= 3 and centro_level() >= 4:
		return "amaru"
	return "ukuku"


func _begin_raid_warning() -> void:
	raid_phase = "warning"
	raid_kind = _pick_raid_kind()
	unlock_legend(raid_kind)
	toast_requested.emit("Se acerca un %s" % GameConfig.display_name(raid_kind))
	sfx_needed.emit("alert")
	raid_updated.emit()


func _begin_raid_battle() -> void:
	raid_phase = "battle"
	raid_kind = _pick_raid_kind() if raid_kind == "" else raid_kind
	raid_power = GameConfig.raid_power_for(raid_kind, raid_wave)
	raid_taps = 0
	raid_elapsed = 0.0
	unlock_legend(raid_kind)
	toast_requested.emit("Incursión: %s" % GameConfig.display_name(raid_kind))
	sfx_needed.emit("alert")
	raid_updated.emit()


func tap_defend() -> void:
	if raid_phase != "battle":
		return
	if raid_taps >= GameConfig.RAID_TAP_MAX:
		return
	raid_taps += 1
	sfx_needed.emit("ui")
	raid_updated.emit()


func defense_power() -> int:
	return army_power() + raid_taps


func resolve_raid() -> void:
	if raid_phase != "battle":
		return
	var mine := defense_power()
	var won := mine >= raid_power
	var kind := raid_kind
	raid_phase = "idle"
	raid_kind = ""
	raid_elapsed = 0.0
	raid_timer = GameConfig.RAID_PERIOD
	if ofrenda_calm > 0.0:
		raid_timer += 30.0
	raid_wave += 1
	if won:
		raid_wins += 1
		_grant(GameConfig.raid_reward_for(kind), GameConfig.START_CELL)
		toast_requested.emit("El ayllu resiste al %s" % GameConfig.display_name(kind))
		sfx_needed.emit("quest")
		_mark_supay_if_needed(kind, true)
	else:
		for k in GameConfig.RESOURCE_ORDER:
			var take: int = mini(maxi(int(amount(k) * 0.2), 3), amount(k))
			if take > 0:
				resources[k] = amount(k) - take
		toast_requested.emit("El %s se llevó parte de la cosecha" % GameConfig.display_name(kind))
		sfx_needed.emit("alert")
		_mark_supay_if_needed(kind, false)
	_check_quests()
	hud_changed.emit()
	raid_updated.emit()
	save()


func force_raid_for_shots(kind: String = "ukuku") -> void:
	raid_kind = kind
	raid_phase = "battle"
	raid_power = GameConfig.raid_power_for(kind, 0)
	raid_taps = 2
	raid_elapsed = 1.0
	unlock_legend(kind)
	raid_updated.emit()


func force_muqui_for_shots() -> void:
	muqui_pending = true
	unlock_legend("muqui")
	muqui_event.emit()


func _load_missions(data: Dictionary) -> void:
	missions = []
	missions_done = int(data.get("missions_done", 0))
	for item in data.get("missions", []):
		if typeof(item) != TYPE_DICTIONARY:
			continue
		missions.append({
			"id": String(item.get("id", "")),
			"title": String(item.get("title", "Chaski")),
			"left": float(item.get("left", 0.0)),
			"time": float(item.get("time", 1.0)),
			"reward": item.get("reward", {}),
		})


func _flood_region(region: String) -> Dictionary:
	var occ: Dictionary = {}
	var start := GameConfig.START_CELL if region == "sierra" else GameConfig.SELVA_START
	for b in buildings:
		if String(b.get("region", "sierra")) != region:
			continue
		if _effective_level(b) <= 0 and String(b["type"]) != "camino":
			if bool(b.get("constructing", false)) and int(b.get("pending_level", 1)) == 1:
				if String(b["type"]) == "camino":
					occ[b["cell"]] = true
				continue
		occ[b["cell"]] = true
		if String(b["type"]) == "centro" or String(b["type"]) == "claro":
			start = b["cell"]
	var net: Dictionary = {}
	if not occ.has(start):
		return net
	var q: Array = [start]
	net[start] = true
	var i := 0
	while i < q.size():
		var c: Vector2i = q[i]
		i += 1
		for n in [Vector2i(c.x + 1, c.y), Vector2i(c.x - 1, c.y), Vector2i(c.x, c.y + 1), Vector2i(c.x, c.y - 1)]:
			if occ.has(n) and not net.has(n):
				net[n] = true
				q.append(n)
	return net


func _recompute_network() -> void:
	_connected = _flood_region("sierra")
	_connected_selva = _flood_region("selva")


func cell_on_road(cell: Vector2i, region: String = "") -> bool:
	var r := region if region != "" else current_region
	var net: Dictionary = _connected_selva if r == "selva" else _connected
	if net.is_empty() and _connected.is_empty() and _connected_selva.is_empty():
		_recompute_network()
		net = _connected_selva if r == "selva" else _connected
	return net.has(cell)


func road_count() -> int:
	return count_type("camino")


func connected_count() -> int:
	if _connected.is_empty():
		_recompute_network()
	return _connected.size()


func _period_for_building(b: Dictionary) -> float:
	var typ: String = b["type"]
	var p := GameConfig.period_for(typ, int(b["level"]))
	if p > 0.0 and cell_on_road(b["cell"], String(b.get("region", "sierra"))):
		p *= 0.8
	return p


func has_tambo() -> bool:
	return count_type("tambo") >= 1


func tambo_level() -> int:
	var lv := 0
	for b in buildings:
		if b["type"] == "tambo":
			lv = maxi(lv, _effective_level(b))
	return lv


func mission_active() -> bool:
	return not missions.is_empty()


func current_mission() -> Dictionary:
	if missions.is_empty():
		return {}
	return missions[0]


func mission_reason(id: String) -> String:
	if not GameConfig.MISSIONS.has(id):
		return "Misión desconocida"
	if not has_tambo():
		return "Necesitas un tambo"
	var tb := {}
	for b in buildings:
		if b["type"] == "tambo":
			tb = b
			break
	if not tb.is_empty() and bool(tb.get("constructing", false)) and int(tb.get("pending_level", 1)) == 1:
		return "El tambo aún se construye"
	if mission_active():
		return "Ya hay un chaski en ruta"
	if not can_afford(GameConfig.MISSIONS[id]["cost"]):
		return "Faltan recursos"
	return ""


func start_mission(id: String) -> bool:
	var reason := mission_reason(id)
	if reason != "":
		toast_requested.emit(reason)
		sfx_needed.emit("alert")
		return false
	var spec: Dictionary = GameConfig.MISSIONS[id]
	_pay(spec["cost"])
	var t := GameConfig.mission_time(id, tambo_level(), road_count())
	missions.append({
		"id": id,
		"title": String(spec["title"]),
		"left": t,
		"time": t,
		"reward": spec["reward"],
	})
	toast_requested.emit("El chaski parte")
	sfx_needed.emit("build")
	mission_changed.emit()
	hud_changed.emit()
	save()
	return true


func _tick_missions(delta: float) -> bool:
	if missions.is_empty():
		return false
	var changed := false
	var finished: Array = []
	for m in missions:
		m["left"] = maxf(float(m["left"]) - delta, 0.0)
		if float(m["left"]) <= 0.0:
			finished.append(m)
		changed = true
	for m in finished:
		missions.erase(m)
		missions_done += 1
		var cell := GameConfig.START_CELL
		for b in buildings:
			if b["type"] == "tambo":
				cell = b["cell"]
				break
		_grant(m.get("reward", {}), cell)
		toast_requested.emit("El chaski ha vuelto")
		sfx_needed.emit("quest")
		_check_quests()
		mission_changed.emit()
	return changed


func force_mission_for_shots() -> void:
	if missions.is_empty():
		missions.append({
			"id": "mensaje",
			"title": "Mensaje a la ladera",
			"left": 9.0,
			"time": 16.0,
			"reward": {"comida": 6, "piedra": 6},
		})
	mission_changed.emit()
	hud_changed.emit()


func _adjacent_to_river(cell: Vector2i) -> bool:
	for n in [Vector2i(cell.x + 1, cell.y), Vector2i(cell.x - 1, cell.y), Vector2i(cell.x, cell.y + 1), Vector2i(cell.x, cell.y - 1)]:
		if GameConfig.is_river_cell(n):
			return true
	return false


func _load_region(data: Dictionary) -> void:
	current_region = String(data.get("current_region", "sierra"))
	if current_region != "selva":
		current_region = "sierra"
	selva_unlocked = bool(data.get("selva_unlocked", false))
	selva_visited = bool(data.get("selva_visited", false))
	selva_time = float(data.get("selva_time", 0.0))
	yacumama_seen = bool(data.get("yacumama_seen", false))
	chulla_seen = bool(data.get("chulla_seen", false))
	supay_done = bool(data.get("supay_done", false))
	if selva_unlocked:
		_ensure_claro()


func _maybe_unlock_selva() -> void:
	if selva_unlocked:
		return
	if _is_shot_mode():
		return
	if centro_level() >= 5 and has_tambo():
		selva_unlocked = true
		_ensure_claro()
		toast_requested.emit("Se abre el camino a la ceja de selva")
		sfx_needed.emit("quest")
		hud_changed.emit()
		save()


func _ensure_claro() -> void:
	for b in buildings:
		if b["type"] == "claro":
			return
	var prev := current_region
	current_region = "selva"
	buildings.append(_make_building("claro", GameConfig.SELVA_START, 1, false))
	current_region = prev
	_recompute_network()


func can_travel(to: String) -> bool:
	if to == current_region:
		return false
	if to == "selva":
		return selva_unlocked
	return true


func travel(to: String) -> bool:
	if to != "sierra" and to != "selva":
		return false
	if to == current_region:
		return false
	if to == "selva" and not selva_unlocked:
		_maybe_unlock_selva()
		if not selva_unlocked:
			toast_requested.emit("Primero un tambo y el centro en nivel 5")
			sfx_needed.emit("alert")
			return false
	current_region = to
	if to == "selva":
		selva_visited = true
		_ensure_claro()
	_recompute_network()
	_check_quests()
	state_changed.emit()
	hud_changed.emit()
	quest_changed.emit()
	region_changed.emit()
	if to == "selva":
		toast_requested.emit("Llegaste a la ceja de selva")
	else:
		toast_requested.emit("De vuelta a la sierra")
	sfx_needed.emit("collect")
	save()
	return true


func toggle_region() -> void:
	if current_region == "sierra":
		travel("selva")
	else:
		travel("sierra")


func _tick_region(delta: float) -> void:
	if yacumama_cd > 0.0:
		yacumama_cd = maxf(yacumama_cd - delta, 0.0)
	if chulla_cd > 0.0:
		chulla_cd = maxf(chulla_cd - delta, 0.0)
	if current_region != "selva" or _is_shot_mode():
		return
	selva_time += delta
	if not yacumama_seen and not yacumama_pending and selva_time >= 28.0 and yacumama_cd <= 0.0 and count_type("orilla") >= 1:
		_maybe_yacumama_force()
	if not chulla_seen and not chulla_pending and selva_time >= 22.0 and chulla_cd <= 0.0:
		_begin_chulla()


func _maybe_yacumama_force() -> void:
	if _is_shot_mode() or yacumama_pending or yacumama_seen:
		return
	yacumama_pending = true
	yacumama_cd = 110.0
	yacumama_seen = true
	unlock_legend("yacumama")
	sfx_needed.emit("alert")
	world_event.emit("yacumama")
	_check_quests()


func _maybe_yacumama() -> void:
	if _is_shot_mode() or yacumama_pending or yacumama_cd > 0.0:
		return
	if randf() > 0.32:
		return
	yacumama_pending = true
	yacumama_cd = 110.0
	yacumama_seen = true
	unlock_legend("yacumama")
	sfx_needed.emit("alert")
	world_event.emit("yacumama")
	_check_quests()


func yacumama_honor() -> void:
	if not yacumama_pending:
		return
	yacumama_pending = false
	var cost := {"comida": 6}
	if can_afford(cost):
		_pay(cost)
		_grant({"comida": 12, "madera": 6}, GameConfig.SELVA_START)
		toast_requested.emit("El río da pesca")
		sfx_needed.emit("quest")
	else:
		toast_requested.emit("No hay ofrenda para el río")
		sfx_needed.emit("alert")
	hud_changed.emit()
	save()


func yacumama_refuse() -> void:
	if not yacumama_pending:
		return
	yacumama_pending = false
	if randf() < 0.45:
		_grant({"comida": 5}, GameConfig.SELVA_START)
		toast_requested.emit("El río calla, por ahora")
	else:
		var lost: int = mini(8, amount("comida"))
		if lost > 0:
			resources["comida"] = amount("comida") - lost
			toast_requested.emit("El agua crece (-%d Comida)" % lost)
		for b in buildings:
			if b["type"] == "orilla":
				b["ready"] = 0
				b["progress"] = 0.0
		sfx_needed.emit("alert")
	hud_changed.emit()
	save()


func _maybe_chulla() -> void:
	if _is_shot_mode() or chulla_pending or chulla_seen:
		return
	if chulla_cd > 0.0 or randf() > 0.35:
		return
	_begin_chulla()


func _begin_chulla() -> void:
	chulla_pending = true
	chulla_cd = 140.0
	chulla_seen = true
	unlock_legend("chullachaqui")
	sfx_needed.emit("alert")
	world_event.emit("chullachaqui")
	_check_quests()


func chulla_stay() -> void:
	if not chulla_pending:
		return
	chulla_pending = false
	_grant({"madera": 6}, GameConfig.SELVA_START)
	toast_requested.emit("Reconociste el camino")
	sfx_needed.emit("quest")
	hud_changed.emit()
	save()


func chulla_follow() -> void:
	if not chulla_pending:
		return
	chulla_pending = false
	var lost: int = mini(8, amount("comida"))
	if lost > 0:
		resources["comida"] = amount("comida") - lost
	toast_requested.emit("El monte te extravía un rato")
	sfx_needed.emit("alert")
	if mission_active():
		var m: Dictionary = missions[0]
		m["left"] = float(m.get("left", 0.0)) + 12.0
	hud_changed.emit()
	save()


func can_meet_supay() -> bool:
	if supay_done:
		return false
	return centro_level() >= 5 and count_type("cantera") >= 1 and selva_visited and (yacumama_seen or chulla_seen)


func begin_supay_pact() -> void:
	var cost := {"piedra": 12, "comida": 8}
	if not can_afford(cost):
		toast_requested.emit("Faltan recursos para el pacto")
		sfx_needed.emit("alert")
		return
	_pay(cost)
	supay_done = true
	unlock_legend("supay")
	_grant({"piedra": 16, "madera": 8}, GameConfig.START_CELL)
	toast_requested.emit("El señor de adentro acepta el pacto")
	sfx_needed.emit("quest")
	_check_quests()
	hud_changed.emit()
	save()


func begin_supay_fight() -> void:
	unlock_legend("supay")
	raid_kind = "supay"
	raid_phase = "battle"
	raid_power = GameConfig.raid_power_for("supay", raid_wave)
	raid_taps = 0
	raid_elapsed = 0.0
	toast_requested.emit("Prueba del Supay")
	sfx_needed.emit("alert")
	raid_updated.emit()


# mark supay done when a supay raid resolves as win — hook in resolve_raid
func _mark_supay_if_needed(kind: String, won: bool) -> void:
	if kind == "supay":
		supay_done = true
		unlock_legend("supay")
		_check_quests()


func force_selva_for_shots() -> void:
	selva_unlocked = true
	_ensure_claro()
	# place a modest camp if missing
	current_region = "selva"
	if count_type("chacra") == 0:
		buildings.append(_make_building("chacra", Vector2i(5, 3), 1, false))
	if count_type("orilla") == 0:
		var placed := false
		for y in GameConfig.ROWS:
			for x in GameConfig.COLS:
				var c := Vector2i(x, y)
				if is_blocked(c) or has_building(c):
					continue
				if _adjacent_to_river(c):
					buildings.append(_make_building("orilla", c, 1, false))
					placed = true
					break
			if placed:
				break
	selva_visited = true
	_recompute_network()
	state_changed.emit()
	hud_changed.emit()
	quest_changed.emit()
	region_changed.emit()


func force_event_for_shots(kind: String) -> void:
	if kind == "yacumama":
		yacumama_pending = true
		yacumama_seen = true
		unlock_legend("yacumama")
		world_event.emit("yacumama")
	elif kind == "chullachaqui":
		chulla_pending = true
		chulla_seen = true
		unlock_legend("chullachaqui")
		world_event.emit("chullachaqui")
	elif kind == "supay":
		unlock_legend("supay")
		world_event.emit("supay")
	_check_quests()
	hud_changed.emit()
