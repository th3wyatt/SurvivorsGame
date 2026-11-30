class_name PlayerStatsComponent
extends Node

signal stats_changed

const MIN_COOLDOWN_MULTIPLIER: float = 0.25
const MIN_WAIT_TIME: float = 0.05
const MAX_CRIT_CHANCE: float = 0.75
const MAX_ARMOR_REDUCTION: float = 0.75
const CRIT_DAMAGE_MULTIPLIER: float = 2.0

const PICKUP_RADIUS_PER_STACK: float = 0.20
const ARMOR_REDUCTION_PER_STACK: float = 0.15
const CRIT_CHANCE_PER_STACK: float = 0.08
const ATTACK_AREA_PER_STACK: float = 0.12
const COOLDOWN_REDUCTION_PER_STACK: float = 0.08
const META_DAMAGE_PER_STACK: float = 0.08
const META_PICKUP_RANGE_PER_STACK: float = 0.15

var damage_multiplier: float = 1.0
var cooldown_multiplier: float = 1.0
var area_multiplier: float = 1.0
var crit_chance: float = 0.0
var armor_reduction: float = 0.0
var base_pickup_radius_multiplier: float = 1.0
var pickup_radius_multiplier: float = 1.0


func _ready() -> void:
	apply_meta_upgrades()
	if GameEvents != null:
		GameEvents.ability_upgrade_added.connect(on_ability_upgrade_added)


func apply_meta_upgrades(character_damage_bonus: float = 0.0) -> void:
	var meta_damage_ranks: int = MetaProgression.get_upgrade_count("base_damage") if MetaProgression != null else 0
	var meta_pickup_ranks: int = MetaProgression.get_upgrade_count("pickup_range") if MetaProgression != null else 0
	damage_multiplier = 1.0 + (float(meta_damage_ranks) * META_DAMAGE_PER_STACK) + character_damage_bonus
	base_pickup_radius_multiplier = 1.0 + (float(meta_pickup_ranks) * META_PICKUP_RANGE_PER_STACK)
	pickup_radius_multiplier = base_pickup_radius_multiplier


func apply_upgrades(current_upgrades: Dictionary) -> void:
	pickup_radius_multiplier = base_pickup_radius_multiplier * (1.0 + (get_upgrade_quantity(current_upgrades, "pickup_radius") * PICKUP_RADIUS_PER_STACK))
	armor_reduction = min(get_upgrade_quantity(current_upgrades, "armor") * ARMOR_REDUCTION_PER_STACK, MAX_ARMOR_REDUCTION)
	crit_chance = min(get_upgrade_quantity(current_upgrades, "crit_chance") * CRIT_CHANCE_PER_STACK, MAX_CRIT_CHANCE)
	area_multiplier = 1.0 + (get_upgrade_quantity(current_upgrades, "attack_area") * ATTACK_AREA_PER_STACK)
	cooldown_multiplier = max(
		1.0 - (get_upgrade_quantity(current_upgrades, "cooldown_reduction") * COOLDOWN_REDUCTION_PER_STACK),
		MIN_COOLDOWN_MULTIPLIER
	)
	stats_changed.emit()


func get_upgrade_quantity(current_upgrades: Dictionary, upgrade_id: String) -> int:
	if !current_upgrades.has(upgrade_id):
		return 0
	return int(current_upgrades[upgrade_id].get("quantity", 0))


func calculate_damage_taken(raw_damage: float) -> float:
	if raw_damage <= 0.0:
		return 0.0
	var reduced_damage: float = raw_damage * (1.0 - armor_reduction)
	return max(reduced_damage, min(raw_damage, 0.25))


func roll_damage(base_damage: float, crit_roll: float = -1.0) -> Dictionary:
	var roll: float = randf() if crit_roll < 0.0 else crit_roll
	var is_crit: bool = crit_chance > 0.0 and roll < crit_chance
	var final_damage: float = base_damage * damage_multiplier * (CRIT_DAMAGE_MULTIPLIER if is_crit else 1.0)
	return {
		"damage": final_damage,
		"is_crit": is_crit
	}


func get_adjusted_wait_time(base_wait_time: float, ability_rate_multiplier: float = 1.0) -> float:
	return max(base_wait_time * ability_rate_multiplier * cooldown_multiplier, MIN_WAIT_TIME)


func on_ability_upgrade_added(_upgrade: AbilityUpgrade, current_upgrades: Dictionary) -> void:
	apply_upgrades(current_upgrades)
