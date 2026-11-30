extends Node

const SPAWN_RADIUS = 350
const BOSS_SPAWN_RADIUS = 140
const RING_SPAWN_RADIUS = 210
const SWARM_SPACING = 18.0

@export var basic_enemy_scene:PackedScene
@export var wizard_enemy_scene: PackedScene
@export var bat_enemy_scene: PackedScene
@export var ranged_enemy_scene: PackedScene
@export var charger_enemy_scene: PackedScene
@export var tank_enemy_scene: PackedScene
@export var splitter_enemy_scene: PackedScene
@export var mini_boss_enemy_scene: PackedScene
@export var boss_enemy_scene: PackedScene
@export var wave_events: Array[WaveEvent] = []
@export var arena_time_manager:Node

@onready var timer = $Timer

var base_spawn_time = 0
var enemy_table = WeightedTable.new()
var number_to_spawn = 1
var mini_boss_spawned: bool = false
var boss_spawned: bool = false
var triggered_wave_ids: Dictionary = {}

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


func spawn_mini_boss() -> Node2D:
	if mini_boss_spawned or mini_boss_enemy_scene == null:
		return null
	var player = get_tree().get_first_node_in_group("player") as Node2D
	var entities_layer = get_tree().get_first_node_in_group("entities_layer")
	if player == null or entities_layer == null:
		return null

	var mini_boss = mini_boss_enemy_scene.instantiate() as Node2D
	entities_layer.add_child(mini_boss)
	mini_boss.global_position = get_spawn_position(BOSS_SPAWN_RADIUS)
	mini_boss_spawned = true
	if GameEvents != null:
		GameEvents.emit_wave_announcement("MINI-BOSS: NECROMANCER LORD!")
	return mini_boss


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
	if GameEvents != null:
		GameEvents.emit_wave_announcement("THE CYCLOPS AWAKENS!")
	return boss


func _clamp_spawn_to_arena(origin: Vector2, desired_position: Vector2) -> Vector2:
	var query_parameters := PhysicsRayQueryParameters2D.create(origin, desired_position, 1)
	var result: Dictionary = get_tree().root.world_2d.direct_space_state.intersect_ray(query_parameters)
	if !result.is_empty():
		var hit_pos: Vector2 = result["position"]
		var back_dir: Vector2 = (origin - desired_position).normalized()
		return hit_pos + (back_dir * 20.0)
	return desired_position


func execute_wave_event(event: WaveEvent) -> Array[Node2D]:
	var spawned: Array[Node2D] = []
	if event == null or event.enemy_scene == null:
		return spawned

	var event_key: String = event.id if event.id != "" else "%s_%d" % [String(event.event_type), event.trigger_difficulty]
	if triggered_wave_ids.has(event_key):
		return spawned
	triggered_wave_ids[event_key] = true

	var player := get_tree().get_first_node_in_group("player") as Node2D
	var entities_layer = get_tree().get_first_node_in_group("entities_layer")
	if player == null or entities_layer == null:
		return spawned

	if event.warning_text != "" and GameEvents != null:
		GameEvents.emit_wave_announcement(event.warning_text)

	match event.event_type:
		&"swarm_line":
			var dir: Vector2 = Vector2.RIGHT.rotated(randf_range(0.0, TAU))
			var perp: Vector2 = Vector2(-dir.y, dir.x)
			var half_span: float = float(event.count - 1) * 0.5
			var anchor: Vector2 = get_spawn_position(SPAWN_RADIUS)
			for i in event.count:
				var offset_pos: Vector2 = anchor + (perp * ((float(i) - half_span) * SWARM_SPACING))
				var enemy := event.enemy_scene.instantiate() as Node2D
				entities_layer.add_child(enemy)
				enemy.global_position = _clamp_spawn_to_arena(player.global_position, offset_pos)
				spawned.append(enemy)
		&"encirclement_ring":
			var start_angle: float = randf_range(0.0, TAU)
			for i in event.count:
				var angle: float = start_angle + ((float(i) / float(max(event.count, 1))) * TAU)
				var desired: Vector2 = player.global_position + (Vector2.RIGHT.rotated(angle) * RING_SPAWN_RADIUS)
				var enemy := event.enemy_scene.instantiate() as Node2D
				entities_layer.add_child(enemy)
				enemy.global_position = _clamp_spawn_to_arena(player.global_position, desired)
				spawned.append(enemy)
		&"elite_pack":
			for i in event.count:
				var enemy := event.enemy_scene.instantiate() as Node2D
				entities_layer.add_child(enemy)
				enemy.global_position = get_spawn_position(BOSS_SPAWN_RADIUS + 40.0)
				_promote_to_elite(enemy)
				spawned.append(enemy)

	return spawned


func _promote_to_elite(enemy: Node2D) -> void:
	enemy.add_to_group("elite")
	var health := enemy.get_node_or_null("HealthComponent") as HealthComponent
	if health != null:
		health.max_health *= 2.0
		health.current_health = health.max_health
	var visuals := enemy.get_node_or_null("Visuals") as Node2D
	if visuals != null:
		visuals.scale *= 1.25
		var sprite := visuals.get_node_or_null("Sprite2D") as Sprite2D
		if sprite != null:
			sprite.modulate = Color(1.0, 0.88, 0.45, 1.0)
	var vial_drop := enemy.get_node_or_null("VialDropComponent")
	if vial_drop != null and "drop_percent" in vial_drop:
		vial_drop.drop_percent += 1.0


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
	elif arena_difficulty == 30 and mini_boss_enemy_scene != null:
		spawn_mini_boss()
	elif arena_difficulty == 36 and tank_enemy_scene != null:
		enemy_table.add_item(tank_enemy_scene, 6)
	elif arena_difficulty == 48 and splitter_enemy_scene != null:
		enemy_table.add_item(splitter_enemy_scene, 8)

	if (arena_difficulty % 6) == 0:
		number_to_spawn += 1

	for event in wave_events:
		if event != null and event.trigger_difficulty == arena_difficulty:
			execute_wave_event(event)
