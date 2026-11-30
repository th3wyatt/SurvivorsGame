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
	var player = get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return Vector2.ZERO

	var arena_obstacles := get_tree().get_first_node_in_group("arena_obstacles") as ArenaObstacles
	if arena_obstacles != null and arena_obstacles.has_playable_bounds():
		return _get_validated_arena_spawn(player.global_position, radius, arena_obstacles)

	var spawn_position = player.global_position
	var random_direction = Vector2.RIGHT.rotated(randf_range(0, TAU))
	for i in 8:
		var candidate: Vector2 = player.global_position + (random_direction * radius)
		var additional_check_offset = random_direction * 30
		var query_parameters = PhysicsRayQueryParameters2D.create(
			player.global_position,
			candidate + additional_check_offset,
			1
		)
		var result = get_tree().root.world_2d.direct_space_state.intersect_ray(query_parameters)
		if result.is_empty():
			return candidate
		var hit_pos: Vector2 = result["position"]
		spawn_position = hit_pos - (random_direction * 20.0)
		random_direction = random_direction.rotated(TAU / 8.0)

	return spawn_position


func _get_validated_arena_spawn(origin: Vector2, radius: float, arena_obstacles: ArenaObstacles) -> Vector2:
	var base_angle: float = randf_range(0.0, TAU)
	var radius_scales: Array[float] = [1.0, 0.8, 0.6, 0.4]
	for scale in radius_scales:
		var r: float = radius * scale
		for i in 16:
			var angle: float = base_angle + (float(i) * (TAU / 16.0))
			var candidate: Vector2 = origin + (Vector2.RIGHT.rotated(angle) * r)
			if arena_obstacles.is_point_valid_spawn(candidate):
				return candidate
	return arena_obstacles.clamp_to_valid_spawn(origin)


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
	_apply_run_scaling(mini_boss)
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
	_apply_run_scaling(boss)
	boss_spawned = true
	if GameEvents != null:
		GameEvents.emit_wave_announcement("THE CYCLOPS AWAKENS!")
	return boss


func _clamp_spawn_to_arena(origin: Vector2, desired_position: Vector2) -> Vector2:
	var arena_obstacles := get_tree().get_first_node_in_group("arena_obstacles") as ArenaObstacles
	if arena_obstacles != null and arena_obstacles.has_playable_bounds():
		return arena_obstacles.clamp_to_valid_spawn(desired_position)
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
				_apply_run_scaling(enemy)
				spawned.append(enemy)
		&"encirclement_ring":
			var start_angle: float = randf_range(0.0, TAU)
			for i in event.count:
				var angle: float = start_angle + ((float(i) / float(max(event.count, 1))) * TAU)
				var desired: Vector2 = player.global_position + (Vector2.RIGHT.rotated(angle) * RING_SPAWN_RADIUS)
				var enemy := event.enemy_scene.instantiate() as Node2D
				entities_layer.add_child(enemy)
				enemy.global_position = _clamp_spawn_to_arena(player.global_position, desired)
				_apply_run_scaling(enemy)
				spawned.append(enemy)
		&"elite_pack":
			for i in event.count:
				var enemy := event.enemy_scene.instantiate() as Node2D
				entities_layer.add_child(enemy)
				enemy.global_position = get_spawn_position(BOSS_SPAWN_RADIUS + 40.0)
				_apply_run_scaling(enemy)
				_promote_to_elite(enemy)
				spawned.append(enemy)

	return spawned


func get_enemy_hp_multiplier() -> float:
	var mult: float = RunConfig.get_enemy_hp_multiplier() if RunConfig != null else 1.0
	if arena_time_manager != null and arena_time_manager.has_method("get_endless_hp_multiplier"):
		mult *= float(arena_time_manager.get_endless_hp_multiplier())
	return mult


func get_enemy_speed_multiplier() -> float:
	return RunConfig.get_enemy_speed_multiplier() if RunConfig != null else 1.0


func _apply_run_scaling(enemy: Node2D) -> void:
	if enemy == null:
		return
	var hp_mult: float = get_enemy_hp_multiplier()
	if !is_equal_approx(hp_mult, 1.0):
		var health := enemy.get_node_or_null("HealthComponent") as HealthComponent
		if health != null:
			health.max_health *= hp_mult
			health.current_health = health.max_health
	var speed_mult: float = get_enemy_speed_multiplier()
	if !is_equal_approx(speed_mult, 1.0):
		var vel := enemy.get_node_or_null("VelocityComponent")
		if vel != null and "max_speed" in vel:
			vel.max_speed = int(round(float(vel.max_speed) * speed_mult))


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
		_apply_run_scaling(enemy)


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

	if arena_time_manager != null and "is_endless" in arena_time_manager and arena_time_manager.is_endless and (arena_difficulty % 12) == 0:
		_spawn_endless_elite_surge()


func _spawn_endless_elite_surge() -> void:
	var entities_layer = get_tree().get_first_node_in_group("entities_layer")
	if entities_layer == null:
		return
	if GameEvents != null:
		GameEvents.emit_wave_announcement("ENDLESS ELITE SURGE!")
	for i in 3:
		var enemy_scene = enemy_table.pick_item()
		if enemy_scene == null:
			continue
		var enemy := enemy_scene.instantiate() as Node2D
		entities_layer.add_child(enemy)
		enemy.global_position = get_spawn_position(BOSS_SPAWN_RADIUS + 40.0)
		_apply_run_scaling(enemy)
		_promote_to_elite(enemy)
