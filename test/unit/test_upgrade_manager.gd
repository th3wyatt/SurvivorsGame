extends GutTest

const UPGRADE_MANAGER_SCENE: PackedScene = preload("res://scenes/manager/upgrade_manager.tscn")
const UPGRADE_SCREEN_SCENE: PackedScene = preload("res://scenes/UI/upgrade_screen.tscn")
const PLAYER_SCENE: PackedScene = preload("res://scenes/game_object/player/player.tscn")


func after_each() -> void:
	get_tree().paused = false


func get_pool_ids(manager: Node) -> Array[String]:
	var pool_ids: Array[String] = []
	for entry in manager.upgrade_pool.items:
		var upgrade := entry["item"] as AbilityUpgrade
		pool_ids.append(upgrade.id)
	return pool_ids


func test_all_new_passive_upgrades_registered_in_pool():
	var manager := UPGRADE_MANAGER_SCENE.instantiate()
	add_child_autofree(manager)

	var pool_ids: Array[String] = get_pool_ids(manager)
	for expected_id in ["pickup_radius", "max_health", "armor", "crit_chance", "attack_area", "cooldown_reduction"]:
		assert_has(pool_ids, expected_id)


func test_new_abilities_unlock_dependent_upgrades():
	var manager := UPGRADE_MANAGER_SCENE.instantiate()
	add_child_autofree(manager)

	var initial_ids: Array[String] = get_pool_ids(manager)
	for ability_id in ["fireball", "frost_aura", "lightning", "orbital_shield"]:
		assert_has(initial_ids, ability_id)
	for child_id in [
		"fireball_damage", "fireball_count", "fireball_size",
		"frost_aura_damage", "frost_aura_radius",
		"lightning_damage", "lightning_chains",
		"orbital_shield_count", "orbital_shield_speed"
	]:
		assert_does_not_have(initial_ids, child_id)

	manager.apply_upgrade(manager.upgrade_fireball)
	var after_fireball: Array[String] = get_pool_ids(manager)
	assert_does_not_have(after_fireball, "fireball")
	assert_has(after_fireball, "fireball_damage")
	assert_has(after_fireball, "fireball_count")
	assert_has(after_fireball, "fireball_size")

	manager.apply_upgrade(manager.upgrade_frost_aura)
	var after_frost: Array[String] = get_pool_ids(manager)
	assert_does_not_have(after_frost, "frost_aura")
	assert_has(after_frost, "frost_aura_damage")
	assert_has(after_frost, "frost_aura_radius")

	# Test remaining weapon families on a fresh manager so we stay within the 3-weapon cap
	var manager2 := UPGRADE_MANAGER_SCENE.instantiate()
	add_child_autofree(manager2)

	manager2.apply_upgrade(manager2.upgrade_lightning)
	var after_lightning: Array[String] = get_pool_ids(manager2)
	assert_does_not_have(after_lightning, "lightning")
	assert_has(after_lightning, "lightning_damage")
	assert_has(after_lightning, "lightning_chains")

	manager2.apply_upgrade(manager2.upgrade_orbital_shield)
	var after_shields: Array[String] = get_pool_ids(manager2)
	assert_does_not_have(after_shields, "orbital_shield")
	assert_has(after_shields, "orbital_shield_count")
	assert_has(after_shields, "orbital_shield_speed")


func test_three_weapon_cap_locks_other_weapons_but_allows_evolutions_and_carries_level() -> void:
	var manager := UPGRADE_MANAGER_SCENE.instantiate()
	add_child_autofree(manager)

	# Starts with Sword (1/3)
	assert_eq(manager.get_owned_weapon_count(), 1)
	manager.apply_upgrade(manager.upgrade_fireball) # 2/3
	assert_eq(manager.get_owned_weapon_count(), 2)
	assert_has(get_pool_ids(manager), "axe", "Other weapons stay available before reaching 3 weapons")

	manager.apply_upgrade(manager.upgrade_lightning) # 3/3 -> cap reached!
	assert_eq(manager.get_owned_weapon_count(), 3)
	var locked_pool: Array[String] = get_pool_ids(manager)
	for locked_id in ["axe", "anvil", "frost_aura", "orbital_shield"]:
		assert_does_not_have(locked_pool, locked_id, "%s must be locked out at 3-weapon cap" % locked_id)

	# Direct application of a 4th base weapon must be blocked
	manager.apply_upgrade(manager.upgrade_axe)
	assert_false(manager.current_upgrades.has("axe"))
	assert_eq(manager.get_owned_weapon_count(), 3)

	# Evolutions are NOT affected by the 3-weapon cap and carry over the base weapon's level
	for _i in 3:
		manager.apply_upgrade(manager.upgrade_sword_rate)
	manager.apply_upgrade(manager.upgrade_sword_damage)
	assert_eq(manager.get_weapon_level("sword"), 5)
	assert_has(get_pool_ids(manager), "phantom_blade", "Evolution must still unlock at 3-weapon cap")

	manager.apply_upgrade(manager.evolution_phantom_blade)
	assert_true(manager.current_upgrades.has("phantom_blade"))
	assert_eq(manager.current_upgrades["phantom_blade"]["weapon_level"], 5, "Evolution should carry over base weapon level")
	assert_eq(manager.get_weapon_level("phantom_blade"), 5)

	# Subsequent sub-upgrades continue advancing the evolved weapon's tracked level
	manager.apply_upgrade(manager.upgrade_sword_damage)
	assert_eq(manager.current_upgrades["phantom_blade"]["weapon_level"], 6)
	assert_eq(manager.get_weapon_level("phantom_blade"), 6)


func test_passive_upgrade_removed_from_pool_at_max_quantity():
	var manager := UPGRADE_MANAGER_SCENE.instantiate()
	add_child_autofree(manager)

	var armor_upgrade: AbilityUpgrade = manager.upgrade_armor
	for i in armor_upgrade.max_quantity:
		manager.apply_upgrade(armor_upgrade)

	assert_eq(manager.current_upgrades["armor"]["quantity"], armor_upgrade.max_quantity)
	for entry in manager.upgrade_pool.items:
		assert_ne((entry["item"] as AbilityUpgrade).id, "armor")


func test_reroll_decrements_count_excludes_previous_and_returns_unique_cards():
	var manager := UPGRADE_MANAGER_SCENE.instantiate()
	add_child_autofree(manager)

	assert_eq(manager.rerolls_remaining, 2)
	var first_roll: Array[AbilityUpgrade] = manager.pick_upgrades()
	assert_eq(first_roll.size(), 3)

	var second_roll: Array[AbilityUpgrade] = manager.reroll_upgrades(first_roll)
	assert_eq(manager.rerolls_remaining, 1)
	assert_eq(second_roll.size(), 3)

	var seen_ids: Dictionary = {}
	for u in second_roll:
		assert_false(seen_ids.has(u.id))
		seen_ids[u.id] = true
		assert_does_not_have(first_roll, u)

	manager.reroll_upgrades(second_roll)
	assert_eq(manager.rerolls_remaining, 0)
	var exhausted_roll: Array[AbilityUpgrade] = manager.reroll_upgrades(second_roll)
	assert_eq(exhausted_roll.size(), 0)
	assert_eq(manager.rerolls_remaining, 0)


func test_upgrade_screen_reroll_updates_cards_and_disables_button_at_zero():
	var manager := UPGRADE_MANAGER_SCENE.instantiate()
	add_child_autofree(manager)
	manager.rerolls_remaining = 1

	var screen: Node = UPGRADE_SCREEN_SCENE.instantiate()
	add_child_autofree(screen)

	manager.last_offered_upgrades = manager.pick_upgrades()
	screen.set_ability_upgrades(manager.last_offered_upgrades)
	screen.set_rerolls_remaining(manager.rerolls_remaining)
	assert_eq(screen.card_container.get_child_count(), 3)
	assert_eq(screen.reroll_button.text, "Reroll (1)")
	assert_false(screen.reroll_button.disabled)

	manager.on_reroll_requested(screen)
	assert_eq(screen.card_container.get_child_count(), 3)
	assert_eq(screen.reroll_button.text, "Reroll (0)")
	assert_true(screen.reroll_button.disabled)
	await get_tree().process_frame


func test_skip_heals_player_and_applies_no_upgrade():
	var player: Node = PLAYER_SCENE.instantiate()
	add_child_autofree(player)
	player.health_component.damage(3.0)
	var hp_before: float = player.health_component.current_health

	var manager := UPGRADE_MANAGER_SCENE.instantiate()
	add_child_autofree(manager)

	manager.on_skip_requested()
	assert_almost_eq(player.health_component.current_health, hp_before + 1.0, 0.001)
	assert_eq(manager.current_upgrades.size(), 0)


func test_pick_upgrades_never_returns_duplicates_even_under_small_pool_or_repeated_adds():
	var manager := UPGRADE_MANAGER_SCENE.instantiate()
	add_child_autofree(manager)

	# Repeatedly applying maxed unlock must not duplicate follow-ups in pool
	manager.apply_upgrade(manager.upgrade_fireball)
	manager.apply_upgrade(manager.upgrade_fireball)

	var seen_pool_ids: Dictionary = {}
	for entry in manager.upgrade_pool.items:
		var u := entry["item"] as AbilityUpgrade
		assert_false(seen_pool_ids.has(u.id))
		seen_pool_ids[u.id] = true

	# Stress test 200 rolls + rerolls across full and tiny pools
	var previous: Array[AbilityUpgrade] = []
	for _i in 200:
		var roll: Array[AbilityUpgrade] = manager.pick_upgrades(previous)
		var roll_ids: Dictionary = {}
		for u in roll:
			assert_false(roll_ids.has(u.id))
			roll_ids[u.id] = true
		previous = roll

	# Shrink pool to 4 items and reroll against 3 excluded items
	while manager.upgrade_pool.items.size() > 4:
		manager.upgrade_pool.remove_item(manager.upgrade_pool.items[0]["item"])
	var small_first: Array[AbilityUpgrade] = manager.pick_upgrades()
	for _j in 50:
		var small_reroll: Array[AbilityUpgrade] = manager.pick_upgrades(small_first)
		assert_eq(small_reroll.size(), 3)
		var ids: Dictionary = {}
		for u in small_reroll:
			assert_false(ids.has(u.id))
			ids[u.id] = true
		small_first = small_reroll
