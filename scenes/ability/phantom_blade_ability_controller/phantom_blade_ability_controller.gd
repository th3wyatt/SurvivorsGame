extends Node

const MAX_RANGE: float = 190.0
const EVOLVED_SCALE_BONUS: float = 1.35

@export var sword_ability: PackedScene

var base_damage: float = 18.0
var additional_damage_percent: float = 1.0
var rate_multiplier: float = 1.0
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
	if current_upgrades.has("sword_rate"):
		var percent_reduction: float = float(current_upgrades["sword_rate"]["quantity"]) * 0.1
		rate_multiplier = max(1.0 - percent_reduction, 0.1)
	if current_upgrades.has("sword_damage"):
		additional_damage_percent = 1.0 + (float(current_upgrades["sword_damage"]["quantity"]) * 0.15)
	update_timer_wait_time()


func get_player_stats() -> PlayerStatsComponent:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return null
	return player.get_node_or_null("PlayerStatsComponent") as PlayerStatsComponent


func update_timer_wait_time() -> void:
	var stats := get_player_stats()
	var new_wait_time: float = stats.get_adjusted_wait_time(base_wait_time, rate_multiplier) if stats != null else max(base_wait_time * rate_multiplier, 0.05)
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

	var primary_target := enemies[0] as Node2D
	var secondary_pos: Vector2 = (enemies[1] as Node2D).global_position if enemies.size() > 1 else (player.global_position - (primary_target.global_position - player.global_position))

	_spawn_phantom_slash(foreground_layer, primary_target.global_position, (primary_target.global_position - player.global_position).angle())
	_spawn_phantom_slash(foreground_layer, secondary_pos, (secondary_pos - player.global_position).angle())


func _spawn_phantom_slash(foreground_layer: Node2D, target_pos: Vector2, slash_angle: float) -> void:
	var sword_instance := sword_ability.instantiate() as SwordAbility
	foreground_layer.add_child(sword_instance)

	var stats := get_player_stats()
	var raw_damage: float = base_damage * additional_damage_percent
	var area_scale: float = EVOLVED_SCALE_BONUS * (stats.area_multiplier if stats != null else 1.0)
	if stats != null:
		var damage_result: Dictionary = stats.roll_damage(raw_damage)
		sword_instance.hitbox_component.damage = damage_result["damage"]
		sword_instance.hitbox_component.is_crit = damage_result["is_crit"]
	else:
		sword_instance.hitbox_component.damage = raw_damage
	var player := get_tree().get_first_node_in_group("player") as Node2D
	sword_instance.hitbox_component.source_id = "phantom_blade"
	sword_instance.hitbox_component.knockback_force = 135.0
	if player != null:
		sword_instance.hitbox_component.knockback_origin = player.global_position
		sword_instance.hitbox_component.has_knockback_origin = true

	sword_instance.scale = Vector2.ONE * area_scale
	sword_instance.modulate = Color(0.55, 0.95, 1.0, 1.0)
	sword_instance.global_position = target_pos + (Vector2.RIGHT.rotated(randf_range(0.0, TAU)) * 4.0)
	sword_instance.rotation = slash_angle


func on_ability_upgrade_added(upgrade: AbilityUpgrade, current_upgrades: Dictionary) -> void:
	if upgrade.id == "sword_rate" or upgrade.id == "sword_damage":
		sync_upgrades(current_upgrades)
