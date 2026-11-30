class_name CrateSpawner
extends Node

const MAX_CRATES: int = 6
const MIN_RADIUS: float = 140.0
const MAX_RADIUS: float = 260.0
const INITIAL_CRATES: int = 2

@export var crate_scene: PackedScene
@export var spawn_starter_crates: bool = true

@onready var timer: Timer = $Timer


func _ready() -> void:
	timer.timeout.connect(on_timer_timeout)
	if spawn_starter_crates:
		call_deferred("_spawn_initial_crates")


func _spawn_initial_crates() -> void:
	for i in INITIAL_CRATES:
		spawn_crate()


func get_spawn_position() -> Vector2:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return Vector2.ZERO

	var arena_obstacles := get_tree().get_first_node_in_group("arena_obstacles") as ArenaObstacles
	if arena_obstacles != null and arena_obstacles.has_playable_bounds():
		var base_angle: float = randf_range(0.0, TAU)
		for i in 16:
			var direction: Vector2 = Vector2.RIGHT.rotated(base_angle + (float(i) * (TAU / 16.0)))
			var radius: float = randf_range(MIN_RADIUS, MAX_RADIUS)
			var candidate: Vector2 = player.global_position + (direction * radius)
			if arena_obstacles.is_point_valid_spawn(candidate):
				return candidate
		return arena_obstacles.clamp_to_valid_spawn(player.global_position)

	var fallback_position: Vector2 = player.global_position + (Vector2.RIGHT * MIN_RADIUS)
	var base_angle: float = randf_range(0.0, TAU)
	for i in 8:
		var direction: Vector2 = Vector2.RIGHT.rotated(base_angle + (float(i) * (TAU / 8.0)))
		var radius: float = randf_range(MIN_RADIUS, MAX_RADIUS)
		var candidate: Vector2 = player.global_position + (direction * radius)
		var query := PhysicsRayQueryParameters2D.create(
			player.global_position,
			candidate + (direction * 24.0),
			1
		)
		var result: Dictionary = get_tree().root.world_2d.direct_space_state.intersect_ray(query)
		if result.is_empty():
			return candidate
		var hit_pos: Vector2 = result["position"]
		fallback_position = hit_pos - (direction * 20.0)

	return fallback_position


func spawn_crate(override_position: Vector2 = Vector2.INF) -> Node2D:
	if crate_scene == null:
		return null
	if get_tree().get_nodes_in_group("destructible").size() >= MAX_CRATES:
		return null
	var entities_layer := get_tree().get_first_node_in_group("entities_layer")
	if entities_layer == null:
		return null

	var crate := crate_scene.instantiate() as Node2D
	entities_layer.add_child(crate)
	if override_position != Vector2.INF:
		crate.global_position = override_position
	else:
		crate.global_position = get_spawn_position()
	return crate


func on_timer_timeout() -> void:
	spawn_crate()
