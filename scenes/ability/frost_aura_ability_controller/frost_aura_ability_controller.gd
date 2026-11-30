extends Node

@export var frost_aura_ability_scene: PackedScene

var base_damage: float = 5.0
var additional_damage_percent: float = 1.0
var radius_multiplier: float = 1.0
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

	var stats := get_player_stats()
	var aura_scale: float = radius_multiplier * (stats.area_multiplier if stats != null else 1.0)
	var raw_damage: float = base_damage * additional_damage_percent

	var aura := frost_aura_ability_scene.instantiate() as FrostAuraAbility
	foreground_layer.add_child(aura)
	aura.global_position = player.global_position
	aura.scale = Vector2.ONE * aura_scale

	if stats != null:
		var damage_result: Dictionary = stats.roll_damage(raw_damage)
		aura.hitbox_component.damage = damage_result["damage"]
		aura.hitbox_component.is_crit = damage_result["is_crit"]
	else:
		aura.hitbox_component.damage = raw_damage
	aura.hitbox_component.source_id = "frost_aura"
	aura.hitbox_component.status_effect_type = &"slow"
	aura.hitbox_component.status_duration = 1.8
	aura.hitbox_component.status_potency = 0.55


func on_ability_upgrade_added(upgrade: AbilityUpgrade, current_upgrades: Dictionary) -> void:
	if upgrade.id == "frost_aura_damage":
		additional_damage_percent = 1.0 + (current_upgrades["frost_aura_damage"]["quantity"] * 0.25)
	elif upgrade.id == "frost_aura_radius":
		radius_multiplier = 1.0 + (current_upgrades["frost_aura_radius"]["quantity"] * 0.15)
