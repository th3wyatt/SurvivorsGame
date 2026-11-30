extends Node

const MAX_RANGE: float = 180.0
const CHAIN_RANGE: float = 110.0

@export var lightning_ability_scene: PackedScene

var base_damage: float = 16.0
var additional_damage_percent: float = 1.0
var max_targets: int = 3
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


func select_chain_targets(origin: Vector2, enemies: Array[Node], range_multiplier: float = 1.0) -> Array[Node2D]:
	var initial_range_sq: float = pow(MAX_RANGE * range_multiplier, 2)
	var chain_range_sq: float = pow(CHAIN_RANGE * range_multiplier, 2)

	var all_enemies: Array[Node2D] = []
	var initial_candidates: Array[Node2D] = []
	for node in enemies:
		if node is Node2D and is_instance_valid(node):
			var enemy := node as Node2D
			all_enemies.append(enemy)
			if enemy.global_position.distance_squared_to(origin) <= initial_range_sq:
				initial_candidates.append(enemy)

	if initial_candidates.is_empty():
		return []

	var selected: Array[Node2D] = []
	var current: Node2D = initial_candidates.pick_random()
	selected.append(current)

	while selected.size() < max_targets:
		var nearest: Node2D = null
		var nearest_dist_sq: float = chain_range_sq
		for candidate in all_enemies:
			if candidate in selected:
				continue
			var dist_sq: float = candidate.global_position.distance_squared_to(current.global_position)
			if dist_sq <= nearest_dist_sq:
				nearest_dist_sq = dist_sq
				nearest = candidate
		if nearest == null:
			break
		selected.append(nearest)
		current = nearest

	return selected


func on_timer_timeout() -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return

	var foreground_layer := get_tree().get_first_node_in_group("foreground_layer") as Node2D
	if foreground_layer == null:
		return

	var stats := get_player_stats()
	var range_multiplier: float = stats.area_multiplier if stats != null else 1.0
	var candidates: Array[Node] = get_tree().get_nodes_in_group("enemy")
	candidates.append_array(get_tree().get_nodes_in_group("destructible"))
	var targets: Array[Node2D] = select_chain_targets(player.global_position, candidates, range_multiplier)
	if targets.is_empty():
		return

	var lightning := lightning_ability_scene.instantiate() as LightningAbility
	foreground_layer.add_child(lightning)
	lightning.global_position = player.global_position

	var raw_damage: float = base_damage * additional_damage_percent
	if stats != null:
		var damage_result: Dictionary = stats.roll_damage(raw_damage)
		lightning.hitbox_component.damage = damage_result["damage"]
		lightning.hitbox_component.is_crit = damage_result["is_crit"]
	else:
		lightning.hitbox_component.damage = raw_damage

	lightning.hitbox_component.source_id = "lightning"
	lightning.strike_targets(player.global_position, targets)


func on_ability_upgrade_added(upgrade: AbilityUpgrade, current_upgrades: Dictionary) -> void:
	if upgrade.id == "lightning_damage":
		additional_damage_percent = 1.0 + (current_upgrades["lightning_damage"]["quantity"] * 0.20)
	elif upgrade.id == "lightning_chains":
		max_targets = 3 + int(current_upgrades["lightning_chains"]["quantity"])
