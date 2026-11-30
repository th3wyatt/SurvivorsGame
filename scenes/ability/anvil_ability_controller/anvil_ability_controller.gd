extends Node


const BASE_RANGE = 100
const BASE_DAMAGE = 30

@export var anvil_ability_scene:PackedScene

var base_wait_time: float = 0.0
var anvil_count: int = 0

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
	var new_wait_time: float = stats.get_adjusted_wait_time(base_wait_time) if stats != null else max(base_wait_time, 0.05)
	if !is_equal_approx($Timer.wait_time, new_wait_time):
		$Timer.wait_time = new_wait_time
		$Timer.start()


func on_timer_timeout():
	var player = get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	var foreground_layer = get_tree().get_first_node_in_group("foreground_layer")
	if foreground_layer == null:
		return
	var stats := get_player_stats()
	var direction = Vector2.RIGHT.rotated(randf_range(0, TAU))
	var additonal_rotation_degrees = 360.0 / (anvil_count + 1)
	var anvil_distance = randf_range(0, BASE_RANGE)
	for i in anvil_count + 1:
		var adjusted_direction = direction.rotated(deg_to_rad(i * additonal_rotation_degrees)) 
		var spawn_position = player.global_position + (adjusted_direction * anvil_distance)
		
		var query_parameters = PhysicsRayQueryParameters2D.create(
				player.global_position, 
				spawn_position,
				1
			)
		var result = get_tree().root.world_2d.direct_space_state.intersect_ray(query_parameters)
		if !result.is_empty():
			spawn_position = result["position"]
			
		var anvil_ability = anvil_ability_scene.instantiate()
		foreground_layer.add_child(anvil_ability)
		anvil_ability.global_position = spawn_position
		if stats != null:
			var damage_result: Dictionary = stats.roll_damage(BASE_DAMAGE)
			anvil_ability.hit_box_component.damage = damage_result["damage"]
			anvil_ability.hit_box_component.is_crit = damage_result["is_crit"]
			anvil_ability.scale = Vector2.ONE * stats.area_multiplier
		else:
			anvil_ability.hit_box_component.damage = BASE_DAMAGE
		anvil_ability.hit_box_component.source_id = "anvil"
		anvil_ability.hit_box_component.knockback_force = 155.0
		anvil_ability.emit_impact_shake = (i == 0)
	

func on_ability_upgrade_added(upgrade: AbilityUpgrade, current_upgrades: Dictionary):
	if upgrade.id == "anvil_count":
		anvil_count = current_upgrades["anvil_count"]["quantity"] 
	
