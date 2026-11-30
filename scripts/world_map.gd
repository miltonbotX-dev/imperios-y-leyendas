extends Node2D
class_name WorldMap

signal selection_changed

var build_type := ""
var selected_cell: Vector2i = Vector2i(-1, -1)
var hover_cell: Vector2i = Vector2i(-1, -1)

var _tiles: Node2D
var _highlight: Sprite2D
var _buildings_root: Node2D
var _building_nodes: Dictionary = {}
var _decor: Node2D
var _walkers: Node2D
var _bg: Sprite2D
var _skirmish = null


func _ready() -> void:
	y_sort_enabled = true
	_build_background()
	_tiles = Node2D.new()
	_tiles.name = "Tiles"
	_tiles.y_sort_enabled = true
	add_child(_tiles)
	_buildings_root = Node2D.new()
	_buildings_root.name = "Buildings"
	_buildings_root.y_sort_enabled = true
	add_child(_buildings_root)
	_decor = Node2D.new()
	_decor.name = "Decor"
	_decor.y_sort_enabled = true
	add_child(_decor)
	_walkers = Node2D.new()
	_walkers.name = "Walkers"
	_walkers.y_sort_enabled = true
	add_child(_walkers)
	_spawn_decor()
	_skirmish = preload("res://scripts/skirmish.gd").new()
	_skirmish.setup(self)
	add_child(_skirmish)
	_highlight = Sprite2D.new()
	_highlight.texture = load("res://assets/tile_highlight.png")
	_highlight.visible = false
	_highlight.z_index = 8
	add_child(_highlight)
	_build_tiles()
	rebuild()
	GameState.state_changed.connect(_on_state_changed)


func _build_background() -> void:
	_bg = Sprite2D.new()
	_bg.centered = true
	_bg.position = cell_to_local(Vector2i(4, 5)) + Vector2(0, -80)
	_bg.z_index = -20
	_bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_bg.scale = Vector2(1.15, 1.15)
	add_child(_bg)
	_refresh_background()


func _refresh_background() -> void:
	if _bg == null:
		return
	var path := "res://assets/bg_selva.png" if GameState.current_region == "selva" else "res://assets/bg_valley.png"
	if ResourceLoader.exists(path):
		_bg.texture = load(path)


func _build_tiles() -> void:
	for child in _tiles.get_children():
		child.queue_free()
	var selva := GameState.current_region == "selva"
	for y in GameConfig.ROWS:
		for x in GameConfig.COLS:
			var c := Vector2i(x, y)
			var spr := Sprite2D.new()
			if selva and GameConfig.is_river_cell(c):
				spr.texture = load("res://assets/tile_river.png")
			elif GameState.is_blocked(c):
				spr.texture = load("res://assets/tile_blocked.png")
			elif selva:
				spr.texture = load("res://assets/tile_selva.png" if (x + y) % 2 == 0 else "res://assets/tile_selva_alt.png")
			elif (x + y) % 2 == 0:
				spr.texture = load("res://assets/tile_plot.png")
			else:
				spr.texture = load("res://assets/tile_alt.png")
			spr.position = cell_to_local(c)
			spr.centered = true
			_tiles.add_child(spr)


func cell_to_local(c: Vector2i) -> Vector2:
	return Vector2(
		(c.x - c.y) * GameConfig.TILE_W * 0.5,
		(c.x + c.y) * GameConfig.TILE_H * 0.5
	)


func local_to_cell(p: Vector2) -> Vector2i:
	var col := (p.x / (GameConfig.TILE_W * 0.5) + p.y / (GameConfig.TILE_H * 0.5)) * 0.5
	var row := (p.y / (GameConfig.TILE_H * 0.5) - p.x / (GameConfig.TILE_W * 0.5)) * 0.5
	return Vector2i(int(round(col)), int(round(row)))


func set_build_mode(type: String) -> void:
	if build_type == type:
		build_type = ""
	else:
		build_type = type
		selected_cell = Vector2i(-1, -1)
	_update_highlight()
	selection_changed.emit()


func select_cell(cell: Vector2i) -> void:
	build_type = ""
	selected_cell = cell
	_update_highlight()
	selection_changed.emit()


func clear_modes() -> void:
	build_type = ""
	selected_cell = Vector2i(-1, -1)
	_update_highlight()
	selection_changed.emit()


func handle_hover(world_pos: Vector2) -> void:
	hover_cell = local_to_cell(to_local(world_pos))
	_update_highlight()


func handle_tap(world_pos: Vector2) -> void:
	var cell := local_to_cell(to_local(world_pos))
	if GameState.is_blocked(cell) and not GameState.has_building(cell):
		return
	var existing := GameState.building_at(cell)
	if not existing.is_empty() and int(existing["ready"]) > 0:
		if GameState.collect(cell) > 0:
			return
	if build_type != "":
		if GameState.place(build_type, cell):
			# stay in build mode so several can be placed
			selected_cell = Vector2i(-1, -1)
			selection_changed.emit()
			return
		# failed place: if a building is there, select it
		if not existing.is_empty():
			build_type = ""
			selected_cell = cell
			selection_changed.emit()
		return
	if not existing.is_empty():
		if selected_cell == cell:
			selected_cell = Vector2i(-1, -1)
		else:
			selected_cell = cell
		selection_changed.emit()
	else:
		selected_cell = Vector2i(-1, -1)
		selection_changed.emit()
	_update_highlight()


func _update_highlight() -> void:
	var c := selected_cell
	if c.x < 0:
		c = hover_cell
	if c.x < 0 or c.y < 0 or c.x >= GameConfig.COLS or c.y >= GameConfig.ROWS:
		_highlight.visible = false
		return
	if GameState.is_blocked(c) and not GameState.has_building(c):
		_highlight.visible = false
		return
	_highlight.visible = true
	_highlight.position = cell_to_local(c)


func _on_state_changed() -> void:
	rebuild()


func rebuild() -> void:
	for child in _buildings_root.get_children():
		child.queue_free()
	_building_nodes.clear()
	for b in GameState.buildings:
		if String(b.get("region", "sierra")) != GameState.current_region:
			continue
		var node := preload("res://scripts/building_node.gd").new()
		node.setup(b)
		node.position = cell_to_local(b["cell"])
		_buildings_root.add_child(node)
		_building_nodes[b["cell"]] = node
	_update_highlight()
	_refresh_background()
	_build_tiles()
	_refresh_walkers()


func _spawn_decor() -> void:
	for y in GameConfig.ROWS:
		for x in GameConfig.COLS:
			var c := Vector2i(x, y)
			var pos: Vector2 = cell_to_local(c)
			if GameState.is_blocked(c):
				_add_prop("res://assets/prop_rock.png", pos + Vector2(randf_range(-8, 8), randf_range(-4, 4)))
				if (x + y) % 2 == 0:
					_add_prop("res://assets/prop_ichu.png", pos + Vector2(18, 6))
			elif (x + y) % 5 == 0 and not GameState.has_building(c):
				_add_prop("res://assets/prop_ichu.png", pos + Vector2(randf_range(-20, 20), 10))


func _add_prop(path: String, pos: Vector2) -> void:
	if not ResourceLoader.exists(path):
		return
	var spr := Sprite2D.new()
	spr.texture = load(path)
	spr.position = pos
	spr.centered = true
	spr.offset = Vector2(0, -10)
	_decor.add_child(spr)


func _refresh_walkers() -> void:
	if _walkers == null:
		return
	for c in _walkers.get_children():
		c.queue_free()
	var villagers := clampi(int(GameState.population_cap() / 3), 1, 4)
	# don't spawn during brand-new centro-only if pop is 2: show 1 villager
	villagers = maxi(villagers, 1 if GameState.population_cap() >= 2 else 0)
	for i in villagers:
		var w = preload("res://scripts/walker.gd").new()
		var start: Vector2 = cell_to_local(Vector2i(randi_range(2, 6), randi_range(2, 6)))
		w.setup("villager", start, self, false)
		_walkers.add_child(w)
	var llamas := 0
	for b in GameState.buildings:
		if b["type"] == "corral":
			var lv := int(b.get("level", 1))
			if bool(b.get("constructing", false)) and int(b.get("pending_level", 1)) == 1:
				continue
			llamas += lv
	llamas = mini(llamas, 8)
	for i in llamas:
		var w = preload("res://scripts/walker.gd").new()
		var start: Vector2 = cell_to_local(Vector2i(randi_range(2, 6), randi_range(2, 6)))
		w.setup("llama", start, self, i % 2 == 1)
		_walkers.add_child(w)
	if GameState.mission_active():
		var tambo_cell := GameConfig.START_CELL
		for b in GameState.buildings:
			if b["type"] == "tambo":
				tambo_cell = b["cell"]
				break
		var ch = preload("res://scripts/walker.gd").new()
		var start_c: Vector2 = cell_to_local(tambo_cell)
		ch.setup("chaski", start_c, self, false)
		_walkers.add_child(ch)
