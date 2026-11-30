extends CanvasLayer

@onready var world = get_parent().get_node("World")

var _res_labels: Dictionary = {}
var _pop_label: Label
var _build_buttons: Dictionary = {}
var _build_locks: Dictionary = {}
var _build_labels: Dictionary = {}
var _upgrade_btn: TextureButton
var _cancel_btn: TextureButton
var _reset_btn: TextureButton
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


func _ready() -> void:
	layer = 20
	_build_ui()
	GameState.state_changed.connect(_refresh)
	GameState.hud_changed.connect(_refresh)
	GameState.quest_changed.connect(_refresh)
	GameState.toast_requested.connect(_show_toast)
	GameState.offline_report.connect(_show_offline)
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
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(spacer)
	_mute_btn = _icon_button("res://assets/ico_sound_on.png", 64)
	_mute_btn.pressed.connect(_on_mute)
	top_row.add_child(_mute_btn)
	_reset_btn = _icon_button("res://assets/ico_reset.png", 64)
	_reset_btn.pressed.connect(_on_reset)
	top_row.add_child(_reset_btn)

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
	row.add_theme_constant_override("separation", 10)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(row)

	for typ in GameConfig.BUILD_ORDER:
		var wrap := VBoxContainer.new()
		wrap.add_theme_constant_override("separation", 0)
		wrap.alignment = BoxContainer.ALIGNMENT_CENTER
		var holder := Control.new()
		holder.custom_minimum_size = Vector2(72, 72)
		var btn := _icon_button("res://assets/ico_%s.png" % typ, 72)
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
		row.add_child(wrap)
		_build_buttons[typ] = btn
		_build_locks[typ] = lock
		_build_labels[typ] = lab

	row.add_child(_vsep())
	_upgrade_btn = _icon_button("res://assets/ico_upgrade.png", 72)
	_upgrade_btn.pressed.connect(_on_upgrade)
	row.add_child(_upgrade_btn)
	_cancel_btn = _icon_button("res://assets/ico_cancel.png", 64)
	_cancel_btn.pressed.connect(_on_cancel)
	row.add_child(_cancel_btn)

	_build_offline_panel()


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
	cap.text = "Pueblo" if key == "poblacion" else GameConfig.display_name(key)
	box.add_child(cap)
	if key == "poblacion":
		_pop_label = lab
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
	st.bg_color = Color(0.12, 0.08, 0.05, 0.82)
	st.corner_radius_top_left = 14
	st.corner_radius_top_right = 14
	st.corner_radius_bottom_left = 14
	st.corner_radius_bottom_right = 14
	st.content_margin_left = 8
	st.content_margin_right = 8
	st.content_margin_top = 6
	st.content_margin_bottom = 6
	st.border_color = Color(0.84, 0.66, 0.25, 0.55)
	st.border_width_left = 1
	st.border_width_top = 1
	st.border_width_right = 1
	st.border_width_bottom = 1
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

	for typ in _build_buttons:
		var btn: TextureButton = _build_buttons[typ]
		var unlocked: bool = GameState.is_unlocked(typ)
		_build_locks[typ].visible = not unlocked
		var ok: bool = unlocked and GameState.can_afford(GameConfig.cost_for(typ, 1))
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
	_fill_cost_row()
	_refresh_quest()
	_refresh_mute()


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
			elif int(b["level"]) < GameConfig.max_level(b["type"]):
				cost = GameConfig.cost_for(b["type"], int(b["level"]) + 1)
				if not GameState.can_upgrade(world.selected_cell):
					var r := GameState.upgrade_reason(world.selected_cell)
					if r != "Faltan recursos":
						hint = r
	if hint != "":
		var lab := Label.new()
		lab.text = hint
		lab.add_theme_font_size_override("font_size", 14)
		lab.add_theme_color_override("font_color", Color(0.95, 0.8, 0.5))
		_cost_row.add_child(lab)
		return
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
	var path := "res://assets/ico_sound_off.png" if AudioManager.muted else "res://assets/ico_sound_on.png"
	_mute_btn.texture_normal = load(path)


func _on_mute() -> void:
	AudioManager.toggle_mute()
	_refresh_mute()
