extends Node
## Fast-forward a plausible player over casual days and a binge session.
## Invoked with: godot -- --sim=/tmp/sim-balance.txt

var _t := 0.0
var _log: Array = []
var _quests_seen: Dictionary = {}
var _stuck_quest := ""
var _stuck_since := 0.0
var _flags: Dictionary = {}
var _raid_wins_seen := 0
var _warnings: Array = []


func run(out_path: String) -> void:
	_mute_world()
	seed(20261130)
	var binge := _run_scenario("binge", 0, [ {"kind": "active", "sec": 90.0 * 60.0} ])
	seed(20261130)
	var casual := _run_scenario("casual_3d", 0, _casual_plan())
	var text := _format_report(binge, casual)
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	if f:
		f.store_string(text)
		f.close()
	print(text)
	print("SIM_DONE")


func _mute_world() -> void:
	for sig in GameState.get_signal_list():
		var sname := String(sig["name"])
		for c in GameState.get_signal_connection_list(sname):
			var cb: Callable = c["callable"]
			if GameState.is_connected(sname, cb):
				GameState.disconnect(sname, cb)


func _casual_plan() -> Array:
	var plan: Array = []
	for day in 3:
		plan.append({"kind": "active", "sec": 12.0 * 60.0, "label": "d%d morning" % (day + 1)})
		plan.append({"kind": "offline", "sec": 6.0 * 3600.0, "label": "d%d mid" % (day + 1)})
		plan.append({"kind": "active", "sec": 10.0 * 60.0, "label": "d%d evening" % (day + 1)})
		plan.append({"kind": "offline", "sec": 10.0 * 3600.0, "label": "d%d night" % (day + 1)})
	return plan


func _run_scenario(name: String, _unused: int, plan: Array) -> Dictionary:
	_t = 0.0
	_log.clear()
	_quests_seen.clear()
	_stuck_quest = ""
	_stuck_since = 0.0
	_flags.clear()
	_raid_wins_seen = 0
	_warnings.clear()
	GameState.sim_mode = true
	GameState.new_game()
	_note("start", "Nueva partida")
	_snap_quest()
	var active_acc := 0.0
	for step in plan:
		var kind: String = step["kind"]
		var sec: float = float(step["sec"])
		if kind == "active":
			_play_active(sec)
			active_acc += sec
		else:
			_play_offline(sec)
	_act()
	_snap_quest()
	return {
		"name": name,
		"time": _t,
		"active": active_acc,
		"log": _log.duplicate(true),
		"quests": GameState.quests_done.duplicate(),
		"resources": GameState.resources.duplicate(),
		"units": GameState.units.duplicate(),
		"centro": GameState.centro_level(),
		"selva": GameState.selva_visited,
		"wins": GameState.raid_wins,
		"missions": GameState.missions_done,
		"bestiary": GameState.bestiary.duplicate(),
		"buildings": _building_summary(),
		"warnings": _warnings.duplicate(),
		"all_quests": GameState.all_quests_done(),
		"yacumama": GameState.yacumama_seen,
		"chulla": GameState.chulla_seen,
		"supay": GameState.supay_done,
	}


func _play_active(seconds: float) -> void:
	var left := seconds
	var dt := 4.0
	var guard := 0
	while left > 0.0:
		var step: float = minf(dt, left)
		_act()
		GameState.tick(step)
		_t += step
		left -= step
		_watch()
		guard += 1
		if guard % 600 == 0:
			print("SIM_PROGRESS t=", _fmt(_t), " centro=", GameState.centro_level(), " q=", str(GameState.current_quest().get("id", "")), " ", _res_str())
		if guard > 200000:
			print("SIM_GUARD_BREAK")
			break
	_act()


func _play_offline(seconds: float) -> void:
	var used: float = minf(seconds, float(GameConfig.OFFLINE_CAP_SEC))
	var report := {"seconds": used, "capped": seconds > float(GameConfig.OFFLINE_CAP_SEC), "gains": {"comida": 0, "piedra": 0, "lana": 0, "madera": 0}}
	GameState._simulate(used, report)
	GameState._check_quests()
	_t += seconds
	var g: Dictionary = report["gains"]
	_note("offline", "Ausente %s (produce %s; +%d comida, +%d piedra, +%d lana, +%d madera)" % [
		_fmt(_t), "sí" if not bool(report["capped"]) else "tope 4h",
		int(g.get("comida", 0)), int(g.get("piedra", 0)), int(g.get("lana", 0)), int(g.get("madera", 0))
	])
	_snap_quest()


func _watch() -> void:
	_snap_quest()
	if GameState.raid_wins > _raid_wins_seen:
		_raid_wins_seen = GameState.raid_wins
		_note("raid", "Incursión ganada (total %d, poder %d)" % [GameState.raid_wins, GameState.army_power()])
	if GameState.selva_unlocked and not _flags.get("selva_u", false):
		_flags["selva_u"] = true
		_note("selva", "Ceja de selva desbloqueada")
	if GameState.selva_visited and not _flags.get("selva_v", false):
		_flags["selva_v"] = true
		_note("selva", "Viaje a la ceja de selva")
	if GameState.yacumama_seen and not _flags.get("yacu", false):
		_flags["yacu"] = true
		_note("legend", "Yacumama")
	if GameState.chulla_seen and not _flags.get("chulla", false):
		_flags["chulla"] = true
		_note("legend", "Chullachaqui")
	if GameState.supay_done and not _flags.get("supay", false):
		_flags["supay"] = true
		_note("legend", "Supay resuelto")
	var q := GameState.current_quest()
	var qid := String(q.get("id", ""))
	if qid != _stuck_quest:
		_stuck_quest = qid
		_stuck_since = _t
	elif qid != "" and _t - _stuck_since >= 8.0 * 60.0:
		var key := "stuck_" + qid
		if not _flags.get(key, false):
			_flags[key] = true
			var msg := "Atascado >8 min de reloj en objetivo %s (centro %d, %s)" % [qid, GameState.centro_level(), _res_str()]
			_warnings.append(msg)
			_note("warn", msg)


func _snap_quest() -> void:
	for id in GameState.quests_done:
		if not _quests_seen.has(id):
			_quests_seen[id] = _t
			_note("quest", "Objetivo %s" % id)


func _act() -> void:
	_collect_all()
	_handle_events()
	_handle_raid()
	_do_quest_action()
	_expand()
	_military()
	_missions()
	_travel_if_ready()
	_meet_supay()


func _collect_all() -> void:
	for b in GameState.buildings:
		if int(b.get("ready", 0)) > 0:
			GameState.collect(b["cell"])


func _handle_events() -> void:
	if GameState.muqui_pending:
		GameState.muqui_honor()
	if GameState.yacumama_pending:
		GameState.yacumama_honor()
	if GameState.chulla_pending:
		GameState.chulla_stay()


func _handle_raid() -> void:
	if GameState.raid_phase == "battle":
		while GameState.raid_taps < GameConfig.RAID_TAP_MAX:
			GameState.tap_defend()


func _owned_or_building(typ: String) -> bool:
	for b in GameState.buildings:
		if b["type"] == typ:
			return true
	return false


func _do_quest_action() -> void:
	var q := GameState.current_quest()
	if q.is_empty():
		return
	var id := String(q["id"])
	match id:
		"anden1":
			if not _owned_or_building("anden"):
				_try_place("anden")
		"vivienda1":
			if not _owned_or_building("vivienda"):
				_try_place("vivienda")
		"centro2", "cantera_gate", "corral_gate", "centro5":
			_try_upgrade_type("centro")
		"qollqa1":
			if not _owned_or_building("qollqa"):
				_try_place("qollqa")
		"cantera1":
			if not _owned_or_building("cantera"):
				_try_place("cantera")
		"corral1":
			if not _owned_or_building("corral"):
				_try_place("corral")
		"upgrade_anden":
			_try_upgrade_type("anden")
		"templo1":
			if not _owned_or_building("templo"):
				_try_place("templo")
		"ofrenda1":
			GameState.ofrenda()
		"kallanka1":
			if not _owned_or_building("kallanka"):
				_try_place("kallanka")
		"train1":
			if GameState.train_reason("guerrero") == "":
				GameState.train("guerrero")
			elif GameState.train_reason("hondero") == "":
				GameState.train("hondero")
		"camino3":
			_try_place("camino")
		"tambo1":
			if not _owned_or_building("tambo"):
				_try_place("tambo")
		"chaski1":
			_start_any_mission()
		"selva1":
			if GameState.current_region != "selva":
				GameState.travel("selva")
		"chacra1":
			if GameState.current_region != "selva":
				GameState.travel("selva")
			_try_place("chacra")
		"orilla1":
			if GameState.current_region != "selva":
				GameState.travel("selva")
			_try_place("orilla")
		"yacumama1", "chulla1":
			if GameState.current_region != "selva":
				GameState.travel("selva")
		"supay1":
			_meet_supay()
		_:
			pass


func _quest_reserve() -> Dictionary:
	var reserved := {"comida": 0, "piedra": 0, "lana": 0, "madera": 0}
	# Always keep enough to push the centro if it can still grow.
	if GameState.centro_level() < 5:
		var ccell := GameConfig.START_CELL
		for b in GameState.buildings:
			if b["type"] == "centro":
				ccell = b["cell"]
				break
		var reason := GameState.upgrade_reason(ccell)
		# Reserve the next centro cost even if a temporary reason blocks it.
		var nxt := GameState.centro_level() + 1
		var cost: Dictionary = GameConfig.cost_for("centro", nxt)
		for k in reserved:
			reserved[k] = int(cost.get(k, 0))
		if reason == "" or reason == "Faltan recursos":
			pass
	var q := GameState.current_quest()
	if q.is_empty():
		return reserved
	var id := String(q["id"])
	var extra := {}
	match id:
		"anden1":
			extra = GameConfig.cost_for("anden", 1)
		"vivienda1":
			extra = GameConfig.cost_for("vivienda", 1)
		"qollqa1":
			extra = GameConfig.cost_for("qollqa", 1)
		"cantera1":
			extra = GameConfig.cost_for("cantera", 1)
		"corral1":
			extra = GameConfig.cost_for("corral", 1)
		"templo1":
			extra = GameConfig.cost_for("templo", 1)
		"kallanka1":
			extra = GameConfig.cost_for("kallanka", 1)
		"tambo1":
			extra = GameConfig.cost_for("tambo", 1)
		"chacra1":
			extra = GameConfig.cost_for("chacra", 1)
		"orilla1":
			extra = GameConfig.cost_for("orilla", 1)
		"camino3":
			extra = GameConfig.cost_for("camino", 1)
		"ofrenda1":
			extra = GameConfig.OFRENDA_COST
		"train1":
			extra = GameConfig.unit_cost("guerrero")
		"chaski1":
			extra = GameConfig.MISSIONS["mensaje"]["cost"]
		"upgrade_anden":
			extra = GameConfig.cost_for("anden", 2)
		_:
			extra = {}
	for k in reserved:
		reserved[k] = maxi(int(reserved[k]), int(extra.get(k, 0)))
	return reserved


func _afford_after_reserve(cost: Dictionary) -> bool:
	var reserved := _quest_reserve()
	for k in GameConfig.RESOURCE_ORDER:
		var have := GameState.amount(k)
		var need := int(cost.get(k, 0)) + int(reserved.get(k, 0))
		# If this cost *is* the reserved centro/quest spend, don't double-count.
		# Callers for the reserved action itself should use GameState.can_afford.
		if have < need:
			return false
	return true


func _expand() -> void:
	# Do not starve the current objective or the next centro upgrade.
	if GameState.workers_free() <= 0:
		if _afford_after_reserve(GameConfig.cost_for("vivienda", 1)):
			if not _try_upgrade_type("vivienda"):
				_try_place("vivienda")
	if GameState.centro_level() < 2:
		return
	if GameState.count_type("anden") < 2 and GameState.is_unlocked("anden") and _afford_after_reserve(GameConfig.cost_for("anden", 1)):
		_try_place("anden")
	if GameState.count_type("cantera") < 2 and GameState.is_unlocked("cantera") and _afford_after_reserve(GameConfig.cost_for("cantera", 1)):
		_try_place("cantera")
	if GameState.count_type("qollqa") < 2 and GameState.is_unlocked("qollqa") and _afford_after_reserve(GameConfig.cost_for("qollqa", 1)):
		_try_place("qollqa")
	if GameState.is_unlocked("corral") and GameState.count_type("corral") < 1 and _afford_after_reserve(GameConfig.cost_for("corral", 1)):
		_try_place("corral")
	_try_upgrade_type("centro")
	if _afford_after_reserve(GameConfig.cost_for("anden", GameState.centro_level())):
		_try_upgrade_type("anden")
	_try_upgrade_type("cantera")
	_try_upgrade_type("corral")
	if GameState.current_region == "sierra" and GameState.is_unlocked("camino") and GameState.count_type("camino") < 5:
		if _afford_after_reserve(GameConfig.cost_for("camino", 1)):
			_try_place("camino")
	if GameState.current_region == "selva":
		if GameState.count_type("chacra") < 2 and _afford_after_reserve(GameConfig.cost_for("chacra", 1)):
			_try_place("chacra")
		if GameState.count_type("orilla") < 2 and _afford_after_reserve(GameConfig.cost_for("orilla", 1)):
			_try_place("orilla")
		if GameState.count_type("camino") < 3 and _afford_after_reserve(GameConfig.cost_for("camino", 1)):
			_try_place("camino")


func _military() -> void:
	if GameState.has_kallanka():
		if GameState.unit_count() < GameState.unit_cap():
			if GameState.train_reason("guerrero") == "":
				GameState.train("guerrero")
			elif GameState.train_reason("hondero") == "":
				GameState.train("hondero")
	if GameState.has_templo() and GameState.ofrenda_reason() == "":
		GameState.ofrenda()


func _missions() -> void:
	if GameState.has_tambo() and not GameState.mission_active():
		_start_any_mission()


func _start_any_mission() -> void:
	for id in ["mensaje", "trueque_piedra", "trueque_lana"]:
		if GameState.mission_reason(id) == "":
			GameState.start_mission(id)
			return


func _travel_if_ready() -> void:
	if GameState.selva_unlocked and not GameState.selva_visited:
		GameState.travel("selva")


func _meet_supay() -> void:
	if GameState.can_meet_supay() and not GameState.supay_done:
		if GameState.current_region != "sierra":
			GameState.travel("sierra")
		GameState.begin_supay_pact()
		if not GameState.supay_done and GameState.raid_phase != "battle":
			GameState.begin_supay_fight()


func _try_place(typ: String) -> bool:
	if typ == "camino":
		return _place_road()
	var cell := _find_cell(typ)
	if cell.x < 0:
		return false
	if GameState.can_place(typ, cell):
		return GameState.place(typ, cell)
	return false


func _place_road() -> bool:
	for b in GameState.buildings:
		if String(b.get("region", "sierra")) != GameState.current_region:
			continue
		var c: Vector2i = b["cell"]
		for n in [Vector2i(c.x + 1, c.y), Vector2i(c.x - 1, c.y), Vector2i(c.x, c.y + 1), Vector2i(c.x, c.y - 1)]:
			if GameState.can_place("camino", n):
				return GameState.place("camino", n)
	return false


func _try_upgrade_type(typ: String) -> bool:
	for b in GameState.buildings:
		if b["type"] != typ:
			continue
		if String(b.get("region", "sierra")) != GameState.current_region and typ != "centro":
			# centro lives in sierra; travel back if needed
			continue
		var cell: Vector2i = b["cell"]
		if typ == "centro" and GameState.centro_level() >= GameConfig.max_level("centro"):
			return false
		if typ == "centro" and GameState.current_region != "sierra":
			# Don't yank the player out of the selva unless the upgrade can actually be paid.
			var cost: Dictionary = GameConfig.cost_for("centro", GameState.centro_level() + 1)
			if not GameState.can_afford(cost):
				return false
			GameState.travel("sierra")
		if GameState.can_upgrade(cell):
			return GameState.upgrade(cell)
	return false


func _find_cell(typ: String) -> Vector2i:
	var origin := GameConfig.START_CELL
	if typ == "orilla":
		for river in GameConfig.SELVA_RIVER:
			for n in [Vector2i(river.x + 1, river.y), Vector2i(river.x - 1, river.y), Vector2i(river.x, river.y + 1), Vector2i(river.x, river.y - 1)]:
				if GameState.can_place(typ, n):
					return n
		return Vector2i(-1, -1)
	if GameConfig.is_selva_type(typ) or (GameState.current_region == "selva" and typ == "camino"):
		origin = GameConfig.SELVA_START
	for radius in range(1, 9):
		for x in range(origin.x - radius, origin.x + radius + 1):
			for y in range(origin.y - radius, origin.y + radius + 1):
				if maxi(absi(x - origin.x), absi(y - origin.y)) != radius:
					continue
				var cell := Vector2i(x, y)
				if GameState.can_place(typ, cell):
					return cell
	return Vector2i(-1, -1)


func _building_summary() -> Dictionary:
	var d := {}
	for b in GameState.buildings:
		var typ: String = b["type"]
		var key := typ
		if not d.has(key):
			d[key] = {"n": 0, "max": 0}
		d[key]["n"] = int(d[key]["n"]) + 1
		d[key]["max"] = maxi(int(d[key]["max"]), int(b["level"]))
	return d


func _note(kind: String, text: String) -> void:
	_log.append({"t": _t, "kind": kind, "text": text})


func _res_str() -> String:
	return "c%d p%d l%d m%d" % [
		GameState.amount("comida"), GameState.amount("piedra"),
		GameState.amount("lana"), GameState.amount("madera")
	]


func _fmt(t: float) -> String:
	var s := int(t)
	var days := int(s / 86400)
	s -= days * 86400
	var h := int(s / 3600)
	s -= h * 3600
	var m := int(s / 60)
	var sec := s - m * 60
	if days > 0:
		return "día %d %02d:%02d:%02d" % [days + 1, h, m, sec]
	if h > 0:
		return "%d:%02d:%02d" % [h, m, sec]
	return "%d:%02d" % [m, sec]


func _format_report(binge: Dictionary, casual: Dictionary) -> String:
	var parts: PackedStringArray = PackedStringArray()
	parts.append("IMPERIOS Y LEYENDAS — simulación de ritmo  v%s" % GameConfig.GAME_VERSION)
	parts.append(_scenario_text(binge))
	parts.append(_scenario_text(casual))
	parts.append(_pace_notes(binge, casual))
	return "\n".join(parts) + "\n"


func _scenario_text(s: Dictionary) -> String:
	var lines: PackedStringArray = PackedStringArray()
	lines.append("\n== %s ==" % s["name"])
	lines.append("Reloj total %s; juego activo %s" % [_fmt(float(s["time"])), _fmt(float(s["active"]))])
	lines.append("Centro %d | unidades %s | incursiones ganadas %d | chaskis %d | selva %s" % [
		int(s["centro"]), str(s["units"]), int(s["wins"]), int(s["missions"]),
		"sí" if bool(s["selva"]) else "no"
	])
	lines.append("Recursos finales: %s" % str(s["resources"]))
	lines.append("Edificios: %s" % str(s["buildings"]))
	lines.append("Bestiario: %s" % str(s["bestiary"]))
	lines.append("Objetivos hechos (%d): %s" % [len(s["quests"]), ", ".join(PackedStringArray(s["quests"]))])
	lines.append("Hitos:")
	for ev in s["log"]:
		if ev["kind"] in ["quest", "raid", "selva", "legend", "warn", "offline", "start"]:
			lines.append("  [%s] %s" % [_fmt(float(ev["t"])), ev["text"]])
	if not s["warnings"].is_empty():
		lines.append("Avisos:")
		for w in s["warnings"]:
			lines.append("  - %s" % w)
	if bool(s["all_quests"]):
		lines.append("Todos los objetivos se cumplieron.")
	return "\n".join(lines)


func _pace_notes(binge: Dictionary, casual: Dictionary) -> String:
	var lines: PackedStringArray = PackedStringArray()
	lines.append("\n== diagnóstico ==")
	var bq: Array = binge["quests"]
	var cq: Array = casual["quests"]
	if not ("centro2" in bq):
		lines.append("BLOQUEO: el centro 2 no se alcanza ni en una sesión seguida. El costo o el arranque de piedra está mal.")
	if "centro2" in bq:
		# find time
		var t2 := _time_of(binge, "centro2")
		lines.append("Centro 2 en sesión seguida: %s." % _fmt(t2))
		if t2 > 12.0 * 60.0:
			lines.append("Lento: centro 2 tarda más de 12 min de juego.")
	if int(binge["wins"]) == 0 and int(casual["wins"]) == 0:
		lines.append("Las incursiones no se resuelven en 3 días casuales ni en 90 min seguidos.")
	if not ("selva1" in cq) and not ("selva1" in bq):
		lines.append("La ceja de selva no se abre en estas partidas.")
	if bool(casual.get("yacumama", false)) or bool(binge.get("yacumama", false)):
		lines.append("La Yacumama aparece en estas partidas.")
	else:
		lines.append("La Yacumama no llegó a aparecer.")
	if bool(casual.get("chulla", false)) or bool(binge.get("chulla", false)):
		lines.append("El Chullachaqui aparece en estas partidas.")
	if bool(casual.get("supay", false)) or bool(binge.get("supay", false)):
		lines.append("El Supay sí se alcanza en al menos una partida simulada.")
	else:
		lines.append("El Supay no se alcanzó; el final queda lejos para un jugador casual de 3 días.")
	var early := ["anden1", "collect_comida", "vivienda1", "centro2"]
	var ok_early := true
	for id in early:
		if not (id in bq):
			ok_early = false
	if ok_early and _time_of(binge, "vivienda1") <= 180.0:
		lines.append("El arranque (andén, cosecha, vivienda) cabe en los primeros 3 minutos.")
	return "\n".join(lines)


func _time_of(s: Dictionary, quest_id: String) -> float:
	for ev in s["log"]:
		if ev["kind"] == "quest" and String(ev["text"]).ends_with(quest_id):
			return float(ev["t"])
	return 0.0
