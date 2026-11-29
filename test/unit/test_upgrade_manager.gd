extends GutTest

const UPGRADE_MANAGER_SCENE: PackedScene = preload("res://scenes/manager/upgrade_manager.tscn")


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

	manager.apply_upgrade(manager.upgrade_lightning)
	var after_lightning: Array[String] = get_pool_ids(manager)
	assert_does_not_have(after_lightning, "lightning")
	assert_has(after_lightning, "lightning_damage")
	assert_has(after_lightning, "lightning_chains")

	manager.apply_upgrade(manager.upgrade_orbital_shield)
	var after_shields: Array[String] = get_pool_ids(manager)
	assert_does_not_have(after_shields, "orbital_shield")
	assert_has(after_shields, "orbital_shield_count")
	assert_has(after_shields, "orbital_shield_speed")


func test_passive_upgrade_removed_from_pool_at_max_quantity():
	var manager := UPGRADE_MANAGER_SCENE.instantiate()
	add_child_autofree(manager)

	var armor_upgrade: AbilityUpgrade = manager.upgrade_armor
	for i in armor_upgrade.max_quantity:
		manager.apply_upgrade(armor_upgrade)

	assert_eq(manager.current_upgrades["armor"]["quantity"], armor_upgrade.max_quantity)
	for entry in manager.upgrade_pool.items:
		assert_ne((entry["item"] as AbilityUpgrade).id, "armor")
