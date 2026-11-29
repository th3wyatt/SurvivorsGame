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


func test_passive_upgrade_removed_from_pool_at_max_quantity():
	var manager := UPGRADE_MANAGER_SCENE.instantiate()
	add_child_autofree(manager)

	var armor_upgrade: AbilityUpgrade = manager.upgrade_armor
	for i in armor_upgrade.max_quantity:
		manager.apply_upgrade(armor_upgrade)

	assert_eq(manager.current_upgrades["armor"]["quantity"], armor_upgrade.max_quantity)
	for entry in manager.upgrade_pool.items:
		assert_ne((entry["item"] as AbilityUpgrade).id, "armor")
