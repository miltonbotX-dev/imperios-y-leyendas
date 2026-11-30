extends Node2D

@onready var camera: Camera2D = $Camera2D
@onready var world = $World
@onready var hud: CanvasLayer = $HUD

var _touches: Dictionary = {}
var _last_pinch_dist := 0.0
var _dragged := false
var _press_pos := Vector2.ZERO
var _shots_dir := ""
var _sim_path := ""
var _min_zoom := 0.55
var _max_zoom := 1.35
var _day_t := 0.18
const DAY_LEN := 240.0
var _sky: ColorRect
var _raid_sprite: Sprite2D


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--shots="):
			_shots_dir = a.substr(8)
		elif a == "--sim":
			_sim_path = "/tmp/sim-balance.txt"
		elif a.begins_with("--sim="):
			_sim_path = a.substr(6)
	if _sim_path != "":
		print("SIM_START ", _sim_path)
		var sim = load("res://scripts/sim_balance.gd").new()
		add_child(sim)
		sim.run(_sim_path)
		print("SIM_QUIT")
		get_tree().quit()
		return
	var start: Vector2 = world.cell_to_local(GameConfig.START_CELL)
	camera.position = start
	camera.zoom = Vector2(0.85, 0.85)
	_clamp_camera()
	GameState.float_requested.connect(_on_float)
	GameState.raid_updated.connect(_sync_raid_sprite)
	AudioManager.start_music()
	_setup_sky()
	_setup_raid_sprite()
	if _shots_dir != "":
		await _run_shots()


func _process(delta: float) -> void:
	GameState.tick(delta)
	if _shots_dir == "":
		_day_t = fmod(_day_t + delta / DAY_LEN, 1.0)
		_update_sky()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_touches[st.index] = st.position
			if _touches.size() == 1:
				_dragged = false
				_press_pos = st.position
		else:
			var was_two := _touches.size() >= 2
			_touches.erase(st.index)
			if _touches.size() < 2:
				_last_pinch_dist = 0.0
			if not was_two and not _dragged and _touches.is_empty():
				world.handle_tap(_screen_to_world(st.position))
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		_touches[sd.index] = sd.position
		if _touches.size() >= 2:
			_handle_pinch()
		elif _touches.size() == 1:
			if _press_pos.distance_to(sd.position) > 14.0:
				_dragged = true
			if _dragged:
				_pan(-sd.relative)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_zoom_at(mb.position, 1.08)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_zoom_at(mb.position, 0.92)
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_dragged = false
				_press_pos = mb.position
				_touches[0] = mb.position
			else:
				_touches.erase(0)
				if not _dragged:
					world.handle_tap(_screen_to_world(mb.position))
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if mm.button_mask & MOUSE_BUTTON_MASK_LEFT:
			if _press_pos.distance_to(mm.position) > 14.0:
				_dragged = true
			if _dragged:
				_pan(-mm.relative)
		else:
			world.handle_hover(_screen_to_world(mm.position))


func _handle_pinch() -> void:
	var pts: Array = _touches.values()
	if pts.size() < 2:
		return
	var dist: float = pts[0].distance_to(pts[1])
	var mid: Vector2 = (pts[0] + pts[1]) * 0.5
	if _last_pinch_dist > 0.0 and dist > 0.0:
		_zoom_at(mid, dist / _last_pinch_dist)
	_last_pinch_dist = dist
	_dragged = true


func _pan(delta_screen: Vector2) -> void:
	camera.position += delta_screen / camera.zoom.x
	_clamp_camera()


func _zoom_at(screen_pt: Vector2, factor: float) -> void:
	var old := camera.zoom.x
	var z := clampf(old * factor, _min_zoom, _max_zoom)
	if is_equal_approx(z, old):
		return
	var before := _screen_to_world(screen_pt)
	camera.zoom = Vector2(z, z)
	var after := _screen_to_world(screen_pt)
	camera.position += before - after
	_clamp_camera()


func _clamp_camera() -> void:
	var min_c: Vector2 = world.cell_to_local(Vector2i(0, 0))
	var max_c: Vector2 = world.cell_to_local(Vector2i(GameConfig.COLS - 1, GameConfig.ROWS - 1))
	var lo := Vector2(minf(min_c.x, max_c.x), minf(min_c.y, max_c.y)) - Vector2(220, 220)
	var hi := Vector2(maxf(min_c.x, max_c.x), maxf(min_c.y, max_c.y)) + Vector2(220, 220)
	camera.position.x = clampf(camera.position.x, lo.x, hi.x)
	camera.position.y = clampf(camera.position.y, lo.y, hi.y)


func _screen_to_world(screen: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform().affine_inverse() * screen


func _setup_sky() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	_sky = ColorRect.new()
	_sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sky.color = Color(1, 1, 1, 0)
	root.add_child(_sky)
	_update_sky()


func _update_sky() -> void:
	if _sky == null:
		return
	_sky.color = _color_for_day(_day_t)


func _color_for_day(t: float) -> Color:
	# 0 dawn, 0.2 noon, 0.5 dusk, 0.75 night
	var keys := [
		[0.00, Color(1.0, 0.72, 0.5, 0.18)],
		[0.12, Color(1.0, 0.9, 0.75, 0.06)],
		[0.28, Color(1.0, 1.0, 1.0, 0.0)],
		[0.48, Color(1.0, 0.62, 0.35, 0.20)],
		[0.62, Color(0.55, 0.35, 0.45, 0.28)],
		[0.75, Color(0.16, 0.2, 0.42, 0.38)],
		[0.90, Color(0.3, 0.28, 0.45, 0.26)],
		[1.00, Color(1.0, 0.72, 0.5, 0.18)],
	]
	for i in range(keys.size() - 1):
		var a: Array = keys[i]
		var b: Array = keys[i + 1]
		if t >= float(a[0]) and t <= float(b[0]):
			var u := 0.0 if is_equal_approx(float(b[0]) - float(a[0]), 0.0) else (t - float(a[0])) / (float(b[0]) - float(a[0]))
			return a[1].lerp(b[1], u)
	return Color(1, 1, 1, 0)


func _on_float(cell: Vector2i, text: String, color: Color) -> void:
	var pos: Vector2 = world.cell_to_local(cell) + Vector2(0, -90)
	var fx := preload("res://scripts/float_text.gd").new()
	fx.position = pos
	add_child(fx)
	fx.setup(text, color)
	_burst(pos, text.begins_with("+"))


func _burst(pos: Vector2, collect: bool) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = 12 if collect else 8
	p.lifetime = 0.55
	p.direction = Vector2(0, -1)
	p.spread = 55.0
	p.gravity = Vector2(0, 40)
	p.initial_velocity_min = 24.0
	p.initial_velocity_max = 70.0
	var tex_path := "res://assets/fx_spark.png" if collect else "res://assets/fx_dust.png"
	if ResourceLoader.exists(tex_path):
		p.texture = load(tex_path)
	add_child(p)
	p.emitting = true
	get_tree().create_timer(0.8).timeout.connect(p.queue_free)


func _setup_raid_sprite() -> void:
	_raid_sprite = Sprite2D.new()
	_raid_sprite.visible = false
	_raid_sprite.z_index = 30
	_raid_sprite.centered = true
	add_child(_raid_sprite)


func _sync_raid_sprite() -> void:
	if _raid_sprite == null:
		return
	# The on-map skirmish already draws the enemy. Keep this sprite hidden.
	_raid_sprite.visible = false
	return


func _run_shots() -> void:
	GameState.load_demo_village()
	world.rebuild()
	if hud.has_method("hide_legend_modals"):
		hud.hide_legend_modals()
	for child in hud.get_children():
		if child is Panel and child.name == "OfflinePanel":
			child.visible = false
	var center: Vector2 = world.cell_to_local(Vector2i(4, 4))
	camera.position = center
	camera.zoom = Vector2(0.75, 0.75)
	for i in 8:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_capture("02-aldea.png")
	world.set_build_mode("anden")
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_capture("03-objetivos.png")
	# show a still-locked building? with centro 4 none are locked; show kallanka selected instead
	world.clear_modes()
	world.select_cell(Vector2i(4, 5))
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_capture("04-kallanka.png")
	world.clear_modes()
	camera.position = world.cell_to_local(Vector2i(3, 4))
	camera.zoom = Vector2(1.15, 1.15)
	for i in 10:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_capture("17-arte.png")
	camera.position = center
	camera.zoom = Vector2(0.75, 0.75)
	_day_t = 0.74
	_update_sky()
	world.clear_modes()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_capture("05-noche.png")
	_day_t = 0.18
	_update_sky()
	GameState.force_raid_for_shots("ukuku")
	_sync_raid_sprite()
	for i in 8:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_capture("06-incursion.png")
	_capture("16-combate.png")
	if hud.has_method("hide_legend_modals"):
		hud.hide_legend_modals()
	_raid_sprite.visible = false
	if hud.has_method("open_bestiary"):
		hud.open_bestiary()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_capture("07-bestiario.png")
	if hud.has_method("hide_legend_modals"):
		hud.hide_legend_modals()
	GameState.force_muqui_for_shots()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_capture("08-muqui.png")
	if hud.has_method("hide_legend_modals"):
		hud.hide_legend_modals()
	if hud.has_method("open_settings"):
		hud.open_settings()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_capture("09-ajustes.png")
	if hud.has_method("hide_legend_modals"):
		hud.hide_legend_modals()
	world.set_build_mode("camino")
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_capture("10-caminos.png")
	world.clear_modes()
	world.select_cell(Vector2i(6, 5))
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_capture("11-tambo.png")
	world.clear_modes()
	if hud.has_method("hide_legend_modals"):
		hud.hide_legend_modals()
	GameState.force_selva_for_shots()
	world.rebuild()
	var sc: Vector2 = world.cell_to_local(GameConfig.SELVA_START)
	camera.position = sc
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_capture("12-selva.png")
	GameState.force_event_for_shots("yacumama")
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_capture("13-yacumama.png")
	if hud.has_method("hide_legend_modals"):
		hud.hide_legend_modals()
	GameState.force_event_for_shots("chullachaqui")
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_capture("14-chullachaqui.png")
	if hud.has_method("hide_legend_modals"):
		hud.hide_legend_modals()
	GameState.force_event_for_shots("supay")
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_capture("15-supay.png")
	if hud.has_method("hide_legend_modals"):
		hud.hide_legend_modals()
	print("shots done, quitting")
	await get_tree().create_timer(0.2).timeout
	get_tree().quit()


func _capture(filename: String) -> void:
	var img := get_viewport().get_texture().get_image()
	if img == null:
		push_warning("no viewport image")
		return
	DirAccess.make_dir_recursive_absolute(_shots_dir)
	var path := _shots_dir.path_join(filename)
	img.save_png(path)
	print("screenshot ", path)
