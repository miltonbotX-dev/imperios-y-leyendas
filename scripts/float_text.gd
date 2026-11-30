extends Node2D

func setup(text: String, color: Color) -> void:
	var lab := Label.new()
	lab.text = text
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.add_theme_font_size_override("font_size", 20)
	lab.add_theme_color_override("font_color", color)
	lab.add_theme_color_override("font_outline_color", Color(0.1, 0.07, 0.04, 0.9))
	lab.add_theme_constant_override("outline_size", 4)
	lab.position = Vector2(-60, -20)
	lab.custom_minimum_size = Vector2(120, 24)
	add_child(lab)
	z_index = 40
	var tw := create_tween()
	tw.tween_property(self, "position:y", position.y - 46, 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(self, "modulate:a", 0.0, 0.85).set_delay(0.2)
	tw.tween_callback(queue_free)
