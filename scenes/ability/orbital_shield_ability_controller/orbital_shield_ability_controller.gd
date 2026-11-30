extends Node

const BASE_RADIUS: float = 46.0
const BASE_ANGULAR_SPEED: float = 2.8
const MAX_ANGULAR_SPEED: float = 12.0

@export var orbital_shield_ability_scene: PackedScene

var base_damage: float = 9.0
var additional_damage_percent: float = 1.0
var shield_count: int = 2
var speed_multiplier: float = 1.0
var current_angle: float = 0.0
var active_shields: Array[OrbitalShieldAbility] = []


func _ready() -> void:
	$Timer.timeout.connect(on_timer_timeout)
	GameEvents.ability_upgrade_added.connect(on_ability_upgrade_added)
	var stats := get_player_stats()
	if stats != null:
		stats.stats_changed.connect(on_stats_changed)
	rebuild_shields()


func _exit_tree() -> void:
	clear_shields()


func _process(delta: float) -> void:
	if active_shields.is_empty():
		return
	current_angle = fmod(current_angle + (get_effective_angular_speed() * delta), TAU)
	update_shield_transforms()


func get_player_stats() -> PlayerStatsComponent:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return null
	return player.get_node_or_null("PlayerStatsComponent") as PlayerStatsComponent


func get_effective_angular_speed() -> float:
	var stats := get_player_stats()
	var cd_mult: float = stats.cooldown_multiplier if stats != null else 1.0
	return min((BASE_ANGULAR_SPEED * speed_multiplier) / max(cd_mult, 0.25), MAX_ANGULAR_SPEED)


func get_effective_orbit_radius() -> float:
	var stats := get_player_stats()
	var area_mult: float = stats.area_multiplier if stats != null else 1.0
	return BASE_RADIUS * (1.0 + ((area_mult - 1.0) * 0.5))


func clear_shields() -> void:
	for shield in active_shields:
		if is_instance_valid(shield):
			shield.queue_free()
	active_shields.clear()


func rebuild_shields() -> void:
	clear_shields()
	var foreground_layer := get_tree().get_first_node_in_group("foreground_layer") as Node2D
	if foreground_layer == null or orbital_shield_ability_scene == null:
		return

	for i in shield_count:
		var shield := orbital_shield_ability_scene.instantiate() as OrbitalShieldAbility
		foreground_layer.add_child(shield)
		active_shields.append(shield)

	refresh_shield_stats()
	update_shield_transforms()


func refresh_shield_stats() -> void:
	var stats := get_player_stats()
	var area_scale: float = stats.area_multiplier if stats != null else 1.0
	var raw_damage: float = base_damage * additional_damage_percent

	for shield in active_shields:
		if !is_instance_valid(shield):
			continue
		shield.scale = Vector2.ONE * area_scale
		if stats != null:
			var damage_result: Dictionary = stats.roll_damage(raw_damage)
			shield.hitbox_component.damage = damage_result["damage"]
			shield.hitbox_component.is_crit = damage_result["is_crit"]
		else:
			shield.hitbox_component.damage = raw_damage
		shield.hitbox_component.source_id = "orbital_shield"
		shield.hitbox_component.knockback_force = 125.0
		var player := get_tree().get_first_node_in_group("player") as Node2D
		if player != null:
			shield.hitbox_component.knockback_origin = player.global_position
			shield.hitbox_component.has_knockback_origin = true


func update_shield_transforms() -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null or active_shields.is_empty():
		return

	var radius: float = get_effective_orbit_radius()
	var count: int = active_shields.size()
	for i in count:
		var shield: OrbitalShieldAbility = active_shields[i]
		if !is_instance_valid(shield):
			continue
		var angle: float = current_angle + ((float(i) / float(count)) * TAU)
		shield.global_position = player.global_position + (Vector2.RIGHT.rotated(angle) * radius)
		shield.rotation = angle + (PI * 0.5)


func on_timer_timeout() -> void:
	if active_shields.size() != shield_count:
		rebuild_shields()
	else:
		refresh_shield_stats()


func on_stats_changed() -> void:
	refresh_shield_stats()
	update_shield_transforms()


func on_ability_upgrade_added(upgrade: AbilityUpgrade, current_upgrades: Dictionary) -> void:
	if upgrade.id == "orbital_shield_count":
		shield_count = 2 + int(current_upgrades["orbital_shield_count"]["quantity"])
		rebuild_shields()
	elif upgrade.id == "orbital_shield_speed":
		var qty: int = int(current_upgrades["orbital_shield_speed"]["quantity"])
		speed_multiplier = 1.0 + (qty * 0.25)
		additional_damage_percent = 1.0 + (qty * 0.10)
		refresh_shield_stats()
