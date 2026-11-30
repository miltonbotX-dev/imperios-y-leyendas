extends Control

@onready var logo: TextureRect = $Logo
@onready var fade: ColorRect = $Fade

var _shots_dir := ""


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--shots="):
			_shots_dir = a.substr(8)
	logo.modulate.a = 0.0
	fade.color = Color(0.08, 0.05, 0.03, 1)
	await _run()


func _run() -> void:
	await _fade_logo(1.0, 0.45)
	if _shots_dir != "":
		await _capture("01-logo.png")
		await _fade_logo(0.0, 0.2)
	else:
		await get_tree().create_timer(1.7).timeout
		await _fade_logo(0.0, 0.4)
	var err := get_tree().change_scene_to_file("res://scenes/village.tscn")
	if err != OK:
		push_error("Could not open village scene: %s" % err)


func _fade_logo(target: float, duration: float) -> void:
	var tw := create_tween()
	tw.tween_property(logo, "modulate:a", target, duration)
	if target < 0.5:
		tw.parallel().tween_property(fade, "color:a", 1.0, duration)
	else:
		tw.parallel().tween_property(fade, "color:a", 0.0, duration)
	await tw.finished


func _capture(filename: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img == null:
		return
	DirAccess.make_dir_recursive_absolute(_shots_dir)
	var path := _shots_dir.path_join(filename)
	img.save_png(path)
	print("screenshot ", path)
