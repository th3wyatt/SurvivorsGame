extends Node

const SPAWN_RADIUS = 350
const BOSS_SPAWN_RADIUS = 140

@export var basic_enemy_scene:PackedScene
@export var wizard_enemy_scene: PackedScene
@export var bat_enemy_scene: PackedScene
@export var ranged_enemy_scene: PackedScene
@export var charger_enemy_scene: PackedScene
@export var tank_enemy_scene: PackedScene
@export var splitter_enemy_scene: PackedScene
@export var boss_enemy_scene: PackedScene
@export var arena_time_manager:Node

@onready var timer = $Timer

var base_spawn_time = 0
var enemy_table = WeightedTable.new()
var number_to_spawn = 1
var boss_spawned: bool = false

# Called when the node enters the scene tree for the first time.
func _ready():
	enemy_table.add_item(basic_enemy_scene, 10)

	base_spawn_time = timer.wait_time
	timer.timeout.connect(on_timer_timeout)
	if arena_time_manager != null:
		arena_time_manager.arena_difficulty_increased.connect(on_arena_difficulty_increased)
		if arena_time_manager.has_signal("boss_phase_started"):
			arena_time_manager.boss_phase_started.connect(spawn_boss)


func get_spawn_position(radius: float = SPAWN_RADIUS) -> Vector2:
	var player = get_tree().get_first_node_in_group("player")
	if player == null:
		return Vector2.ZERO
	
	var spawn_position = Vector2.ZERO
	var random_direction = Vector2.RIGHT.rotated(randf_range(0, TAU))
	for i in 4:
		
		spawn_position = player.global_position + (random_direction * radius)
		var additional_check_offset = random_direction * 30
		var query_parameters = PhysicsRayQueryParameters2D.create(
			player.global_position, 
			spawn_position + additional_check_offset,
			1
		)
		var result = get_tree().root.world_2d.direct_space_state.intersect_ray(query_parameters)
		
		if result.is_empty():
			break
		else:
			random_direction = random_direction.rotated(deg_to_rad(90))
	
	return spawn_position


func spawn_boss() -> Node2D:
	if boss_spawned or boss_enemy_scene == null:
		return null
	var player = get_tree().get_first_node_in_group("player") as Node2D
	var entities_layer = get_tree().get_first_node_in_group("entities_layer")
	if player == null or entities_layer == null:
		return null

	var boss = boss_enemy_scene.instantiate() as Node2D
	entities_layer.add_child(boss)
	boss.global_position = get_spawn_position(BOSS_SPAWN_RADIUS)
	boss_spawned = true
	return boss


func on_timer_timeout():
	timer.start()
	
	var player = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	
	for i in number_to_spawn:
		var enemy_scene = enemy_table.pick_item()
		var enemy = enemy_scene.instantiate() as Node2D
		var entities_layer = get_tree().get_first_node_in_group("entities_layer")
		entities_layer.add_child(enemy)
		enemy.global_position = get_spawn_position()


func on_arena_difficulty_increased(arena_difficulty: int):
	var time_off = (.1 / 12) * arena_difficulty
	time_off = min(time_off, .7)
	timer.wait_time = base_spawn_time - time_off
	
	if arena_difficulty == 6:
		enemy_table.add_item(wizard_enemy_scene, 15)
	elif arena_difficulty == 12 and ranged_enemy_scene != null:
		enemy_table.add_item(ranged_enemy_scene, 10)
	elif arena_difficulty == 18:
		enemy_table.add_item(bat_enemy_scene, 8)
	elif arena_difficulty == 24 and charger_enemy_scene != null:
		enemy_table.add_item(charger_enemy_scene, 8)
	elif arena_difficulty == 36 and tank_enemy_scene != null:
		enemy_table.add_item(tank_enemy_scene, 6)
	elif arena_difficulty == 48 and splitter_enemy_scene != null:
		enemy_table.add_item(splitter_enemy_scene, 8)

	if (arena_difficulty % 6) == 0:
		number_to_spawn += 1
