extends Node2D

@onready var camera: Camera2D = $Camera2D
@onready var world = $World
@onready var hud: CanvasLayer = $HUD

var _touches: Dictionary = {}
var _last_pinch_dist := 0.0
var _dragged := false
var _press_pos := Vector2.ZERO
var _shots_dir := ""
var _min_zoom := 0.55
var _max_zoom := 1.35


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--shots="):
			_shots_dir = a.substr(8)
	var start: Vector2 = world.cell_to_local(GameConfig.START_CELL)
	camera.position = start
	camera.zoom = Vector2(0.85, 0.85)
	_clamp_camera()
	GameState.float_requested.connect(_on_float)
	AudioManager.start_music()
	if _shots_dir != "":
		await _run_shots()


func _process(delta: float) -> void:
	GameState.tick(delta)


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


func _on_float(cell: Vector2i, text: String, color: Color) -> void:
	var fx := preload("res://scripts/float_text.gd").new()
	fx.position = world.cell_to_local(cell) + Vector2(0, -90)
	add_child(fx)
	fx.setup(text, color)


func _run_shots() -> void:
	GameState.load_demo_village()
	world.rebuild()
	for child in hud.get_children():
		if child is Panel and child.has_method("hide"):
			# keep top/bottom/quest; hide the offline modal if it slipped through
			if child.name == "OfflinePanel":
				child.visible = false
	var center: Vector2 = world.cell_to_local(Vector2i(4, 4))
	camera.position = center
	camera.zoom = Vector2(0.8, 0.8)
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_capture("02-aldea.png")
	world.set_build_mode("anden")
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_capture("03-objetivos.png")
	world.set_build_mode("cantera")
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_capture("04-bloqueo.png")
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
