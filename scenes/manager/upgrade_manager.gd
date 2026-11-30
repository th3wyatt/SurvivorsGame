extends Node

const EVOLUTION_WEIGHT: int = 50
const BASE_REROLLS: int = 2
const SKIP_HEAL_AMOUNT: float = 1.0
const CHEST_BONUS_CURRENCY: int = 25
const MAX_WEAPONS: int = 3
const BASE_WEAPON_IDS: Array[String] = [
	"sword",
	"axe",
	"anvil",
	"fireball",
	"frost_aura",
	"lightning",
	"orbital_shield",
]
const WEAPON_UPGRADE_PARENT: Dictionary = {
	"sword_rate": "sword",
	"sword_damage": "sword",
	"axe_damage": "axe",
	"anvil_count": "anvil",
	"fireball_damage": "fireball",
	"fireball_count": "fireball",
	"fireball_size": "fireball",
	"frost_aura_damage": "frost_aura",
	"frost_aura_radius": "frost_aura",
	"lightning_damage": "lightning",
	"lightning_chains": "lightning",
	"orbital_shield_count": "orbital_shield",
	"orbital_shield_speed": "orbital_shield",
}
const EVOLUTION_BASE_WEAPON: Dictionary = {
	"phantom_blade": "sword",
	"inferno_meteor": "fireball",
	"tempest_storm": "lightning",
}

@export var experience_manager: Node
@export var upgrade_screen_scene: PackedScene
@export var chest_screen_scene: PackedScene
@export var level_up_screen_delay: float = 0.25

var current_upgrades = {}
var owned_weapon_ids: Array[String] = []
var upgrade_pool: WeightedTable = WeightedTable.new()
var evolutions: Array[AbilityEvolution] = []
var unlocked_evolutions: Dictionary = {}
var rerolls_remaining: int = BASE_REROLLS
var last_offered_upgrades: Array[AbilityUpgrade] = []
var active_upgrade_screen: Node = null
var _opening_upgrade_screen: bool = false
var pending_level_ups: int = 0
var pending_chests: int = 0

var upgrade_sword = preload("res://resources/upgrades/sword.tres")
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
	var starting_ability: Ability = null
	if RunConfig != null and RunConfig.selected_character != null:
		starting_ability = RunConfig.selected_character.starting_ability

	upgrade_pool.add_item(upgrade_axe, 10)
	upgrade_pool.add_item(upgrade_anvil, 10)
	upgrade_pool.add_item(upgrade_fireball, 10)
	upgrade_pool.add_item(upgrade_frost_aura, 10)
	upgrade_pool.add_item(upgrade_lightning, 10)
	upgrade_pool.add_item(upgrade_orbital_shield, 10)
	if starting_ability == null or starting_ability.id == "sword":
		owned_weapon_ids.append("sword")
		upgrade_pool.add_item(upgrade_sword_rate, 10)
		upgrade_pool.add_item(upgrade_sword_damage, 10)
	else:
		upgrade_pool.add_item(upgrade_sword, 10)
	upgrade_pool.add_item(upgrade_player_speed, 5)
	upgrade_pool.add_item(upgrade_pickup_radius, 5)
	upgrade_pool.add_item(upgrade_max_health, 5)
	upgrade_pool.add_item(upgrade_armor, 5)
	upgrade_pool.add_item(upgrade_crit_chance, 5)
	upgrade_pool.add_item(upgrade_attack_area, 5)
	upgrade_pool.add_item(upgrade_cooldown_reduction, 5)

	if starting_ability != null and starting_ability.id != "sword":
		_register_starting_ability(starting_ability)
	
	if experience_manager != null:
		experience_manager.level_up.connect(on_level_up)
	if GameEvents != null:
		GameEvents.treasure_chest_collected.connect(on_treasure_chest_collected)


func _register_starting_ability(ability: Ability) -> void:
	if ability == null:
		return
	if (ability.id in BASE_WEAPON_IDS) and !(ability.id in owned_weapon_ids):
		owned_weapon_ids.append(ability.id)
	current_upgrades[ability.id] = {
		"resource": ability,
		"quantity": 1,
	}
	for entry in upgrade_pool.items.duplicate():
		var existing := entry["item"] as AbilityUpgrade
		if existing != null and existing.id == ability.id:
			upgrade_pool.remove_item(existing)
	update_upgrade_pool(ability)


func _is_base_weapon(upgrade: AbilityUpgrade) -> bool:
	return upgrade != null and upgrade is Ability and !(upgrade is AbilityEvolution) and (upgrade.id in BASE_WEAPON_IDS)


func get_owned_weapon_count() -> int:
	return owned_weapon_ids.size()


func get_weapon_level(weapon_id: String) -> int:
	var base_id: String = EVOLUTION_BASE_WEAPON.get(weapon_id, weapon_id)
	var level: int = 1 if (base_id in owned_weapon_ids or current_upgrades.has(base_id)) else 0
	for upgrade_id in current_upgrades.keys():
		if WEAPON_UPGRADE_PARENT.get(upgrade_id, "") == base_id:
			level += int(current_upgrades[upgrade_id].get("quantity", 0))
	return level


func _lock_remaining_weapons() -> void:
	for entry in upgrade_pool.items.duplicate():
		var item := entry["item"] as AbilityUpgrade
		if _is_base_weapon(item) and !(item.id in owned_weapon_ids):
			upgrade_pool.remove_item(item)


func _sync_evolution_levels() -> void:
	for evo_id in EVOLUTION_BASE_WEAPON.keys():
		if current_upgrades.has(evo_id):
			current_upgrades[evo_id]["weapon_level"] = get_weapon_level(evo_id)


func _add_to_pool_unique(upgrade: AbilityUpgrade, weight: int) -> void:
	if upgrade == null:
		return
	for entry in upgrade_pool.items:
		var existing := entry["item"] as AbilityUpgrade
		if existing != null and existing.id == upgrade.id:
			return
	upgrade_pool.add_item(upgrade, weight)


func apply_upgrade(upgrade: AbilityUpgrade):
	if _is_base_weapon(upgrade) and !(upgrade.id in owned_weapon_ids):
		if owned_weapon_ids.size() >= MAX_WEAPONS:
			upgrade_pool.remove_item(upgrade)
			_lock_remaining_weapons()
			return
		owned_weapon_ids.append(upgrade.id)
		if owned_weapon_ids.size() >= MAX_WEAPONS:
			_lock_remaining_weapons()

	var has_upgrade = current_upgrades.has(upgrade.id)
	if has_upgrade and upgrade.max_quantity > 0 and current_upgrades[upgrade.id]["quantity"] >= upgrade.max_quantity:
		upgrade_pool.remove_item(upgrade)
		return
	if !has_upgrade:
		current_upgrades[upgrade.id] = {
			"resource": upgrade,
			"quantity": 1
		}
	else:
		current_upgrades[upgrade.id]["quantity"] += 1

	if upgrade.max_quantity > 0:
		var current_quantity = current_upgrades[upgrade.id]["quantity"]
		if current_quantity >= upgrade.max_quantity:
			upgrade_pool.remove_item(upgrade)
	_sync_evolution_levels()
	update_upgrade_pool(upgrade)
	GameEvents.emit_ability_upgrade_added(upgrade, current_upgrades)


func update_upgrade_pool(chosen_upgrade: AbilityUpgrade):
	if chosen_upgrade.id == upgrade_sword.id:
		_add_to_pool_unique(upgrade_sword_rate, 10)
		_add_to_pool_unique(upgrade_sword_damage, 10)
	elif chosen_upgrade.id == upgrade_axe.id:
		_add_to_pool_unique(upgrade_axe_damage, 10)
	elif chosen_upgrade.id == upgrade_anvil.id:
		_add_to_pool_unique(upgrade_anvil_count, 10)
	elif chosen_upgrade.id == upgrade_fireball.id:
		_add_to_pool_unique(upgrade_fireball_damage, 10)
		_add_to_pool_unique(upgrade_fireball_count, 10)
		_add_to_pool_unique(upgrade_fireball_size, 10)
	elif chosen_upgrade.id == upgrade_frost_aura.id:
		_add_to_pool_unique(upgrade_frost_aura_damage, 10)
		_add_to_pool_unique(upgrade_frost_aura_radius, 10)
	elif chosen_upgrade.id == upgrade_lightning.id:
		_add_to_pool_unique(upgrade_lightning_damage, 10)
		_add_to_pool_unique(upgrade_lightning_chains, 10)
	elif chosen_upgrade.id == upgrade_orbital_shield.id:
		_add_to_pool_unique(upgrade_orbital_shield_count, 10)
		_add_to_pool_unique(upgrade_orbital_shield_speed, 10)
	check_evolution_unlocks()


func check_evolution_unlocks() -> void:
	for evolution in evolutions:
		if unlocked_evolutions.has(evolution.id):
			continue
		if current_upgrades.has(evolution.id):
			continue
		if evolution.is_unlocked_by(current_upgrades):
			unlocked_evolutions[evolution.id] = true
			_add_to_pool_unique(evolution, EVOLUTION_WEIGHT)


func pick_upgrades(exclude_previous: Array[AbilityUpgrade] = []) -> Array[AbilityUpgrade]:
	var chosen_upgrades: Array[AbilityUpgrade] = []
	var chosen_ids: Dictionary = {}
	var preferred_exclusions: Array = []
	for prev in exclude_previous:
		if prev != null and !(prev in preferred_exclusions):
			preferred_exclusions.append(prev)

	for i in 3:
		var chosen_upgrade: AbilityUpgrade = upgrade_pool.pick_item(preferred_exclusions) as AbilityUpgrade
		if chosen_upgrade == null or chosen_ids.has(chosen_upgrade.id):
			var strict_exclusions: Array = []
			for existing in chosen_upgrades:
				strict_exclusions.append(existing)
			chosen_upgrade = upgrade_pool.pick_item(strict_exclusions) as AbilityUpgrade
		if chosen_upgrade == null or chosen_ids.has(chosen_upgrade.id):
			break
		chosen_upgrades.append(chosen_upgrade)
		chosen_ids[chosen_upgrade.id] = true
		if !(chosen_upgrade in preferred_exclusions):
			preferred_exclusions.append(chosen_upgrade)

	return chosen_upgrades


func reroll_upgrades(previous_upgrades: Array[AbilityUpgrade]) -> Array[AbilityUpgrade]:
	if rerolls_remaining <= 0:
		return []
	rerolls_remaining -= 1
	last_offered_upgrades = pick_upgrades(previous_upgrades)
	return last_offered_upgrades


func on_level_up(current_level: int):
	if (active_upgrade_screen != null and is_instance_valid(active_upgrade_screen)) or _opening_upgrade_screen:
		pending_level_ups += 1
		return
	_open_upgrade_screen()


func _open_upgrade_screen() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player != null and player.has_method("spawn_level_up_burst"):
		player.spawn_level_up_burst()
		if level_up_screen_delay > 0.0 and is_inside_tree():
			_opening_upgrade_screen = true
			await get_tree().create_timer(level_up_screen_delay, false).timeout
			_opening_upgrade_screen = false
			if !is_inside_tree() or (active_upgrade_screen != null and is_instance_valid(active_upgrade_screen)):
				return
	var upgrade_screen_instance = upgrade_screen_scene.instantiate()
	active_upgrade_screen = upgrade_screen_instance
	add_child(upgrade_screen_instance)
	last_offered_upgrades = pick_upgrades()
	upgrade_screen_instance.set_ability_upgrades(last_offered_upgrades)
	upgrade_screen_instance.set_rerolls_remaining(rerolls_remaining)
	upgrade_screen_instance.upgrade_selected.connect(on_upgrade_selected)
	upgrade_screen_instance.reroll_requested.connect(on_reroll_requested.bind(upgrade_screen_instance))
	upgrade_screen_instance.skip_requested.connect(on_skip_requested)
	upgrade_screen_instance.tree_exited.connect(on_upgrade_screen_closed)


func on_upgrade_screen_closed() -> void:
	active_upgrade_screen = null
	if pending_chests > 0:
		pending_chests -= 1
		call_deferred("_open_chest_screen")
	elif pending_level_ups > 0:
		pending_level_ups -= 1
		call_deferred("_open_upgrade_screen")


func grant_chest_rewards(reward_count: int = 2, bonus_currency: int = CHEST_BONUS_CURRENCY) -> Array[AbilityUpgrade]:
	var awarded: Array[AbilityUpgrade] = []
	var exclusions: Array = []
	for i in reward_count:
		var chosen: AbilityUpgrade = upgrade_pool.pick_item(exclusions) as AbilityUpgrade
		if chosen == null:
			chosen = upgrade_pool.pick_item() as AbilityUpgrade
		if chosen == null:
			break
		apply_upgrade(chosen)
		awarded.append(chosen)
		if !(chosen in exclusions):
			exclusions.append(chosen)
	if bonus_currency > 0 and MetaProgression != null:
		MetaProgression.add_currency(bonus_currency)
	return awarded


func on_treasure_chest_collected() -> void:
	if (active_upgrade_screen != null and is_instance_valid(active_upgrade_screen)) or _opening_upgrade_screen:
		pending_chests += 1
		return
	_open_chest_screen()


func _open_chest_screen() -> void:
	var reward_count: int = randi_range(1, 3)
	var awarded: Array[AbilityUpgrade] = grant_chest_rewards(reward_count, CHEST_BONUS_CURRENCY)
	if chest_screen_scene == null:
		return
	var chest_screen_instance := chest_screen_scene.instantiate()
	active_upgrade_screen = chest_screen_instance
	add_child(chest_screen_instance)
	chest_screen_instance.set_rewards(awarded, CHEST_BONUS_CURRENCY)
	chest_screen_instance.tree_exited.connect(on_upgrade_screen_closed)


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
