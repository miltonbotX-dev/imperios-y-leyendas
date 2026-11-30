extends CanvasLayer

@onready var world = get_parent().get_node("World")

var _res_labels: Dictionary = {}
var _pop_label: Label
var _build_buttons: Dictionary = {}
var _upgrade_btn: TextureButton
var _cancel_btn: TextureButton
var _reset_btn: TextureButton
var _cost_row: HBoxContainer
var _reset_armed := false
var _dim := Color(0.45, 0.45, 0.45, 0.9)


func _ready() -> void:
	layer = 20
	_build_ui()
	GameState.state_changed.connect(_refresh)
	world.selection_changed.connect(_refresh)
	_refresh()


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
	var pop_chip := _chip("res://assets/ico_poblacion.png", "poblacion")
	top_row.add_child(pop_chip)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(spacer)
	_reset_btn = _icon_button("res://assets/ico_reset.png", 64)
	_reset_btn.pressed.connect(_on_reset)
	top_row.add_child(_reset_btn)

	var bottom := Panel.new()
	bottom.name = "BottomBar"
	bottom.anchor_left = 0
	bottom.anchor_right = 1
	bottom.anchor_top = 1
	bottom.anchor_bottom = 1
	bottom.offset_left = 16
	bottom.offset_right = -16
	bottom.offset_top = -118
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
	col.add_theme_constant_override("separation", 4)
	bottom.add_child(col)

	_cost_row = HBoxContainer.new()
	_cost_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_cost_row.custom_minimum_size = Vector2(0, 28)
	col.add_child(_cost_row)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(row)

	for typ in GameConfig.BUILD_ORDER:
		var btn := _icon_button("res://assets/ico_%s.png" % typ, 72)
		btn.pressed.connect(_on_build_pressed.bind(typ))
		row.add_child(btn)
		_build_buttons[typ] = btn

	row.add_child(_vsep())
	_upgrade_btn = _icon_button("res://assets/ico_upgrade.png", 72)
	_upgrade_btn.pressed.connect(_on_upgrade)
	row.add_child(_upgrade_btn)
	_cancel_btn = _icon_button("res://assets/ico_cancel.png", 64)
	_cancel_btn.pressed.connect(_on_cancel)
	row.add_child(_cancel_btn)


func _chip(tex_path: String, key: String) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	var icon := TextureRect.new()
	icon.texture = load(tex_path)
	icon.custom_minimum_size = Vector2(52, 52)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	box.add_child(icon)
	var lab := Label.new()
	lab.add_theme_font_size_override("font_size", 22)
	lab.add_theme_color_override("font_color", Color(0.96, 0.91, 0.8))
	lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	box.add_child(lab)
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
	_pop_label.text = "%d/%d" % [GameState.workers_used(), GameState.population_cap()]

	for typ in _build_buttons:
		var btn: TextureButton = _build_buttons[typ]
		var ok: bool = GameState.can_afford(GameConfig.cost_for(typ, 1))
		var need := GameConfig.workers_for(typ, 1)
		if need > GameState.workers_free():
			ok = false
		btn.modulate = Color.WHITE if ok else _dim
		btn.self_modulate = Color(1.2, 1.1, 0.8) if world.build_type == typ else Color.WHITE

	var sel: Vector2i = world.selected_cell
	var can_up := sel.x >= 0 and GameState.can_upgrade(sel)
	_upgrade_btn.visible = sel.x >= 0 and GameState.has_building(sel)
	_upgrade_btn.modulate = Color.WHITE if can_up else _dim
	_cancel_btn.visible = world.build_type != "" or sel.x >= 0

	_fill_cost_row()


func _fill_cost_row() -> void:
	for c in _cost_row.get_children():
		c.queue_free()
	var cost := {}
	if world.build_type != "":
		cost = GameConfig.cost_for(world.build_type, 1)
	elif world.selected_cell.x >= 0:
		var b := GameState.building_at(world.selected_cell)
		if not b.is_empty() and int(b["level"]) < 3:
			cost = GameConfig.cost_for(b["type"], int(b["level"]) + 1)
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


func _on_build_pressed(typ: String) -> void:
	world.set_build_mode(typ)
	_refresh()


func _on_upgrade() -> void:
	if world.selected_cell.x >= 0:
		GameState.upgrade(world.selected_cell)
		_refresh()


func _on_cancel() -> void:
	world.clear_modes()
	_refresh()


func _on_reset() -> void:
	if not _reset_armed:
		_reset_armed = true
		_reset_btn.modulate = Color(1.4, 0.6, 0.4)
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
