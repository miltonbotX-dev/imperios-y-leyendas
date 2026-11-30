extends Node2D

var kind := "villager"
var _frames: Array = []
var _sprite: Sprite2D
var _frame := 0
var _anim_t := 0.0
var _target: Vector2
var _wait := 0.0
var _world = null
var _speed := 26.0
var _brown := false


func setup(kind_name: String, start: Vector2, world, brown: bool = false) -> void:
	kind = kind_name
	_world = world
	_brown = brown
	position = start
	_sprite = Sprite2D.new()
	_sprite.centered = true
	_sprite.offset = Vector2(0, -28)
	_sprite.scale = Vector2(0.92, 0.92)
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_sprite)
	z_as_relative = true
	_load_frames()
	_pick_target()
	if _frames.size() > 0:
		_sprite.texture = _frames[0]


func _load_frames() -> void:
	_frames = []
	if kind == "llama":
		var prefix := "llama_br" if _brown else "llama"
		for i in 4:
			var path := "res://assets/%s_%d.png" % [prefix, i]
			if ResourceLoader.exists(path):
				_frames.append(load(path))
	elif kind == "chaski":
		_speed = 54.0
		for i in 4:
			var path := "res://assets/chaski_%d.png" % i
			if ResourceLoader.exists(path):
				_frames.append(load(path))
		if _frames.is_empty():
			for i in 4:
				var path := "res://assets/villager_%d.png" % i
				if ResourceLoader.exists(path):
					_frames.append(load(path))
	else:
		for i in 4:
			var path := "res://assets/villager_%d.png" % i
			if ResourceLoader.exists(path):
				_frames.append(load(path))


func _pick_target() -> void:
	if _world == null:
		return
	var cell := Vector2i(randi_range(1, GameConfig.COLS - 2), randi_range(1, GameConfig.ROWS - 2))
	if kind == "chaski":
		var roads: Array = []
		for b in GameState.buildings:
			if b["type"] == "camino" or b["type"] == "tambo" or b["type"] == "centro":
				roads.append(b["cell"])
		if not roads.is_empty():
			cell = roads[randi_range(0, roads.size() - 1)]
		_wait = 0.05
	else:
		_wait = randf_range(0.2, 1.4)
	_target = _world.cell_to_local(cell) + Vector2(randf_range(-18, 18), randf_range(-10, 10))


func _process(delta: float) -> void:
	if _wait > 0.0:
		_wait -= delta
		return
	var to: Vector2 = _target - position
	var dist := to.length()
	if dist < 4.0:
		_pick_target()
		return
	position += to.normalized() * _speed * delta
	_sprite.flip_h = to.x < 0.0
	if _frames.size() > 0:
		_anim_t += delta
		if _anim_t >= 0.16:
			_anim_t = 0.0
			_frame = (_frame + 1) % _frames.size()
			_sprite.texture = _frames[_frame]
		# y-sort with buildings
		z_index = 0
