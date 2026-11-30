extends Node2D

var cell: Vector2i
var type: String
var level: int

var _sprite: Sprite2D
var _bubble: Sprite2D
var _bar_bg: ColorRect
var _bar_fg: ColorRect
var _status: Label
var _pips: Node2D
var _bubble_tween: Tween


func setup(data: Dictionary) -> void:
	cell = data["cell"]
	type = data["type"]
	level = int(data["level"])
	z_as_relative = true
	_sprite = Sprite2D.new()
	_sprite.centered = true
	add_child(_sprite)
	_refresh_sprite(data)
	_bubble = Sprite2D.new()
	var produces: String = String(GameConfig.BUILDINGS[type]["produces"])
	if produces != "":
		_bubble.texture = load("res://assets/bubble_%s.png" % produces)
	_bubble.position = Vector2(0, -150)
	_bubble.visible = false
	_bubble.z_index = 20
	add_child(_bubble)
	_pips = Node2D.new()
	add_child(_pips)
	_rebuild_pips(level)
	_bar_bg = ColorRect.new()
	_bar_bg.size = Vector2(54, 7)
	_bar_bg.position = Vector2(-27, 6)
	_bar_bg.color = Color(0.12, 0.08, 0.05, 0.85)
	add_child(_bar_bg)
	_bar_fg = ColorRect.new()
	_bar_fg.size = Vector2(1, 5)
	_bar_fg.position = Vector2(-26, 7)
	_bar_fg.color = Color(0.84, 0.66, 0.25)
	add_child(_bar_fg)
	_status = Label.new()
	_status.position = Vector2(-40, 14)
	_status.custom_minimum_size = Vector2(80, 16)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.add_theme_font_size_override("font_size", 11)
	_status.add_theme_color_override("font_color", Color(0.96, 0.91, 0.8))
	add_child(_status)
	_sync(data)


func _rebuild_pips(lv: int) -> void:
	for c in _pips.get_children():
		c.queue_free()
	var n := mini(lv, 5)
	for i in n:
		var pip := ColorRect.new()
		pip.size = Vector2(7, 7)
		pip.color = Color(0.84, 0.66, 0.25)
		pip.position = Vector2(-12 + i * 9, -10)
		_pips.add_child(pip)


func _refresh_sprite(data: Dictionary) -> void:
	var show_lv: int = int(data["level"])
	var path := "res://assets/bld_%s_%d.png" % [type, show_lv]
	if ResourceLoader.exists(path):
		_sprite.texture = load(path)
		var h := float(_sprite.texture.get_height())
		if type == "camino":
			_sprite.offset = Vector2(0, 0)
		else:
			_sprite.offset = Vector2(0, -h * 0.5 + 22.0)
			_bubble_height(h)
	if bool(data.get("constructing", false)):
		_sprite.modulate = Color(0.85, 0.85, 0.9, 0.72)
	else:
		_sprite.modulate = Color.WHITE


func _process(_delta: float) -> void:
	var b: Dictionary = GameState.building_at(cell)
	if b.is_empty():
		return
	_sync(b)


func _sync(data: Dictionary) -> void:
	if type == "camino":
		if _bar_bg:
			_bar_bg.visible = false
			_bar_fg.visible = false
			_status.visible = false
		if _pips:
			_pips.visible = false
		if _bubble:
			_bubble.visible = false
		return
	var lv := int(data["level"])
	if lv != level:
		level = lv
		_rebuild_pips(lv)
		_refresh_sprite(data)
	var constructing := bool(data.get("constructing", false))
	_refresh_sprite(data)
	var ready: int = int(data.get("ready", 0))
	var show_bubble := ready > 0 and not constructing
	if _bubble.visible != show_bubble:
		_bubble.visible = show_bubble
		if show_bubble:
			_start_bubble_tween()
	var ratio := 0.0
	if constructing:
		var total: float = maxf(float(data.get("construct_time", 1.0)), 0.001)
		ratio = 1.0 - float(data.get("construct_left", 0.0)) / total
		_status.text = "Obra"
		_bar_fg.color = Color(0.84, 0.66, 0.25)
		_bar_bg.visible = true
		_bar_fg.visible = true
		_status.visible = true
	elif type == "kallanka" and GameState.is_training():
		var total: float = maxf(GameState.train_time, 0.001)
		ratio = 1.0 - GameState.train_left / total
		_status.text = "Adiestra"
		_bar_fg.color = Color(0.75, 0.55, 0.3)
		_bar_bg.visible = true
		_bar_fg.visible = true
		_status.visible = true
	else:
		var produces: String = String(GameConfig.BUILDINGS[type]["produces"])
		if produces != "" and ready <= 0:
			var period := GameConfig.period_for(type, lv)
			if period > 0.0:
				ratio = clampf(float(data.get("progress", 0.0)) / period, 0.0, 1.0)
			_status.text = ""
			_bar_fg.color = Color(0.55, 0.78, 0.4)
			_bar_bg.visible = true
			_bar_fg.visible = true
			_status.visible = false
		else:
			_bar_bg.visible = false
			_bar_fg.visible = false
			_status.visible = false
	_bar_fg.size.x = 52.0 * clampf(ratio, 0.0, 1.0)


func _start_bubble_tween() -> void:
	if _bubble_tween != null:
		_bubble_tween.kill()
	var base_y := _bubble.position.y
	_bubble_tween = create_tween().set_loops()
	_bubble_tween.tween_property(_bubble, "position:y", base_y - 12.0, 0.7).set_trans(Tween.TRANS_SINE)
	_bubble_tween.tween_property(_bubble, "position:y", base_y, 0.7).set_trans(Tween.TRANS_SINE)


func _bubble_height(tex_h: float) -> void:
	if _bubble == null:
		return
	_bubble.position = Vector2(0, -tex_h * 0.55 - 20.0)
