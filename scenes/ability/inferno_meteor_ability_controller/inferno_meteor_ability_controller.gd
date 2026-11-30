extends Node

const MAX_RANGE: float = 300.0
const SPREAD_ANGLE_DEGREES: float = 18.0
const EVOLVED_SIZE_BONUS: float = 1.45

@export var inferno_meteor_ability_scene: PackedScene

var base_damage: float = 24.0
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


func sync_upgrades(current_upgrades: Dictionary) -> void:
	if current_upgrades.has("fireball_damage"):
		additional_damage_percent = 1.0 + (float(current_upgrades["fireball_damage"]["quantity"]) * 0.20)
	if current_upgrades.has("fireball_count"):
		projectile_count = 1 + int(current_upgrades["fireball_count"]["quantity"])
	if current_upgrades.has("fireball_size"):
		size_multiplier = 1.0 + (float(current_upgrades["fireball_size"]["quantity"]) * 0.20)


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

	var area_scale: float = EVOLVED_SIZE_BONUS * size_multiplier * (stats.area_multiplier if stats != null else 1.0)
	var raw_damage: float = base_damage * additional_damage_percent
	var half_span: float = float(projectile_count - 1) * 0.5

	for i in projectile_count:
		var angle_offset: float = deg_to_rad((float(i) - half_span) * SPREAD_ANGLE_DEGREES)
		var launch_dir: Vector2 = target_direction.rotated(angle_offset)

		var meteor := inferno_meteor_ability_scene.instantiate() as InfernoMeteorAbility
		foreground_layer.add_child(meteor)
		meteor.global_position = player.global_position
		meteor.scale = Vector2.ONE * area_scale
		meteor.launch(launch_dir)

		if stats != null:
			var damage_result: Dictionary = stats.roll_damage(raw_damage)
			meteor.hitbox_component.damage = damage_result["damage"]
			meteor.hitbox_component.is_crit = damage_result["is_crit"]
		else:
			meteor.hitbox_component.damage = raw_damage
		meteor.hitbox_component.source_id = "inferno_meteor"
		meteor.hitbox_component.knockback_force = 140.0
		meteor.hitbox_component.status_effect_type = &"burn"
		meteor.hitbox_component.status_duration = 3.5
		meteor.hitbox_component.status_potency = 5.0


func on_ability_upgrade_added(upgrade: AbilityUpgrade, current_upgrades: Dictionary) -> void:
	if upgrade.id == "fireball_damage" or upgrade.id == "fireball_count" or upgrade.id == "fireball_size":
		sync_upgrades(current_upgrades)
