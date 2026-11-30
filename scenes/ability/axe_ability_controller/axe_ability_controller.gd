extends Node

@export var axe_ability_scene: PackedScene

var base_damage: float = 15.0
var additional_damage_percent: float = 1.0
var base_wait_time: float = 0.0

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
	var new_wait_time: float = stats.get_adjusted_wait_time(base_wait_time) if stats != null else max(base_wait_time, 0.05)
	if !is_equal_approx($Timer.wait_time, new_wait_time):
		$Timer.wait_time = new_wait_time
		$Timer.start()


func on_timer_timeout():
	var player = get_tree().get_first_node_in_group("player") as Node2D 
	if player == null:
		return
		
	var foreground = get_tree().get_first_node_in_group("foreground_layer") as Node2D
	if foreground == null:
		return
		
	var axe_instance = axe_ability_scene.instantiate() as Node2D
	foreground.add_child(axe_instance)
	axe_instance.global_position = player.global_position
	var stats := get_player_stats()
	var raw_damage: float = base_damage * additional_damage_percent
	if stats != null:
		var damage_result: Dictionary = stats.roll_damage(raw_damage)
		axe_instance.hitbox_component.damage = damage_result["damage"]
		axe_instance.hitbox_component.is_crit = damage_result["is_crit"]
		axe_instance.scale = Vector2.ONE * stats.area_multiplier
	else:
		axe_instance.hitbox_component.damage = raw_damage
	axe_instance.hitbox_component.source_id = "axe"
	axe_instance.hitbox_component.knockback_force = 110.0
	

func on_ability_upgrade_added(upgrade: AbilityUpgrade, current_upgrades: Dictionary):
	if upgrade.id == "axe_damage":
		additional_damage_percent = 1 + (current_upgrades["axe_damage"]["quantity"] * .1)
