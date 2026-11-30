extends Node2D

var role := "guerrero"
var hp := 3
var max_hp := 3
var _frames: Array = []
var _sprite: Sprite2D
var _frame := 0
var _anim_t := 0.0
var _cooldown := 0.0
var _dead := false
var speed := 48.0


func setup(kind: String, start: Vector2, health: int = 3) -> void:
	role = kind
	hp = health
	max_hp = health
	position = start
	_sprite = Sprite2D.new()
	_sprite.centered = true
	_sprite.offset = Vector2(0, -24)
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_sprite)
	z_as_relative = true
	_load_frames()
	if _frames.size() > 0:
		_sprite.texture = _frames[0]


func _load_frames() -> void:
	_frames = []
	var prefix := role
	if role == "enemy":
		return
	for i in 4:
		var path := "res://assets/%s_%d.png" % [prefix, i]
		if ResourceLoader.exists(path):
			_frames.append(load(path))
	if _frames.is_empty():
		for i in 4:
			var path := "res://assets/villager_%d.png" % i
			if ResourceLoader.exists(path):
				_frames.append(load(path))


func set_enemy_texture(tex: Texture2D) -> void:
	if _sprite:
		_sprite.texture = tex
		_sprite.offset = Vector2(0, -40)
		_sprite.scale = Vector2(0.58, 0.58)


func is_dead() -> bool:
	return _dead or hp <= 0


func hit(amount: int = 1) -> void:
	if _dead:
		return
	hp -= amount
	if _sprite:
		_sprite.modulate = Color(1.4, 0.5, 0.5)
	if hp <= 0:
		_dead = true
		if _sprite:
			_sprite.modulate = Color(0.4, 0.4, 0.4, 0.6)
			_sprite.rotation = 1.2
	else:
		var tw := create_tween()
		tw.tween_property(_sprite, "modulate", Color.WHITE, 0.18)


func face(dir: Vector2) -> void:
	if _sprite and dir.x != 0.0:
		_sprite.flip_h = dir.x < 0.0


func animate(delta: float, moving: bool) -> void:
	if _dead or _frames.is_empty():
		return
	if not moving:
		_sprite.texture = _frames[0]
		return
	_anim_t += delta
	if _anim_t >= 0.14:
		_anim_t = 0.0
		_frame = (_frame + 1) % _frames.size()
		_sprite.texture = _frames[_frame]
