class_name ArenaObstacles
extends TileMapLayer

const SOURCE_COURTYARD: int = 1
const SOURCE_CRYPT: int = 2

const TILE_TOP_LEFT: Vector2i = Vector2i(0, 0)
const TILE_TOP: Vector2i = Vector2i(1, 0)
const TILE_TOP_RIGHT: Vector2i = Vector2i(2, 0)
const TILE_LEFT: Vector2i = Vector2i(0, 1)
const TILE_CENTER: Vector2i = Vector2i(1, 1)
const TILE_RIGHT: Vector2i = Vector2i(2, 1)
const TILE_BOTTOM_LEFT: Vector2i = Vector2i(0, 2)
const TILE_BOTTOM: Vector2i = Vector2i(1, 2)
const TILE_BOTTOM_RIGHT: Vector2i = Vector2i(2, 2)

const TILE_FLOOR_BASE: Vector2i = Vector2i(3, 0)
const TILE_FLOOR_ACCENT: Vector2i = Vector2i(3, 1)
const TILE_PROP_BRAZIER: Vector2i = Vector2i(3, 2)

# Courtyard exterior castle tiles (Source 1)
const TILE_CASTLE_ROOF: Vector2i = Vector2i(4, 0)
const TILE_CASTLE_DORMER: Vector2i = Vector2i(5, 0)
const TILE_CASTLE_WINDOW: Vector2i = Vector2i(4, 1)
const TILE_CASTLE_BATTLEMENT: Vector2i = Vector2i(5, 1)
const TILE_CASTLE_TURRET: Vector2i = Vector2i(4, 2)
const TILE_CASTLE_RAMPART: Vector2i = Vector2i(5, 2)

# Crypt exterior cave tiles (Source 2)
const TILE_CAVE_ROCK: Vector2i = Vector2i(4, 0)
const TILE_CAVE_CLIFF: Vector2i = Vector2i(5, 0)
const TILE_CAVE_DEEP: Vector2i = Vector2i(4, 1)
const TILE_CAVE_CRYSTAL: Vector2i = Vector2i(5, 1)
const TILE_CAVE_STALAGMITE: Vector2i = Vector2i(4, 2)
const TILE_CAVE_MUSHROOMS: Vector2i = Vector2i(5, 2)

const COURTYARD_MONUMENT_TEX: Texture2D = preload("res://assets/environment/courtyard_monument.png")
const CRYPT_ALTAR_TEX: Texture2D = preload("res://assets/environment/crypt_altar.png")

const EXTERIOR_MARGIN_TILES: int = 18
const CLEARANCE_MARGIN: float = 24.0
const TILE_CLEARANCE_OFFSETS: Array[Vector2] = [
	Vector2.ZERO,
	Vector2(10, 0),
	Vector2(-10, 0),
	Vector2(0, 10),
	Vector2(0, -10),
]

var active_arena_id: String = "meadow"
var floor_tile_layer: TileMapLayer = null
var floor_overlay_layer: TileMapLayer = null
var playable_world_rect: Rect2 = Rect2()
var wall_tile_min: Vector2i = Vector2i(-13, -10)
var wall_tile_max: Vector2i = Vector2i(54, 42)
var playable_tile_min: Vector2i = Vector2i(-12, -9)
var playable_tile_max: Vector2i = Vector2i(53, 41)
var landmark_nodes: Array[Node2D] = []
var landmark_world_rects: Array[Rect2] = []


func _ready() -> void:
	add_to_group("arena_obstacles")


func apply_arena_layout(arena_id: String, floor_layer: TileMapLayer = null) -> void:
	clear()
	_clear_decorations()
	floor_tile_layer = floor_layer
	_compute_playable_bounds(floor_layer)
	active_arena_id = arena_id if arena_id != "" else "meadow"

	match active_arena_id:
		"courtyard":
			if floor_layer != null:
				floor_layer.modulate = Color(0.95, 0.93, 0.88, 1.0)
			_paint_floor_overlay(SOURCE_COURTYARD)
			_paint_outer_wall_skin(SOURCE_COURTYARD)
			_paint_castle_exterior()
			# Four symmetrical 3x3 mossy stone pillars framing the central clearing (19, 16)
			_stamp_rect(Vector2i(11, 9), Vector2i(3, 3), SOURCE_COURTYARD)
			_stamp_rect(Vector2i(25, 9), Vector2i(3, 3), SOURCE_COURTYARD)
			_stamp_rect(Vector2i(11, 21), Vector2i(3, 3), SOURCE_COURTYARD)
			_stamp_rect(Vector2i(25, 21), Vector2i(3, 3), SOURCE_COURTYARD)
			# Outer side buttresses
			_stamp_rect(Vector2i(5, 15), Vector2i(2, 3), SOURCE_COURTYARD)
			_stamp_rect(Vector2i(32, 15), Vector2i(2, 3), SOURCE_COURTYARD)
			# Glowing courtyard stone braziers flanking the four inner pillars
			for pos in [Vector2i(14, 11), Vector2i(24, 11), Vector2i(14, 21), Vector2i(24, 21)]:
				set_cell(pos, SOURCE_COURTYARD, TILE_PROP_BRAZIER)
			# Custom 48x48 ruined fountain monuments north and south of center
			_spawn_landmark(Vector2i(19, 5), COURTYARD_MONUMENT_TEX, Vector2(44, 34))
			_spawn_landmark(Vector2i(19, 28), COURTYARD_MONUMENT_TEX, Vector2(44, 34))
		"crypt":
			if floor_layer != null:
				floor_layer.modulate = Color(0.75, 0.78, 0.92, 1.0)
			_paint_floor_overlay(SOURCE_CRYPT)
			_paint_outer_wall_skin(SOURCE_CRYPT)
			_paint_cave_exterior()
			# Corridor walls framing a central cross-hallway around (19, 16)
			_stamp_rect(Vector2i(8, 10), Vector2i(8, 2), SOURCE_CRYPT)
			_stamp_rect(Vector2i(23, 10), Vector2i(8, 2), SOURCE_CRYPT)
			_stamp_rect(Vector2i(8, 21), Vector2i(8, 2), SOURCE_CRYPT)
			_stamp_rect(Vector2i(23, 21), Vector2i(8, 2), SOURCE_CRYPT)
			# North and south chamber dividers
			_stamp_rect(Vector2i(10, 5), Vector2i(2, 4), SOURCE_CRYPT)
			_stamp_rect(Vector2i(27, 5), Vector2i(2, 4), SOURCE_CRYPT)
			_stamp_rect(Vector2i(10, 24), Vector2i(2, 4), SOURCE_CRYPT)
			_stamp_rect(Vector2i(27, 24), Vector2i(2, 4), SOURCE_CRYPT)
			# Spectral soul-fire braziers marking the four corridor thresholds
			for pos in [Vector2i(16, 11), Vector2i(22, 11), Vector2i(16, 21), Vector2i(22, 21)]:
				set_cell(pos, SOURCE_CRYPT, TILE_PROP_BRAZIER)
			# Custom 48x48 Gothic skull altars anchoring the north & south chambers
			_spawn_landmark(Vector2i(19, 5), CRYPT_ALTAR_TEX, Vector2(42, 34))
			_spawn_landmark(Vector2i(19, 28), CRYPT_ALTAR_TEX, Vector2(42, 34))
		_:
			active_arena_id = "meadow"
			if floor_layer != null:
				floor_layer.modulate = Color.WHITE


func _clear_decorations() -> void:
	if is_instance_valid(floor_overlay_layer):
		floor_overlay_layer.clear()
	for landmark in landmark_nodes:
		if is_instance_valid(landmark):
			landmark.queue_free()
	landmark_nodes.clear()
	landmark_world_rects.clear()


func _ensure_floor_overlay() -> TileMapLayer:
	if is_instance_valid(floor_overlay_layer):
		return floor_overlay_layer
	floor_overlay_layer = TileMapLayer.new()
	floor_overlay_layer.name = "ArenaFloorOverlay"
	floor_overlay_layer.tile_set = tile_set
	floor_overlay_layer.collision_enabled = false
	floor_overlay_layer.show_behind_parent = true
	add_child(floor_overlay_layer)
	return floor_overlay_layer


func _paint_floor_overlay(source_id: int) -> void:
	if tile_set == null:
		return
	var overlay := _ensure_floor_overlay()
	overlay.clear()
	for y in range(playable_tile_min.y, playable_tile_max.y + 1):
		for x in range(playable_tile_min.x, playable_tile_max.x + 1):
			var hash_val: int = absi((x * 31 + y * 17) ^ (x * 7 - y * 13)) % 9
			var atlas: Vector2i = TILE_FLOOR_ACCENT if hash_val == 0 else TILE_FLOOR_BASE
			overlay.set_cell(Vector2i(x, y), source_id, atlas)


func _paint_outer_wall_skin(source_id: int) -> void:
	if tile_set == null:
		return
	var overlay := _ensure_floor_overlay()
	for x in range(wall_tile_min.x, wall_tile_max.x + 1):
		overlay.set_cell(Vector2i(x, wall_tile_min.y), source_id, TILE_BOTTOM)
		overlay.set_cell(Vector2i(x, wall_tile_max.y), source_id, TILE_TOP)
	for y in range(wall_tile_min.y, wall_tile_max.y + 1):
		overlay.set_cell(Vector2i(wall_tile_min.x, y), source_id, TILE_RIGHT)
		overlay.set_cell(Vector2i(wall_tile_max.x, y), source_id, TILE_LEFT)
	overlay.set_cell(Vector2i(wall_tile_min.x, wall_tile_min.y), source_id, TILE_CENTER)
	overlay.set_cell(Vector2i(wall_tile_max.x, wall_tile_min.y), source_id, TILE_CENTER)
	overlay.set_cell(Vector2i(wall_tile_min.x, wall_tile_max.y), source_id, TILE_CENTER)
	overlay.set_cell(Vector2i(wall_tile_max.x, wall_tile_max.y), source_id, TILE_CENTER)


func _distance_outside_wall(x: int, y: int) -> int:
	var dx: int = 0
	if x < wall_tile_min.x:
		dx = wall_tile_min.x - x
	elif x > wall_tile_max.x:
		dx = x - wall_tile_max.x
	var dy: int = 0
	if y < wall_tile_min.y:
		dy = wall_tile_min.y - y
	elif y > wall_tile_max.y:
		dy = y - wall_tile_max.y
	return maxi(dx, dy)


func _paint_castle_exterior() -> void:
	if tile_set == null:
		return
	var overlay := _ensure_floor_overlay()
	var ext_min_x: int = wall_tile_min.x - EXTERIOR_MARGIN_TILES
	var ext_max_x: int = wall_tile_max.x + EXTERIOR_MARGIN_TILES
	var ext_min_y: int = wall_tile_min.y - EXTERIOR_MARGIN_TILES
	var ext_max_y: int = wall_tile_max.y + EXTERIOR_MARGIN_TILES

	for y in range(ext_min_y, ext_max_y + 1):
		for x in range(ext_min_x, ext_max_x + 1):
			var dist: int = _distance_outside_wall(x, y)
			if dist <= 0:
				continue

			var tile: Vector2i = TILE_CASTLE_RAMPART
			if dist == 1:
				# Perimeter crenellated battlements with corner & spaced castle turrets
				var near_corner: bool = (x <= wall_tile_min.x or x >= wall_tile_max.x) and (y <= wall_tile_min.y or y >= wall_tile_max.y)
				var turret_interval: bool = (posmod(x, 8) == 0 and (y < wall_tile_min.y or y > wall_tile_max.y)) or (posmod(y, 8) == 0 and (x < wall_tile_min.x or x > wall_tile_max.x))
				tile = TILE_CASTLE_TURRET if (near_corner or turret_interval) else TILE_CASTLE_BATTLEMENT
			else:
				# Structured 6x5 medieval castle keep blocks separated by 1-tile stone rampart alleys
				var bx: int = posmod(x, 6)
				var by: int = posmod(y, 5)
				var block_hash: int = absi(((x / 6) * 19 + (y / 5) * 37) ^ 11) % 3
				if bx == 5 or by == 4:
					tile = TILE_CASTLE_RAMPART
				elif by == 0:
					if (bx == 0 or bx == 4) and block_hash == 0:
						tile = TILE_CASTLE_TURRET
					elif bx == 2:
						tile = TILE_CASTLE_DORMER
					else:
						tile = TILE_CASTLE_ROOF
				elif by == 1 or by == 2:
					tile = TILE_CASTLE_ROOF
				else:
					# Southern face of each building: lit arched castle windows & battlements
					tile = TILE_CASTLE_WINDOW if (bx == 1 or bx == 3) else TILE_CASTLE_BATTLEMENT

			overlay.set_cell(Vector2i(x, y), SOURCE_COURTYARD, tile)


func _paint_cave_exterior() -> void:
	if tile_set == null:
		return
	var overlay := _ensure_floor_overlay()
	var ext_min_x: int = wall_tile_min.x - EXTERIOR_MARGIN_TILES
	var ext_max_x: int = wall_tile_max.x + EXTERIOR_MARGIN_TILES
	var ext_min_y: int = wall_tile_min.y - EXTERIOR_MARGIN_TILES
	var ext_max_y: int = wall_tile_max.y + EXTERIOR_MARGIN_TILES

	for y in range(ext_min_y, ext_max_y + 1):
		for x in range(ext_min_x, ext_max_x + 1):
			var dist: int = _distance_outside_wall(x, y)
			if dist <= 0:
				continue

			var h: int = absi((x * 73 + y * 41) ^ (x * 13 - y * 29)) % 100
			var tile: Vector2i = TILE_CAVE_DEEP
			if dist == 1:
				tile = TILE_CAVE_CLIFF if h < 60 else TILE_CAVE_ROCK
			elif dist == 2:
				if h < 14:
					tile = TILE_CAVE_CRYSTAL
				elif h < 28:
					tile = TILE_CAVE_STALAGMITE
				else:
					tile = TILE_CAVE_ROCK
			else:
				if h < 8:
					tile = TILE_CAVE_CRYSTAL
				elif h < 18:
					tile = TILE_CAVE_STALAGMITE
				elif h < 24:
					tile = TILE_CAVE_MUSHROOMS
				elif h < 52:
					tile = TILE_CAVE_ROCK
				else:
					tile = TILE_CAVE_DEEP

			overlay.set_cell(Vector2i(x, y), SOURCE_CRYPT, tile)


func _spawn_landmark(tile_coord: Vector2i, texture: Texture2D, body_size: Vector2) -> void:
	if texture == null:
		return
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var local_pos: Vector2 = map_to_local(tile_coord)
	body.position = local_pos

	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	body.add_child(sprite)

	var shape_node := CollisionShape2D.new()
	var rect_shape := RectangleShape2D.new()
	rect_shape.size = body_size
	shape_node.shape = rect_shape
	shape_node.position = Vector2(0, 4)
	body.add_child(shape_node)

	add_child(body)
	landmark_nodes.append(body)

	var world_center: Vector2 = to_global(local_pos) + Vector2(0, 4)
	var padded: Vector2 = body_size + Vector2(16.0, 16.0)
	landmark_world_rects.append(Rect2(world_center - (padded * 0.5), padded))


func _stamp_rect(top_left: Vector2i, rect_size: Vector2i, source_id: int) -> void:
	for y in rect_size.y:
		for x in rect_size.x:
			var coords: Vector2i = top_left + Vector2i(x, y)
			var atlas: Vector2i = TILE_CENTER
			var is_left: bool = x == 0
			var is_right: bool = x == rect_size.x - 1
			var is_top: bool = y == 0
			var is_bottom: bool = y == rect_size.y - 1

			if is_top and is_left:
				atlas = TILE_TOP_LEFT
			elif is_top and is_right:
				atlas = TILE_TOP_RIGHT
			elif is_bottom and is_left:
				atlas = TILE_BOTTOM_LEFT
			elif is_bottom and is_right:
				atlas = TILE_BOTTOM_RIGHT
			elif is_top:
				atlas = TILE_TOP
			elif is_bottom:
				atlas = TILE_BOTTOM
			elif is_left:
				atlas = TILE_LEFT
			elif is_right:
				atlas = TILE_RIGHT
			set_cell(coords, source_id, atlas)


func _compute_playable_bounds(floor_layer: TileMapLayer) -> void:
	playable_world_rect = Rect2()
	if floor_layer == null:
		return
	var has_wall: bool = false
	var w_min := Vector2i(999999, 999999)
	var w_max := Vector2i(-999999, -999999)
	for cell in floor_layer.get_used_cells():
		var td: TileData = floor_layer.get_cell_tile_data(cell)
		if td != null and td.get_collision_polygons_count(0) > 0:
			has_wall = true
			w_min.x = min(w_min.x, cell.x)
			w_min.y = min(w_min.y, cell.y)
			w_max.x = max(w_max.x, cell.x)
			w_max.y = max(w_max.y, cell.y)
	if !has_wall:
		return
	wall_tile_min = w_min
	wall_tile_max = w_max
	playable_tile_min = w_min + Vector2i(1, 1)
	playable_tile_max = w_max - Vector2i(1, 1)
	var min_world: Vector2 = floor_layer.to_global(floor_layer.map_to_local(w_min)) + Vector2(CLEARANCE_MARGIN, CLEARANCE_MARGIN)
	var max_world: Vector2 = floor_layer.to_global(floor_layer.map_to_local(w_max)) - Vector2(CLEARANCE_MARGIN, CLEARANCE_MARGIN)
	if max_world.x > min_world.x and max_world.y > min_world.y:
		playable_world_rect = Rect2(min_world, max_world - min_world)


func has_playable_bounds() -> bool:
	return playable_world_rect.size.x > 0.0 and playable_world_rect.size.y > 0.0


func _is_blocked_at_world_point(world_pos: Vector2) -> bool:
	var obs_cell: Vector2i = local_to_map(to_local(world_pos))
	if get_cell_source_id(obs_cell) != -1:
		return true
	for rect in landmark_world_rects:
		if rect.has_point(world_pos):
			return true
	if floor_tile_layer != null:
		var floor_cell: Vector2i = floor_tile_layer.local_to_map(floor_tile_layer.to_local(world_pos))
		var td: TileData = floor_tile_layer.get_cell_tile_data(floor_cell)
		if td != null and td.get_collision_polygons_count(0) > 0:
			return true
	return false


func is_point_valid_spawn(world_pos: Vector2) -> bool:
	if has_playable_bounds() and !playable_world_rect.has_point(world_pos):
		return false
	for offset in TILE_CLEARANCE_OFFSETS:
		if _is_blocked_at_world_point(world_pos + offset):
			return false
	return true


func clamp_to_valid_spawn(world_pos: Vector2) -> Vector2:
	var clamped: Vector2 = world_pos
	if has_playable_bounds():
		clamped.x = clampf(clamped.x, playable_world_rect.position.x, playable_world_rect.end.x)
		clamped.y = clampf(clamped.y, playable_world_rect.position.y, playable_world_rect.end.y)
	if is_point_valid_spawn(clamped):
		return clamped
	for ring in range(1, 10):
		var dist: float = float(ring) * 20.0
		for i in 12:
			var candidate: Vector2 = clamped + (Vector2.RIGHT.rotated(float(i) * (TAU / 12.0)) * dist)
			if is_point_valid_spawn(candidate):
				return candidate
	return clamped
