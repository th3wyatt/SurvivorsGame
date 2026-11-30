extends Node

const MAX_RANGE = 150

@export var sword_ability:PackedScene

var base_damage: float = 10.0
var additional_damage_percent: float = 1.0
var rate_multiplier: float = 1.0
var base_wait_time: float = 0.0

# Called when the node enters the scene tree for the first time.
func _ready():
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
	var new_wait_time: float = stats.get_adjusted_wait_time(base_wait_time, rate_multiplier) if stats != null else max(base_wait_time * rate_multiplier, 0.05)
	if !is_equal_approx($Timer.wait_time, new_wait_time):
		$Timer.wait_time = new_wait_time
		$Timer.start()


func on_timer_timeout():
	var player = get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	
	var enemies: Array[Node] = get_tree().get_nodes_in_group("enemy")
	enemies.append_array(get_tree().get_nodes_in_group("destructible"))
	enemies = enemies.filter(func(enemy: Node2D): 
		return enemy.global_position.distance_squared_to(player.global_position) < pow(MAX_RANGE, 2)
	)
	
	if enemies.size() == 0:
		return
	
	enemies.sort_custom(func(a: Node2D, b: Node2D):
		var a_distance = a.global_position.distance_squared_to(player.global_position)
		var b_distance = b.global_position.distance_squared_to(player.global_position)
		return a_distance < b_distance
	)

	var foreground_layer = get_tree().get_first_node_in_group("foreground_layer")
	if foreground_layer == null:
		return

	var sword_instance = sword_ability.instantiate() as SwordAbility
	foreground_layer.add_child(sword_instance)
	var stats := get_player_stats()
	var raw_damage: float = base_damage * additional_damage_percent
	if stats != null:
		var damage_result: Dictionary = stats.roll_damage(raw_damage)
		sword_instance.hitbox_component.damage = damage_result["damage"]
		sword_instance.hitbox_component.is_crit = damage_result["is_crit"]
		sword_instance.scale = Vector2.ONE * stats.area_multiplier
	else:
		sword_instance.hitbox_component.damage = raw_damage
	sword_instance.hitbox_component.source_id = "sword"
	sword_instance.hitbox_component.knockback_force = 95.0
	sword_instance.hitbox_component.knockback_origin = player.global_position
	sword_instance.hitbox_component.has_knockback_origin = true
	sword_instance.global_position = enemies[0].global_position
	sword_instance.global_position += Vector2.RIGHT.rotated(randf_range(0, TAU)) * 4
	
	var enemy_direction = enemies[0].global_position - sword_instance.global_position
	sword_instance.rotation = enemy_direction.angle()
	
	
func on_ability_upgrade_added(upgrade: AbilityUpgrade, current_upgrades: Dictionary):
	if upgrade.id == "sword_rate":
		var percent_reduction = current_upgrades["sword_rate"]["quantity"] * .1
		rate_multiplier = max(1.0 - percent_reduction, 0.1)
		update_timer_wait_time()
	elif upgrade.id == "sword_damage":
		additional_damage_percent = 1 + (current_upgrades["sword_damage"]["quantity"] * .15)
	
