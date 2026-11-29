extends Node

const EVOLUTION_WEIGHT: int = 50
const BASE_REROLLS: int = 2
const SKIP_HEAL_AMOUNT: float = 1.0

@export var experience_manager: Node
@export var upgrade_screen_scene: PackedScene

var current_upgrades = {}
var upgrade_pool: WeightedTable = WeightedTable.new()
var evolutions: Array[AbilityEvolution] = []
var unlocked_evolutions: Dictionary = {}
var rerolls_remaining: int = BASE_REROLLS
var last_offered_upgrades: Array[AbilityUpgrade] = []

var upgrade_axe = preload("res://resources/upgrades/axe.tres")
var upgrade_axe_damage = preload("res://resources/upgrades/axe_damage.tres")
var upgrade_sword_rate = preload("res://resources/upgrades/sword_rate.tres")
var upgrade_sword_damage = preload("res://resources/upgrades/sword_damage.tres")
var upgrade_player_speed = preload("res://resources/upgrades/player_speed.tres")
var upgrade_anvil = preload("res://resources/upgrades/anvil.tres")
var upgrade_anvil_count = preload("res://resources/upgrades/anvil_count.tres")
var upgrade_fireball = preload("res://resources/upgrades/fireball.tres")
var upgrade_fireball_damage = preload("res://resources/upgrades/fireball_damage.tres")
var upgrade_fireball_count = preload("res://resources/upgrades/fireball_count.tres")
var upgrade_fireball_size = preload("res://resources/upgrades/fireball_size.tres")
var upgrade_frost_aura = preload("res://resources/upgrades/frost_aura.tres")
var upgrade_frost_aura_damage = preload("res://resources/upgrades/frost_aura_damage.tres")
var upgrade_frost_aura_radius = preload("res://resources/upgrades/frost_aura_radius.tres")
var upgrade_lightning = preload("res://resources/upgrades/lightning.tres")
var upgrade_lightning_damage = preload("res://resources/upgrades/lightning_damage.tres")
var upgrade_lightning_chains = preload("res://resources/upgrades/lightning_chains.tres")
var upgrade_orbital_shield = preload("res://resources/upgrades/orbital_shield.tres")
var upgrade_orbital_shield_count = preload("res://resources/upgrades/orbital_shield_count.tres")
var upgrade_orbital_shield_speed = preload("res://resources/upgrades/orbital_shield_speed.tres")
var upgrade_pickup_radius = preload("res://resources/upgrades/pickup_radius.tres")
var upgrade_max_health = preload("res://resources/upgrades/max_health.tres")
var upgrade_armor = preload("res://resources/upgrades/armor.tres")
var upgrade_crit_chance = preload("res://resources/upgrades/crit_chance.tres")
var upgrade_attack_area = preload("res://resources/upgrades/attack_area.tres")
var upgrade_cooldown_reduction = preload("res://resources/upgrades/cooldown_reduction.tres")
var evolution_phantom_blade: AbilityEvolution = preload("res://resources/upgrades/evolutions/phantom_blade.tres")
var evolution_inferno_meteor: AbilityEvolution = preload("res://resources/upgrades/evolutions/inferno_meteor.tres")
var evolution_tempest_storm: AbilityEvolution = preload("res://resources/upgrades/evolutions/tempest_storm.tres")

func _ready():
	rerolls_remaining = BASE_REROLLS
	if MetaProgression != null:
		rerolls_remaining += int(MetaProgression.get_upgrade_count("starting_rerolls"))
	evolutions = [
		evolution_phantom_blade,
		evolution_inferno_meteor,
		evolution_tempest_storm,
	]
	upgrade_pool.add_item(upgrade_axe, 10)
	upgrade_pool.add_item(upgrade_anvil, 10)
	upgrade_pool.add_item(upgrade_fireball, 10)
	upgrade_pool.add_item(upgrade_frost_aura, 10)
	upgrade_pool.add_item(upgrade_lightning, 10)
	upgrade_pool.add_item(upgrade_orbital_shield, 10)
	upgrade_pool.add_item(upgrade_sword_rate, 10)
	upgrade_pool.add_item(upgrade_sword_damage, 10)
	upgrade_pool.add_item(upgrade_player_speed, 5)
	upgrade_pool.add_item(upgrade_pickup_radius, 5)
	upgrade_pool.add_item(upgrade_max_health, 5)
	upgrade_pool.add_item(upgrade_armor, 5)
	upgrade_pool.add_item(upgrade_crit_chance, 5)
	upgrade_pool.add_item(upgrade_attack_area, 5)
	upgrade_pool.add_item(upgrade_cooldown_reduction, 5)
	
	if experience_manager != null:
		experience_manager.level_up.connect(on_level_up)


func apply_upgrade(upgrade: AbilityUpgrade):
	var has_upgrade = current_upgrades.has(upgrade.id)
	if !has_upgrade:
		current_upgrades[upgrade.id] = {
			"resource": upgrade,
			"quantity": 1
		}
	else:
		current_upgrades[upgrade.id]["quantity"] += 1

	if upgrade.max_quantity > 0:
		var current_quantity = current_upgrades[upgrade.id]["quantity"]
		if current_quantity == upgrade.max_quantity:
			upgrade_pool.remove_item(upgrade)
	update_upgrade_pool(upgrade)
	GameEvents.emit_ability_upgrade_added(upgrade, current_upgrades)


func update_upgrade_pool(chosen_upgrade: AbilityUpgrade):
	if chosen_upgrade.id == upgrade_axe.id:
		upgrade_pool.add_item(upgrade_axe_damage, 10)
	elif chosen_upgrade.id == upgrade_anvil.id:
		upgrade_pool.add_item(upgrade_anvil_count, 10)
	elif chosen_upgrade.id == upgrade_fireball.id:
		upgrade_pool.add_item(upgrade_fireball_damage, 10)
		upgrade_pool.add_item(upgrade_fireball_count, 10)
		upgrade_pool.add_item(upgrade_fireball_size, 10)
	elif chosen_upgrade.id == upgrade_frost_aura.id:
		upgrade_pool.add_item(upgrade_frost_aura_damage, 10)
		upgrade_pool.add_item(upgrade_frost_aura_radius, 10)
	elif chosen_upgrade.id == upgrade_lightning.id:
		upgrade_pool.add_item(upgrade_lightning_damage, 10)
		upgrade_pool.add_item(upgrade_lightning_chains, 10)
	elif chosen_upgrade.id == upgrade_orbital_shield.id:
		upgrade_pool.add_item(upgrade_orbital_shield_count, 10)
		upgrade_pool.add_item(upgrade_orbital_shield_speed, 10)
	check_evolution_unlocks()


func check_evolution_unlocks() -> void:
	for evolution in evolutions:
		if unlocked_evolutions.has(evolution.id):
			continue
		if current_upgrades.has(evolution.id):
			continue
		if evolution.is_unlocked_by(current_upgrades):
			unlocked_evolutions[evolution.id] = true
			upgrade_pool.add_item(evolution, EVOLUTION_WEIGHT)


func pick_upgrades(exclude_previous: Array[AbilityUpgrade] = []) -> Array[AbilityUpgrade]:
	var chosen_upgrades: Array[AbilityUpgrade] = []
	var combined_exclusions: Array = []
	for prev in exclude_previous:
		combined_exclusions.append(prev)

	for i in 3:
		if upgrade_pool.items.size() == chosen_upgrades.size():
			break
		var chosen_upgrade: AbilityUpgrade = null
		if combined_exclusions.size() < upgrade_pool.items.size():
			chosen_upgrade = upgrade_pool.pick_item(combined_exclusions) as AbilityUpgrade
		if chosen_upgrade == null:
			chosen_upgrade = upgrade_pool.pick_item(chosen_upgrades) as AbilityUpgrade
		if chosen_upgrade == null:
			break
		chosen_upgrades.append(chosen_upgrade)
		combined_exclusions.append(chosen_upgrade)

	return chosen_upgrades


func reroll_upgrades(previous_upgrades: Array[AbilityUpgrade]) -> Array[AbilityUpgrade]:
	if rerolls_remaining <= 0:
		return []
	rerolls_remaining -= 1
	last_offered_upgrades = pick_upgrades(previous_upgrades)
	return last_offered_upgrades


func on_level_up(current_level: int):
	var upgrade_screen_instance = upgrade_screen_scene.instantiate()
	add_child(upgrade_screen_instance)
	last_offered_upgrades = pick_upgrades()
	upgrade_screen_instance.set_ability_upgrades(last_offered_upgrades)
	upgrade_screen_instance.set_rerolls_remaining(rerolls_remaining)
	upgrade_screen_instance.upgrade_selected.connect(on_upgrade_selected)
	upgrade_screen_instance.reroll_requested.connect(on_reroll_requested.bind(upgrade_screen_instance))
	upgrade_screen_instance.skip_requested.connect(on_skip_requested)


func on_upgrade_selected(upgrade: AbilityUpgrade):
	apply_upgrade(upgrade)


func on_reroll_requested(upgrade_screen_instance: Node) -> void:
	var new_upgrades: Array[AbilityUpgrade] = reroll_upgrades(last_offered_upgrades)
	if new_upgrades.is_empty():
		return
	upgrade_screen_instance.set_ability_upgrades(new_upgrades)
	upgrade_screen_instance.set_rerolls_remaining(rerolls_remaining)


func on_skip_requested() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		var health_component := player.get_node_or_null("HealthComponent") as HealthComponent
		if health_component != null:
			health_component.heal(SKIP_HEAL_AMOUNT)
