extends Node2D

var _world = null
var _active := false
var _allies: Array = []
var _enemy: Node2D = null
var _shots: Array = []
var _resolved := false


func setup(world) -> void:
	_world = world
	y_sort_enabled = true
	z_as_relative = true
	if not GameState.raid_updated.is_connected(_on_raid):
		GameState.raid_updated.connect(_on_raid)


func _on_raid() -> void:
	if GameState.raid_phase == "battle":
		_start()
	elif _active:
		_finish()


func _start() -> void:
	_clear()
	if _world == null:
		return
	_active = true
	_resolved = false
	var enemy_cell := Vector2i(1, 2)
	if GameState.current_region == "selva":
		enemy_cell = Vector2i(2, 2)
	var home := GameConfig.START_CELL
	for b in GameState.buildings:
		if String(b.get("region", "sierra")) != GameState.current_region:
			continue
		if b["type"] == "kallanka" or b["type"] == "centro" or b["type"] == "claro":
			home = b["cell"]
			break
	var Actor = preload("res://scripts/combat_actor.gd")
	_enemy = Actor.new()
	_enemy.setup("enemy", _world.cell_to_local(enemy_cell), 8)
	var epath := "res://assets/leg_%s.png" % GameState.raid_kind
	if ResourceLoader.exists(epath):
		_enemy.set_enemy_texture(load(epath))
	add_child(_enemy)
	var n_g := int(GameState.units.get("guerrero", 0))
	var n_h := int(GameState.units.get("hondero", 0))
	# always show at least a militia if the centro stands
	if n_g + n_h == 0:
		n_g = 1
	n_g = mini(n_g, 4)
	n_h = mini(n_h, 3)
	var origin: Vector2 = _world.cell_to_local(home)
	for i in n_g:
		var u = Actor.new()
		var start: Vector2 = origin + Vector2(-18 + i * 16, 10 + i * 8)
		u.setup("guerrero", start, 4)
		u.speed = 50.0
		add_child(u)
		_allies.append(u)
	for i in n_h:
		var u = Actor.new()
		var start: Vector2 = origin + Vector2(10 + i * 16, 18 + i * 6)
		u.setup("hondero", start, 3)
		u.speed = 42.0
		add_child(u)
		_allies.append(u)
	if GameState.centro_level() >= 4:
		var k = Actor.new()
		k.setup("kuraka", origin + Vector2(0, -8), 6)
		k.speed = 46.0
		add_child(k)
		_allies.append(k)


func _finish() -> void:
	_active = false
	# brief pause then clear
	var won := GameState.raid_wins >= 1
	if _enemy and not _enemy.is_dead() and GameState.raid_phase != "battle":
		# infer from last resolve via remaining taps vs power is already applied
		pass
	var tw := get_tree().create_timer(1.2)
	tw.timeout.connect(_clear)


func _clear() -> void:
	_active = false
	for u in _allies:
		if is_instance_valid(u):
			u.queue_free()
	_allies.clear()
	if is_instance_valid(_enemy):
		_enemy.queue_free()
	_enemy = null
	for s in _shots:
		if is_instance_valid(s):
			s.queue_free()
	_shots.clear()


func _process(delta: float) -> void:
	if not _active or _enemy == null or not is_instance_valid(_enemy):
		return
	if GameState.raid_phase != "battle":
		return
	var etarget: Vector2 = _enemy.position
	# enemy creeps toward the first living ally or the origin
	var prey: Node2D = null
	for u in _allies:
		if is_instance_valid(u) and not u.is_dead():
			prey = u
			break
	if prey != null:
		var dir: Vector2 = prey.position - _enemy.position
		if dir.length() > 28.0:
			_enemy.position += dir.normalized() * 22.0 * delta
			_enemy.face(dir)
		elif _enemy._cooldown <= 0.0:
			prey.hit(1)
			_enemy._cooldown = 1.1
	_enemy._cooldown = maxf(_enemy._cooldown - delta, 0.0)
	# ratio of fight for light visual damage on the enemy
	var total := maxf(GameConfig.RAID_BATTLE, 0.001)
	var progress := clampf(GameState.raid_elapsed / total, 0.0, 1.0)
	var expected_hp := int(ceili(8.0 * (1.0 - progress * 0.7)))
	if GameState.defense_power() < GameState.raid_power:
		expected_hp = int(ceili(8.0 * (1.0 - progress * 0.3)))
	if _enemy.hp > expected_hp:
		_enemy.hit(1)
	for u in _allies:
		if not is_instance_valid(u) or u.is_dead():
			continue
		u._cooldown = maxf(u._cooldown - delta, 0.0)
		var to: Vector2 = etarget - u.position
		var dist := to.length()
		var range_d := 120.0 if u.role == "hondero" else 26.0
		var moving := dist > range_d
		if moving:
			u.position += to.normalized() * u.speed * delta
			u.face(to)
		elif u._cooldown <= 0.0 and not _enemy.is_dead():
			if u.role == "hondero":
				_lob(u.position, _enemy.position)
				_enemy.hit(0)  # flash only; hp driven by progress
			else:
				_enemy.modulate = Color(1.3, 0.8, 0.8)
			u._cooldown = 0.7 if u.role == "hondero" else 0.55
		u.animate(delta, moving)


func _lob(from: Vector2, to: Vector2) -> void:
	if not ResourceLoader.exists("res://assets/fx_stone.png"):
		return
	var spr := Sprite2D.new()
	spr.texture = load("res://assets/fx_stone.png")
	spr.position = from + Vector2(0, -30)
	spr.z_index = 40
	add_child(spr)
	_shots.append(spr)
	var tw := create_tween()
	tw.tween_property(spr, "position", to + Vector2(0, -30), 0.35)
	tw.tween_callback(spr.queue_free)
