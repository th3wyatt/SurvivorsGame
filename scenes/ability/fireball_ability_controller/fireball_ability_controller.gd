extends Node

const MAX_RANGE: float = 260.0
const SPREAD_ANGLE_DEGREES: float = 14.0

@export var fireball_ability_scene: PackedScene

var base_damage: float = 14.0
var additional_damage_percent: float = 1.0
var projectile_count: int = 1
var size_multiplier: float = 1.0
var base_wait_time: float = 0.0


func _ready() -> void:
	base_wait_time = $Timer.wait_time
	$Timer.timeout.connect(on_timer_timeout)
	GameEvents.ability_upgrade_added.connect(on_ability_upgrade_added)
	var stats := get_player_stats()
	if stats != null:
		stats.stats_changed.connect(update_timer_wait_time)
	update_timer_wait_time()


func get_player_stats() -> PlayerStatsComponent:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return null
	return player.get_node_or_null("PlayerStatsComponent") as PlayerStatsComponent


func update_timer_wait_time() -> void:
	var stats := get_player_stats()
	var new_wait_time: float = stats.get_adjusted_wait_time(base_wait_time) if stats != null else max(base_wait_time, 0.05)
	if !is_equal_approx($Timer.wait_time, new_wait_time):
		$Timer.wait_time = new_wait_time
		$Timer.start()


func on_timer_timeout() -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return

	var foreground_layer := get_tree().get_first_node_in_group("foreground_layer") as Node2D
	if foreground_layer == null:
		return

	var enemies: Array[Node] = get_tree().get_nodes_in_group("enemy")
	enemies.append_array(get_tree().get_nodes_in_group("destructible"))
	enemies = enemies.filter(func(enemy: Node):
		return enemy is Node2D and (enemy as Node2D).global_position.distance_squared_to(player.global_position) < pow(MAX_RANGE, 2)
	)
	if enemies.is_empty():
		return

	enemies.sort_custom(func(a: Node, b: Node):
		var a_dist: float = (a as Node2D).global_position.distance_squared_to(player.global_position)
		var b_dist: float = (b as Node2D).global_position.distance_squared_to(player.global_position)
		return a_dist < b_dist
	)

	var stats := get_player_stats()
	var target_direction: Vector2 = ((enemies[0] as Node2D).global_position - player.global_position).normalized()
	if target_direction == Vector2.ZERO:
		target_direction = Vector2.RIGHT

	var area_scale: float = size_multiplier * (stats.area_multiplier if stats != null else 1.0)
	var raw_damage: float = base_damage * additional_damage_percent
	var half_span: float = float(projectile_count - 1) * 0.5

	for i in projectile_count:
		var angle_offset: float = deg_to_rad((float(i) - half_span) * SPREAD_ANGLE_DEGREES)
		var launch_dir: Vector2 = target_direction.rotated(angle_offset)

		var fireball := fireball_ability_scene.instantiate() as FireballAbility
		foreground_layer.add_child(fireball)
		fireball.global_position = player.global_position
		fireball.scale = Vector2.ONE * area_scale
		fireball.launch(launch_dir)

		if stats != null:
			var damage_result: Dictionary = stats.roll_damage(raw_damage)
			fireball.hitbox_component.damage = damage_result["damage"]
			fireball.hitbox_component.is_crit = damage_result["is_crit"]
		else:
			fireball.hitbox_component.damage = raw_damage
		fireball.hitbox_component.source_id = "fireball"
		fireball.hitbox_component.knockback_force = 115.0
		fireball.hitbox_component.status_effect_type = &"burn"
		fireball.hitbox_component.status_duration = 2.5
		fireball.hitbox_component.status_potency = 3.0


func on_ability_upgrade_added(upgrade: AbilityUpgrade, current_upgrades: Dictionary) -> void:
	if upgrade.id == "fireball_damage":
		additional_damage_percent = 1.0 + (current_upgrades["fireball_damage"]["quantity"] * 0.20)
	elif upgrade.id == "fireball_count":
		projectile_count = 1 + int(current_upgrades["fireball_count"]["quantity"])
	elif upgrade.id == "fireball_size":
		size_multiplier = 1.0 + (current_upgrades["fireball_size"]["quantity"] * 0.20)
