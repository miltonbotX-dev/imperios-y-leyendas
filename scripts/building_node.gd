extends Node2D

var cell: Vector2i
var type: String
var level: int
var _ready_amount: int = 0

var _sprite: Sprite2D
var _bubble: Sprite2D


func setup(data: Dictionary) -> void:
	cell = data["cell"]
	type = data["type"]
	level = int(data["level"])
	_ready_amount = int(data["ready"])
	z_as_relative = true
	_sprite = Sprite2D.new()
	_sprite.texture = load("res://assets/bld_%s_%d.png" % [type, level])
	_sprite.centered = true
	_sprite.offset = Vector2(0, -70)
	add_child(_sprite)
	_bubble = Sprite2D.new()
	var produces: String = GameConfig.BUILDINGS[type]["produces"]
	if produces != "":
		_bubble.texture = load("res://assets/bubble_%s.png" % produces)
	_bubble.position = Vector2(0, -150)
	_bubble.visible = _ready_amount > 0
	_bubble.z_index = 20
	add_child(_bubble)
	for i in level:
		var pip := ColorRect.new()
		pip.size = Vector2(8, 8)
		pip.color = Color(0.84, 0.66, 0.25)
		pip.position = Vector2(-14 + i * 10, -8)
		add_child(pip)


func _ready() -> void:
	if _bubble and _bubble.visible:
		var tw := create_tween().set_loops()
		tw.tween_property(_bubble, "position:y", -162, 0.7).set_trans(Tween.TRANS_SINE)
		tw.tween_property(_bubble, "position:y", -150, 0.7).set_trans(Tween.TRANS_SINE)
