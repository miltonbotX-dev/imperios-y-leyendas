extends CanvasLayer

@onready var world = get_parent().get_node("World")

var _res_labels: Dictionary = {}
var _pop_label: Label
var _build_buttons: Dictionary = {}
var _build_locks: Dictionary = {}
var _build_labels: Dictionary = {}
var _upgrade_btn: TextureButton
var _cancel_btn: TextureButton
var _reset_btn: BaseButton
var _mute_btn: TextureButton
var _cost_row: HBoxContainer
var _quest_title: Label
var _quest_desc: Label
var _quest_reward: Label
var _quest_panel: Panel
var _toast: Label
var _toast_tw: Tween
var _offline_panel: Panel
var _offline_body: Label
var _reset_armed := false
var _dim := Color(0.45, 0.45, 0.45, 0.9)
var _army_label: Label
var _bestiary_btn: TextureButton
var _settings_btn: TextureButton
var _settings_panel: Panel
var _set_music_btn: Button
var _set_sfx_btn: Button
var _train_btns: Dictionary = {}
var _ofrenda_btn: TextureButton
var _mission_btns: Dictionary = {}
var _build_wraps: Dictionary = {}
var _travel_btn: TextureButton
var _supay_btn: TextureButton
var _event_panel: Panel
var _event_title: Label
var _event_body: Label
var _event_art: TextureRect
var _event_a: Button
var _event_b: Button
var _event_kind := ""
var _raid_banner: Panel
var _raid_banner_lab: Label
var _raid_panel: Panel
var _raid_title: Label
var _raid_body: Label
var _raid_power: Label
var _raid_art: TextureRect
var _muqui_panel: Panel
var _bestiary_panel: Panel
var _bestiary_list: VBoxContainer


func _ready() -> void:
	layer = 20
	_build_ui()
	GameState.state_changed.connect(_refresh)
	GameState.hud_changed.connect(_refresh)
	GameState.quest_changed.connect(_refresh)
	GameState.toast_requested.connect(_show_toast)
	GameState.offline_report.connect(_show_offline)
	GameState.raid_updated.connect(_on_raid_updated)
	GameState.muqui_event.connect(_show_muqui)
	GameState.mission_changed.connect(_refresh)
	GameState.region_changed.connect(_refresh)
	GameState.world_event.connect(_show_world_event)
	world.selection_changed.connect(_refresh)
	_refresh()
	var pending: Dictionary = GameState.pending_offline
	if not pending.is_empty():
		_show_offline(pending)


func _build_ui() -> void:
	var top := Panel.new()
	top.name = "TopBar"
	top.anchor_left = 0
	top.anchor_right = 1
	top.anchor_top = 0
	top.anchor_bottom = 0
	top.offset_left = 16
	top.offset_top = 12
	top.offset_right = -16
	top.offset_bottom = 92
	top.mouse_filter = Control.MOUSE_FILTER_STOP
	top.add_theme_stylebox_override("panel", _panel_style())
	add_child(top)

	var top_row := HBoxContainer.new()
	top_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	top_row.offset_left = 12
	top_row.offset_right = -12
	top_row.add_theme_constant_override("separation", 18)
	top.add_child(top_row)

	for res in GameConfig.RESOURCE_ORDER:
		top_row.add_child(_chip("res://assets/ico_%s.png" % res, res))
	top_row.add_child(_vsep())
	top_row.add_child(_chip("res://assets/ico_poblacion.png", "poblacion"))
	top_row.add_child(_chip("res://assets/ico_guerrero.png", "defensa"))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(spacer)
	_bestiary_btn = _icon_button("res://assets/ico_bestiary.png", 64)
	_bestiary_btn.pressed.connect(_toggle_bestiary)
	top_row.add_child(_bestiary_btn)
	_travel_btn = _icon_button("res://assets/ico_selva.png", 64)
	_travel_btn.pressed.connect(_on_travel)
	top_row.add_child(_travel_btn)
	_mute_btn = _icon_button("res://assets/ico_sound_on.png", 64)
	_mute_btn.pressed.connect(_on_mute)
	top_row.add_child(_mute_btn)
	_settings_btn = _icon_button("res://assets/ico_settings.png", 64)
	_settings_btn.pressed.connect(_toggle_settings)
	top_row.add_child(_settings_btn)

	_quest_panel = Panel.new()
	_quest_panel.name = "QuestCard"
	_quest_panel.anchor_left = 0
	_quest_panel.anchor_right = 0
	_quest_panel.anchor_top = 0
	_quest_panel.anchor_bottom = 0
	_quest_panel.offset_left = 16
	_quest_panel.offset_top = 104
	_quest_panel.offset_right = 430
	_quest_panel.offset_bottom = 210
	_quest_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_quest_panel.add_theme_stylebox_override("panel", _panel_style())
	add_child(_quest_panel)

	var qrow := HBoxContainer.new()
	qrow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	qrow.offset_left = 8
	qrow.offset_right = -8
	qrow.offset_top = 6
	qrow.offset_bottom = -6
	qrow.add_theme_constant_override("separation", 8)
	_quest_panel.add_child(qrow)
	var qicon := TextureRect.new()
	qicon.texture = load("res://assets/ico_quest.png")
	qicon.custom_minimum_size = Vector2(48, 48)
	qicon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	qicon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	qicon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	qrow.add_child(qicon)
	var qcol := VBoxContainer.new()
	qcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	qrow.add_child(qcol)
	_quest_title = Label.new()
	_quest_title.add_theme_font_size_override("font_size", 17)
	_quest_title.add_theme_color_override("font_color", Color(0.96, 0.91, 0.8))
	_quest_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	qcol.add_child(_quest_title)
	_quest_desc = Label.new()
	_quest_desc.add_theme_font_size_override("font_size", 14)
	_quest_desc.add_theme_color_override("font_color", Color(0.85, 0.8, 0.7))
	_quest_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	qcol.add_child(_quest_desc)
	_quest_reward = Label.new()
	_quest_reward.add_theme_font_size_override("font_size", 13)
	_quest_reward.add_theme_color_override("font_color", Color(0.84, 0.66, 0.25))
	qcol.add_child(_quest_reward)

	_toast = Label.new()
	_toast.anchor_left = 0.5
	_toast.anchor_right = 0.5
	_toast.anchor_top = 0.5
	_toast.anchor_bottom = 0.5
	_toast.offset_left = -240
	_toast.offset_right = 240
	_toast.offset_top = 140
	_toast.offset_bottom = 180
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast.add_theme_font_size_override("font_size", 20)
	_toast.add_theme_color_override("font_color", Color(0.98, 0.93, 0.8))
	_toast.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.03, 0.9))
	_toast.add_theme_constant_override("outline_size", 6)
	_toast.modulate.a = 0.0
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toast)

	var bottom := Panel.new()
	bottom.name = "BottomBar"
	bottom.anchor_left = 0
	bottom.anchor_right = 1
	bottom.anchor_top = 1
	bottom.anchor_bottom = 1
	bottom.offset_left = 16
	bottom.offset_right = -16
	bottom.offset_top = -138
	bottom.offset_bottom = -12
	bottom.mouse_filter = Control.MOUSE_FILTER_STOP
	bottom.add_theme_stylebox_override("panel", _panel_style())
	add_child(bottom)

	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 10
	col.offset_right = -10
	col.offset_top = 6
	col.offset_bottom = -6
	col.add_theme_constant_override("separation", 2)
	bottom.add_child(col)

	_cost_row = HBoxContainer.new()
	_cost_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_cost_row.custom_minimum_size = Vector2(0, 26)
	col.add_child(_cost_row)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(row)
	var builds := row

	var types: Array = []
	for typ in GameConfig.BUILD_ORDER:
		types.append(typ)
	for typ in GameConfig.SELVA_BUILD_ORDER:
		if typ not in types:
			types.append(typ)
	for typ in types:
		var wrap := VBoxContainer.new()
		wrap.add_theme_constant_override("separation", 0)
		wrap.alignment = BoxContainer.ALIGNMENT_CENTER
		var holder := Control.new()
		holder.custom_minimum_size = Vector2(60, 60)
		var btn := _icon_button("res://assets/ico_%s.png" % typ, 60)
		btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		btn.pressed.connect(_on_build_pressed.bind(typ))
		holder.add_child(btn)
		var lock := TextureRect.new()
		lock.texture = load("res://assets/ico_lock.png")
		lock.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		lock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lock.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lock.visible = false
		holder.add_child(lock)
		wrap.add_child(holder)
		var lab := Label.new()
		lab.text = GameConfig.display_name(typ)
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lab.add_theme_font_size_override("font_size", 11)
		lab.add_theme_color_override("font_color", Color(0.92, 0.86, 0.74))
		wrap.add_child(lab)
		builds.add_child(wrap)
		_build_buttons[typ] = btn
		_build_locks[typ] = lock
		_build_labels[typ] = lab
		_build_wraps[typ] = wrap

	row.add_child(_vsep())
	for ukind in GameConfig.UNIT_ORDER:
		var ubtn := _icon_button("res://assets/ico_%s.png" % ukind, 60)
		ubtn.pressed.connect(_on_train.bind(ukind))
		ubtn.visible = false
		row.add_child(ubtn)
		_train_btns[ukind] = ubtn
	_ofrenda_btn = _icon_button("res://assets/ico_ofrenda.png", 60)
	_ofrenda_btn.pressed.connect(_on_ofrenda)
	_ofrenda_btn.visible = false
	row.add_child(_ofrenda_btn)
	var mission_icons := {
		"trueque_piedra": "res://assets/ico_piedra.png",
		"trueque_lana": "res://assets/ico_lana.png",
		"mensaje": "res://assets/ico_chaski.png",
	}
	for mid in GameConfig.MISSION_ORDER:
		var ipath := String(mission_icons.get(mid, "res://assets/ico_chaski.png"))
		var mbtn := _icon_button(ipath, 56)
		mbtn.pressed.connect(_on_mission.bind(mid))
		mbtn.tooltip_text = String(GameConfig.MISSIONS[mid]["title"])
		mbtn.visible = false
		row.add_child(mbtn)
		_mission_btns[mid] = mbtn
	_supay_btn = _icon_button("res://assets/ico_raid.png", 56)
	_supay_btn.pressed.connect(_on_supay)
	_supay_btn.visible = false
	_supay_btn.tooltip_text = "Socavón"
	row.add_child(_supay_btn)
	_upgrade_btn = _icon_button("res://assets/ico_upgrade.png", 64)
	_upgrade_btn.pressed.connect(_on_upgrade)
	row.add_child(_upgrade_btn)
	_cancel_btn = _icon_button("res://assets/ico_cancel.png", 56)
	_cancel_btn.pressed.connect(_on_cancel)
	row.add_child(_cancel_btn)

	_build_offline_panel()
	_build_raid_banner()
	_build_raid_panel()
	_build_muqui_panel()
	_build_bestiary_panel()
	_build_settings_panel()
	_build_event_panel()


func _build_offline_panel() -> void:
	_offline_panel = Panel.new()
	_offline_panel.name = "OfflinePanel"
	_offline_panel.visible = false
	_offline_panel.anchor_left = 0.5
	_offline_panel.anchor_right = 0.5
	_offline_panel.anchor_top = 0.5
	_offline_panel.anchor_bottom = 0.5
	_offline_panel.offset_left = -230
	_offline_panel.offset_right = 230
	_offline_panel.offset_top = -130
	_offline_panel.offset_bottom = 130
	_offline_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_offline_panel.add_theme_stylebox_override("panel", _panel_style())
	_offline_panel.z_index = 40
	add_child(_offline_panel)
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 18
	col.offset_right = -18
	col.offset_top = 14
	col.offset_bottom = -14
	col.add_theme_constant_override("separation", 10)
	_offline_panel.add_child(col)
	var title := Label.new()
	title.text = "Mientras no estabas"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.96, 0.91, 0.8))
	col.add_child(title)
	_offline_body = Label.new()
	_offline_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_offline_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_offline_body.add_theme_font_size_override("font_size", 16)
	_offline_body.add_theme_color_override("font_color", Color(0.9, 0.85, 0.75))
	_offline_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_offline_body)
	var ok := TextureButton.new()
	ok.texture_normal = load("res://assets/ico_check.png")
	ok.ignore_texture_size = true
	ok.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	ok.custom_minimum_size = Vector2(64, 64)
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ok.pressed.connect(func (): _offline_panel.visible = false)
	col.add_child(ok)


func _chip(tex_path: String, key: String) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var icon := TextureRect.new()
	icon.texture = load(tex_path)
	icon.custom_minimum_size = Vector2(44, 44)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(icon)
	var lab := Label.new()
	lab.add_theme_font_size_override("font_size", 20)
	lab.add_theme_color_override("font_color", Color(0.96, 0.91, 0.8))
	lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(lab)
	box.add_child(row)
	var cap := Label.new()
	cap.add_theme_font_size_override("font_size", 11)
	cap.add_theme_color_override("font_color", Color(0.8, 0.74, 0.62))
	if key == "poblacion":
		cap.text = "Pueblo"
	elif key == "defensa":
		cap.text = "Defensa"
	else:
		cap.text = GameConfig.display_name(key)
	box.add_child(cap)
	if key == "poblacion":
		_pop_label = lab
	elif key == "defensa":
		_army_label = lab
	else:
		_res_labels[key] = lab
	return box


func _icon_button(tex_path: String, size: int) -> TextureButton:
	var btn := TextureButton.new()
	var tex: Texture2D = load(tex_path)
	btn.texture_normal = tex
	btn.ignore_texture_size = true
	btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	btn.custom_minimum_size = Vector2(size, size)
	return btn


func _vsep() -> Control:
	var c := ColorRect.new()
	c.custom_minimum_size = Vector2(2, 40)
	c.color = Color(0.84, 0.66, 0.25, 0.45)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return c


func _panel_style() -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.11, 0.07, 0.04, 0.90)
	st.corner_radius_top_left = 14
	st.corner_radius_top_right = 14
	st.corner_radius_bottom_left = 14
	st.corner_radius_bottom_right = 14
	st.content_margin_left = 8
	st.content_margin_right = 8
	st.content_margin_top = 6
	st.content_margin_bottom = 6
	st.border_color = Color(0.84, 0.66, 0.25, 0.55)
	st.border_width_left = 2
	st.border_width_top = 2
	st.border_width_right = 2
	st.border_width_bottom = 2
	return st


func _refresh() -> void:
	var cap := GameState.storage_cap()
	for res in GameConfig.RESOURCE_ORDER:
		_res_labels[res].text = "%d/%d" % [GameState.amount(res), cap]
		if GameState.amount(res) >= cap:
			_res_labels[res].add_theme_color_override("font_color", Color(0.95, 0.62, 0.4))
		else:
			_res_labels[res].add_theme_color_override("font_color", Color(0.96, 0.91, 0.8))
	_pop_label.text = "%d/%d" % [GameState.workers_used(), GameState.population_cap()]
	if _army_label != null:
		_army_label.text = "%d/%d" % [GameState.unit_count(), GameState.unit_cap()]

	var allowed: Array = GameConfig.build_order_for(GameState.current_region)
	for typ in _build_buttons:
		if typ in _build_wraps:
			_build_wraps[typ].visible = typ in allowed
		var btn: TextureButton = _build_buttons[typ]
		var unlocked: bool = GameState.is_unlocked(typ)
		var already_unique := GameConfig.is_unique(typ) and GameState.count_type(typ, 1, false) >= 1
		_build_locks[typ].visible = (not unlocked) and not already_unique
		var ok: bool = unlocked and GameState.can_afford(GameConfig.cost_for(typ, 1)) and not already_unique
		var need := GameConfig.workers_for(typ, 1)
		if need > GameState.workers_free():
			ok = false
		btn.modulate = Color.WHITE if ok else _dim
		if world.build_type == typ:
			btn.self_modulate = Color(1.2, 1.1, 0.8)
		else:
			btn.self_modulate = Color.WHITE

	var sel: Vector2i = world.selected_cell
	var can_up := sel.x >= 0 and GameState.can_upgrade(sel)
	_upgrade_btn.visible = sel.x >= 0 and GameState.has_building(sel)
	_upgrade_btn.modulate = Color.WHITE if can_up else _dim
	_cancel_btn.visible = world.build_type != "" or sel.x >= 0
	var show_train := false
	var show_ofrenda := false
	if sel.x >= 0:
		var sb := GameState.building_at(sel)
		if not sb.is_empty() and not bool(sb.get("constructing", false)):
			show_train = sb["type"] == "kallanka"
			show_ofrenda = sb["type"] == "templo"
	for ukind in _train_btns:
		var ubtn: TextureButton = _train_btns[ukind]
		ubtn.visible = show_train
		if show_train:
			ubtn.modulate = Color.WHITE if GameState.train_reason(ukind) == "" else _dim
	if _ofrenda_btn != null:
		_ofrenda_btn.visible = show_ofrenda
		_ofrenda_btn.modulate = Color.WHITE if GameState.ofrenda_reason() == "" else _dim
	var show_mission := false
	if sel.x >= 0:
		var mb := GameState.building_at(sel)
		if not mb.is_empty() and not bool(mb.get("constructing", false)):
			show_mission = mb["type"] == "tambo"
	for mid in _mission_btns:
		var mbtn: TextureButton = _mission_btns[mid]
		mbtn.visible = show_mission
		if show_mission:
			mbtn.modulate = Color.WHITE if GameState.mission_reason(mid) == "" else _dim
	if sel.x >= 0:
		var cb := GameState.building_at(sel)
		if not cb.is_empty() and cb["type"] == "camino":
			_upgrade_btn.visible = false
	if _supay_btn != null:
		var show_supay := false
		if sel.x >= 0:
			var sb2 := GameState.building_at(sel)
			if not sb2.is_empty() and sb2["type"] == "cantera":
				show_supay = GameState.can_meet_supay()
		_supay_btn.visible = show_supay
	_refresh_travel()
	_fill_cost_row()
	_refresh_quest()
	_refresh_mute()
	_refresh_raid_banner()


func _refresh_quest() -> void:
	if GameState.all_quests_done():
		_quest_title.text = "El ayllu crece"
		_quest_desc.text = "Sigue construyendo y mejorando tu pueblo."
		_quest_reward.text = ""
		return
	var q: Dictionary = GameState.current_quest()
	if q.is_empty():
		_quest_panel.visible = false
		return
	_quest_panel.visible = true
	_quest_title.text = String(q["title"])
	_quest_desc.text = String(q["desc"])
	var bits: Array = []
	var reward: Dictionary = q.get("reward", {})
	for k in GameConfig.RESOURCE_ORDER:
		if int(reward.get(k, 0)) > 0:
			bits.append("+%d %s" % [int(reward[k]), GameConfig.display_name(k)])
	_quest_reward.text = "Premio: " + ", ".join(bits) if bits.size() > 0 else ""


func _fill_cost_row() -> void:
	for c in _cost_row.get_children():
		c.queue_free()
	var cost := {}
	var hint := ""
	if world.build_type != "":
		if not GameState.is_unlocked(world.build_type):
			hint = GameState.unlock_hint(world.build_type)
		else:
			cost = GameConfig.cost_for(world.build_type, 1)
	elif world.selected_cell.x >= 0:
		var b := GameState.building_at(world.selected_cell)
		if not b.is_empty():
			if bool(b.get("constructing", false)):
				hint = "En obra"
			elif b["type"] == "kallanka" and GameState.is_training():
				hint = "Adiestrando %s" % GameConfig.display_name(GameState.training_type)
			elif b["type"] == "templo" and GameState.ofrenda_calm > 0.0:
				hint = "Ofrenda activa"
			elif b["type"] == "tambo" and GameState.mission_active():
				var m: Dictionary = GameState.current_mission()
				hint = "Chaski en ruta (%ds)" % int(ceili(float(m.get("left", 0.0))))
			elif b["type"] == "camino":
				hint = "Conecta el ayllu al centro"
			elif b["type"] != "camino" and GameState.cell_on_road(b["cell"]) and String(GameConfig.BUILDINGS[b["type"]]["produces"]) != "":
				hint = "En el camino: cosecha más rápida"
			elif int(b["level"]) < GameConfig.max_level(b["type"]):
				cost = GameConfig.cost_for(b["type"], int(b["level"]) + 1)
				if not GameState.can_upgrade(world.selected_cell):
					var r := GameState.upgrade_reason(world.selected_cell)
					if r != "Faltan recursos":
						hint = r
	var is_upgrade: bool = world.build_type == "" and world.selected_cell.x >= 0 and not cost.is_empty()
	if hint != "":
		var lab := Label.new()
		lab.text = hint
		lab.add_theme_font_size_override("font_size", 14)
		lab.add_theme_color_override("font_color", Color(0.95, 0.8, 0.5))
		_cost_row.add_child(lab)
		return
	if is_upgrade:
		var pre := Label.new()
		pre.text = "Mejora"
		pre.add_theme_font_size_override("font_size", 14)
		pre.add_theme_color_override("font_color", Color(0.92, 0.86, 0.74))
		_cost_row.add_child(pre)
	for res in GameConfig.RESOURCE_ORDER:
		if int(cost.get(res, 0)) <= 0:
			continue
		var icon := TextureRect.new()
		icon.texture = load("res://assets/ico_%s.png" % res)
		icon.custom_minimum_size = Vector2(24, 24)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_cost_row.add_child(icon)
		var lab := Label.new()
		lab.text = str(int(cost[res]))
		lab.add_theme_font_size_override("font_size", 16)
		var enough: bool = GameState.amount(res) >= int(cost[res])
		lab.add_theme_color_override("font_color", Color(0.96, 0.91, 0.8) if enough else Color(0.9, 0.45, 0.35))
		_cost_row.add_child(lab)


func _show_toast(text: String) -> void:
	_toast.text = text
	_toast.modulate.a = 1.0
	if _toast_tw != null:
		_toast_tw.kill()
	_toast_tw = create_tween()
	_toast_tw.tween_interval(1.4)
	_toast_tw.tween_property(_toast, "modulate:a", 0.0, 0.4)


func _show_offline(report: Dictionary) -> void:
	var secs := int(report.get("seconds", 0))
	var mins := secs / 60
	var lines: PackedStringArray = []
	if mins >= 60:
		lines.append("Pasaron %d h %d min." % [mins / 60, mins % 60])
	else:
		lines.append("Pasaron %d min." % maxi(mins, 1))
	if bool(report.get("capped", false)):
		lines.append("La cosecha se detuvo a las 4 horas.")
	var any := false
	var gains: Dictionary = report.get("gains", {})
	for k in GameConfig.RESOURCE_ORDER:
		var n := int(gains.get(k, 0))
		if n > 0:
			lines.append("+%d %s" % [n, GameConfig.display_name(k)])
			any = true
	if not any:
		lines.append("No había espacio o nada listo para recoger.")
	_offline_body.text = "\n".join(lines)
	_offline_panel.visible = true
	GameState.consume_offline_report()


func _on_build_pressed(typ: String) -> void:
	AudioManager.play("ui")
	if not GameState.is_unlocked(typ):
		GameState.toast_requested.emit(GameState.unlock_hint(typ))
		return
	world.set_build_mode(typ)
	_refresh()


func _on_upgrade() -> void:
	AudioManager.play("ui")
	if world.selected_cell.x >= 0:
		GameState.upgrade(world.selected_cell)
		_refresh()


func _on_cancel() -> void:
	AudioManager.play("ui")
	world.clear_modes()
	_refresh()


func _on_reset() -> void:
	AudioManager.play("ui")
	if not _reset_armed:
		_reset_armed = true
		_reset_btn.modulate = Color(1.4, 0.6, 0.4)
		_show_toast("Toca de nuevo para empezar de cero")
		get_tree().create_timer(2.0).timeout.connect(func ():
			_reset_armed = false
			_reset_btn.modulate = Color.WHITE
		)
		return
	_reset_armed = false
	_reset_btn.modulate = Color.WHITE
	GameState.reset_game()
	world.clear_modes()
	_refresh()


func _refresh_mute() -> void:
	if _mute_btn == null:
		return
	var silent := AudioManager.muted or (AudioManager.music_muted and AudioManager.sfx_muted)
	var path := "res://assets/ico_sound_off.png" if silent else "res://assets/ico_sound_on.png"
	_mute_btn.texture_normal = load(path)


func _on_mute() -> void:
	AudioManager.toggle_mute()
	_refresh_mute()


func _text_button(text: String, w: int = 160) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(w, 44)
	btn.add_theme_font_size_override("font_size", 16)
	btn.add_theme_color_override("font_color", Color(0.96, 0.91, 0.8))
	btn.add_theme_color_override("font_hover_color", Color(1, 0.95, 0.8))
	btn.add_theme_color_override("font_pressed_color", Color(0.84, 0.66, 0.25))
	btn.add_theme_stylebox_override("normal", _btn_style(Color(0.22, 0.14, 0.08, 0.96)))
	btn.add_theme_stylebox_override("hover", _btn_style(Color(0.32, 0.22, 0.12, 0.98)))
	btn.add_theme_stylebox_override("pressed", _btn_style(Color(0.18, 0.11, 0.06, 0.98)))
	return btn


func _btn_style(fill: Color) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = fill
	st.border_color = Color(0.84, 0.66, 0.25, 0.9)
	st.border_width_left = 2
	st.border_width_top = 2
	st.border_width_right = 2
	st.border_width_bottom = 2
	st.corner_radius_top_left = 10
	st.corner_radius_top_right = 10
	st.corner_radius_bottom_left = 10
	st.corner_radius_bottom_right = 10
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 6
	st.content_margin_bottom = 6
	return st


func _build_raid_banner() -> void:
	_raid_banner = Panel.new()
	_raid_banner.name = "RaidBanner"
	_raid_banner.visible = false
	_raid_banner.anchor_left = 0.5
	_raid_banner.anchor_right = 0.5
	_raid_banner.anchor_top = 0
	_raid_banner.anchor_bottom = 0
	_raid_banner.offset_left = -200
	_raid_banner.offset_right = 200
	_raid_banner.offset_top = 104
	_raid_banner.offset_bottom = 154
	_raid_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_raid_banner.add_theme_stylebox_override("panel", _panel_style())
	add_child(_raid_banner)
	_raid_banner_lab = Label.new()
	_raid_banner_lab.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_raid_banner_lab.offset_left = 8
	_raid_banner_lab.offset_right = -8
	_raid_banner_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_raid_banner_lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_raid_banner_lab.add_theme_font_size_override("font_size", 16)
	_raid_banner_lab.add_theme_color_override("font_color", Color(0.96, 0.82, 0.55))
	_raid_banner.add_child(_raid_banner_lab)


func _build_raid_panel() -> void:
	_raid_panel = Panel.new()
	_raid_panel.name = "RaidPanel"
	_raid_panel.visible = false
	_raid_panel.anchor_left = 1.0
	_raid_panel.anchor_right = 1.0
	_raid_panel.anchor_top = 0.0
	_raid_panel.anchor_bottom = 0.0
	_raid_panel.offset_left = -430
	_raid_panel.offset_right = -16
	_raid_panel.offset_top = 104
	_raid_panel.offset_bottom = 340
	_raid_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_raid_panel.add_theme_stylebox_override("panel", _panel_style())
	_raid_panel.z_index = 45
	add_child(_raid_panel)
	var col := _modal_col(_raid_panel)
	_raid_title = Label.new()
	_raid_title.add_theme_font_size_override("font_size", 22)
	_raid_title.add_theme_color_override("font_color", Color(0.96, 0.91, 0.8))
	_raid_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_raid_title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	col.add_child(row)
	_raid_art = TextureRect.new()
	_raid_art.custom_minimum_size = Vector2(88, 88)
	_raid_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_raid_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(_raid_art)
	var rcol := VBoxContainer.new()
	rcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(rcol)
	_raid_body = Label.new()
	_raid_body.add_theme_font_size_override("font_size", 13)
	_raid_body.max_lines_visible = 3
	_raid_body.add_theme_color_override("font_color", Color(0.88, 0.82, 0.7))
	_raid_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rcol.add_child(_raid_body)
	_raid_power = Label.new()
	_raid_power.add_theme_font_size_override("font_size", 18)
	_raid_power.add_theme_color_override("font_color", Color(0.84, 0.66, 0.25))
	rcol.add_child(_raid_power)
	var defend := _text_button("Defender", 200)
	defend.pressed.connect(_on_defend)
	rcol.add_child(defend)


func _build_muqui_panel() -> void:
	_muqui_panel = _modal_panel("MuquiPanel", 520, 320)
	var col := _modal_col(_muqui_panel)
	var title := Label.new()
	title.text = "El Muqui en la cantera"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.96, 0.91, 0.8))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	col.add_child(row)
	var art := TextureRect.new()
	art.texture = load("res://assets/leg_muqui.png")
	art.custom_minimum_size = Vector2(140, 150)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(art)
	var body := Label.new()
	body.text = "Pide respeto a cambio de mineral. Puedes honrar el pacto con 8 de comida, o seguir extrayendo y asumir el riesgo."
	body.add_theme_font_size_override("font_size", 15)
	body.add_theme_color_override("font_color", Color(0.88, 0.82, 0.7))
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(body)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 16)
	col.add_child(actions)
	var honor := _text_button("Honrar el pacto", 200)
	honor.pressed.connect(_on_muqui_honor)
	actions.add_child(honor)
	var refuse := _text_button("Seguir extrayendo", 200)
	refuse.pressed.connect(_on_muqui_refuse)
	actions.add_child(refuse)


func _build_bestiary_panel() -> void:
	_bestiary_panel = _modal_panel("BestiaryPanel", 560, 400)
	var col := _modal_col(_bestiary_panel)
	var title := Label.new()
	title.text = "Bestiario de la ladera"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.96, 0.91, 0.8))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	var hint := Label.new()
	hint.text = "Relatos inspirados en leyendas del Perú, tratados con respeto, en un imperio de ficción."
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color(0.8, 0.74, 0.62))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(hint)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	_bestiary_list = VBoxContainer.new()
	_bestiary_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bestiary_list.add_theme_constant_override("separation", 10)
	scroll.add_child(_bestiary_list)
	var close := _text_button("Cerrar", 140)
	close.pressed.connect(func ():
		AudioManager.play("ui")
		_bestiary_panel.visible = false
	)
	col.add_child(close)


func _modal_panel(pname: String, w: int, h: int) -> Panel:
	var panel := Panel.new()
	panel.name = pname
	panel.visible = false
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -w / 2
	panel.offset_right = w / 2
	panel.offset_top = -h / 2
	panel.offset_bottom = h / 2
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_theme_stylebox_override("panel", _panel_style())
	panel.z_index = 50
	add_child(panel)
	return panel


func _modal_col(panel: Panel) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 16
	col.offset_right = -16
	col.offset_top = 12
	col.offset_bottom = -12
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)
	return col


func _refresh_raid_banner() -> void:
	if _raid_banner == null:
		return
	if GameState.raid_phase == "warning":
		_raid_banner.visible = true
		_raid_banner_lab.text = "Se acerca un %s  (%ds)" % [
			GameConfig.display_name(GameState.raid_kind),
			int(ceili(GameState.raid_timer)),
		]
	else:
		_raid_banner.visible = false


func _on_raid_updated() -> void:
	_refresh_raid_banner()
	if GameState.raid_phase == "battle":
		_show_raid()
	else:
		if _raid_panel != null:
			_raid_panel.visible = false
	_refresh()


func _show_raid() -> void:
	if _raid_panel == null:
		return
	var kind := GameState.raid_kind
	_raid_title.text = "Incursión: %s" % GameConfig.display_name(kind)
	var entry: Dictionary = GameConfig.LEGENDS.get(kind, {})
	_raid_body.text = String(entry.get("lore", "Una presencia se acerca a la ladera."))
	var path := "res://assets/leg_%s.png" % kind
	if ResourceLoader.exists(path):
		_raid_art.texture = load(path)
	_refresh_raid_power()
	_raid_panel.visible = true


func _refresh_raid_power() -> void:
	if _raid_power == null:
		return
	_raid_power.text = "Tu fuerza %d    Ellos %d    Toques %d/%d" % [
		GameState.defense_power(),
		GameState.raid_power,
		GameState.raid_taps,
		GameConfig.RAID_TAP_MAX,
	]


func _on_defend() -> void:
	AudioManager.play("ui")
	GameState.tap_defend()
	_refresh_raid_power()


func _show_muqui() -> void:
	if _muqui_panel != null:
		_muqui_panel.visible = true


func _on_muqui_honor() -> void:
	AudioManager.play("ui")
	GameState.muqui_honor()
	_muqui_panel.visible = false
	_refresh()


func _on_muqui_refuse() -> void:
	AudioManager.play("ui")
	GameState.muqui_refuse()
	_muqui_panel.visible = false
	_refresh()


func _toggle_bestiary() -> void:
	AudioManager.play("ui")
	if _bestiary_panel.visible:
		_bestiary_panel.visible = false
		return
	_fill_bestiary()
	_bestiary_panel.visible = true


func open_bestiary() -> void:
	_fill_bestiary()
	_bestiary_panel.visible = true


func hide_legend_modals() -> void:
	if _raid_panel:
		_raid_panel.visible = false
	if _muqui_panel:
		_muqui_panel.visible = false
	if _bestiary_panel:
		_bestiary_panel.visible = false
	if _raid_banner:
		_raid_banner.visible = false
	if _settings_panel:
		_settings_panel.visible = false
	if _event_panel:
		_event_panel.visible = false


func _fill_bestiary() -> void:
	for c in _bestiary_list.get_children():
		c.queue_free()
	for id in GameConfig.LEGEND_ORDER:
		var entry: Dictionary = GameConfig.LEGENDS[id]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var art := TextureRect.new()
		art.custom_minimum_size = Vector2(72, 72)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var path := "res://assets/leg_%s.png" % id
		if ResourceLoader.exists(path):
			art.texture = load(path)
		var unlocked := GameState.is_legend_unlocked(id)
		art.modulate = Color.WHITE if unlocked else Color(0.15, 0.12, 0.1, 1)
		row.add_child(art)
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var tlab := Label.new()
		tlab.text = String(entry["title"]) if unlocked else "Sin revelar"
		tlab.add_theme_font_size_override("font_size", 16)
		tlab.add_theme_color_override("font_color", Color(0.96, 0.91, 0.8))
		col.add_child(tlab)
		var blab := Label.new()
		blab.text = String(entry["lore"]) if unlocked else "Aún no se ha encontrado en la ladera."
		blab.add_theme_font_size_override("font_size", 13)
		blab.add_theme_color_override("font_color", Color(0.85, 0.8, 0.7))
		blab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(blab)
		row.add_child(col)
		_bestiary_list.add_child(row)


func _on_train(kind: String) -> void:
	AudioManager.play("ui")
	GameState.train(kind)
	_refresh()


func _on_ofrenda() -> void:
	AudioManager.play("ui")
	GameState.ofrenda()
	_refresh()


func _build_settings_panel() -> void:
	_settings_panel = _modal_panel("SettingsPanel", 460, 360)
	var col := _modal_col(_settings_panel)
	var title := Label.new()
	title.text = "Ajustes"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.96, 0.91, 0.8))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	var ver := Label.new()
	ver.text = "%s  v%s" % [GameConfig.GAME_NAME, GameConfig.GAME_VERSION]
	ver.add_theme_font_size_override("font_size", 14)
	ver.add_theme_color_override("font_color", Color(0.8, 0.74, 0.62))
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(ver)
	_set_music_btn = _text_button("Música", 280)
	_set_music_btn.pressed.connect(func ():
		AudioManager.set_music_muted(AudioManager.music_on())
		_refresh_settings_buttons()
		_refresh_mute()
		AudioManager.play("ui")
	)
	col.add_child(_set_music_btn)
	_set_sfx_btn = _text_button("Efectos", 280)
	_set_sfx_btn.pressed.connect(func ():
		AudioManager.set_sfx_muted(AudioManager.sfx_on())
		_refresh_settings_buttons()
		_refresh_mute()
		if AudioManager.sfx_on():
			AudioManager.play("ui")
	)
	col.add_child(_set_sfx_btn)
	_reset_btn = _text_button("Empezar de cero", 280)
	_reset_btn.pressed.connect(_on_reset)
	col.add_child(_reset_btn)
	var cred := Label.new()
	cred.text = "Arte y música originales o de dominio público."
	cred.add_theme_font_size_override("font_size", 13)
	cred.add_theme_color_override("font_color", Color(0.8, 0.74, 0.62))
	cred.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cred.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(cred)
	var close := _text_button("Cerrar", 160)
	close.pressed.connect(func ():
		AudioManager.play("ui")
		_settings_panel.visible = false
	)
	col.add_child(close)
	_refresh_settings_buttons()


func _refresh_settings_buttons() -> void:
	if _set_music_btn:
		_set_music_btn.text = "Música: %s" % ("encendida" if AudioManager.music_on() else "apagada")
	if _set_sfx_btn:
		_set_sfx_btn.text = "Efectos: %s" % ("encendidos" if AudioManager.sfx_on() else "apagados")


func _toggle_settings() -> void:
	AudioManager.play("ui")
	_refresh_settings_buttons()
	_settings_panel.visible = not _settings_panel.visible


func open_settings() -> void:
	_refresh_settings_buttons()
	_settings_panel.visible = true


func _on_mission(mid: String) -> void:
	AudioManager.play("ui")
	GameState.start_mission(mid)
	_refresh()


func _refresh_travel() -> void:
	if _travel_btn == null:
		return
	_travel_btn.visible = true
	_travel_btn.modulate = Color.WHITE if GameState.selva_unlocked or GameState.current_region == "selva" else _dim
	var path := "res://assets/ico_sierra.png" if GameState.current_region == "selva" else "res://assets/ico_selva.png"
	if ResourceLoader.exists(path):
		_travel_btn.texture_normal = load(path)


func _on_travel() -> void:
	AudioManager.play("ui")
	GameState.toggle_region()
	_refresh()


func _on_supay() -> void:
	AudioManager.play("ui")
	_show_world_event("supay")


func _build_event_panel() -> void:
	_event_panel = _modal_panel("WorldEventPanel", 540, 340)
	var col := _modal_col(_event_panel)
	_event_title = Label.new()
	_event_title.add_theme_font_size_override("font_size", 22)
	_event_title.add_theme_color_override("font_color", Color(0.96, 0.91, 0.8))
	_event_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_event_title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	col.add_child(row)
	_event_art = TextureRect.new()
	_event_art.custom_minimum_size = Vector2(150, 150)
	_event_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_event_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(_event_art)
	_event_body = Label.new()
	_event_body.add_theme_font_size_override("font_size", 15)
	_event_body.add_theme_color_override("font_color", Color(0.88, 0.82, 0.7))
	_event_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_event_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_event_body)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 14)
	col.add_child(actions)
	_event_a = _text_button("A", 220)
	_event_a.pressed.connect(_on_event_a)
	actions.add_child(_event_a)
	_event_b = _text_button("B", 220)
	_event_b.pressed.connect(_on_event_b)
	actions.add_child(_event_b)


func _show_world_event(kind: String) -> void:
	_event_kind = kind
	var art := "res://assets/leg_%s.png" % kind
	if ResourceLoader.exists(art):
		_event_art.texture = load(art)
	if kind == "yacumama":
		_event_title.text = "La Yacumama en el río"
		_event_body.text = "La madre del agua se asoma en la orilla. Puedes honrarla con 6 de comida, o seguir pescando y asumir que el río crezca."
		_event_a.text = "Honrar el río"
		_event_b.text = "Seguir pescando"
	elif kind == "chullachaqui":
		_event_title.text = "El Chullachaqui"
		_event_body.text = "Alguien conocido te llama entre los árboles, pero sus pies no coinciden. Puedes quedarte en el camino o seguir la voz."
		_event_a.text = "Quedarse en el camino"
		_event_b.text = "Seguir la voz"
	elif kind == "supay":
		_event_title.text = "El mundo de adentro"
		_event_body.text = "En el socavón se siente un señor del adentro, no un diablo de cuento. Puedes ofrecer un pacto (12 piedra y 8 comida) o bajar a la prueba."
		_event_a.text = "Honrar el pacto"
		_event_b.text = "Descender"
	else:
		return
	_event_panel.visible = true


func _on_event_a() -> void:
	AudioManager.play("ui")
	if _event_kind == "yacumama":
		GameState.yacumama_honor()
	elif _event_kind == "chullachaqui":
		GameState.chulla_stay()
	elif _event_kind == "supay":
		GameState.begin_supay_pact()
	_event_panel.visible = false
	_refresh()


func _on_event_b() -> void:
	AudioManager.play("ui")
	if _event_kind == "yacumama":
		GameState.yacumama_refuse()
	elif _event_kind == "chullachaqui":
		GameState.chulla_follow()
	elif _event_kind == "supay":
		_event_panel.visible = false
		GameState.begin_supay_fight()
		_refresh()
		return
	_event_panel.visible = false
	_refresh()
