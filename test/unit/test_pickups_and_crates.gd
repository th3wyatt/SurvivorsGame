extends GutTest

var magnet_scene: PackedScene = preload("res://scenes/game_object/pickups/magnet_pickup.tscn")
var health_pickup_scene: PackedScene = preload("res://scenes/game_object/pickups/health_pickup.tscn")
var bomb_scene: PackedScene = preload("res://scenes/game_object/pickups/bomb_pickup.tscn")
var chest_scene: PackedScene = preload("res://scenes/game_object/pickups/treasure_chest.tscn")
var vial_scene: PackedScene = preload("res://scenes/game_object/experience_vial/experience_vial.tscn")
var crate_scene: PackedScene = preload("res://scenes/game_object/destructible_crate/destructible_crate.tscn")
var crate_spawner_scene: PackedScene = preload("res://scenes/manager/crate_spawner.tscn")
var player_scene: PackedScene = preload("res://scenes/game_object/player/player.tscn")
var tank_enemy_scene: PackedScene = preload("res://scenes/game_object/tank_enemy/tank_enemy.tscn")
var mini_boss_scene: PackedScene = preload("res://scenes/game_object/necromancer_mini_boss/necromancer_mini_boss.tscn")
var upgrade_manager_scene: PackedScene = preload("res://scenes/manager/upgrade_manager.tscn")

var entities_layer: Node2D
var foreground_layer: Node2D
var saved_currency: int = 0


func before_each() -> void:
	saved_currency = MetaProgression.get_currency()
	entities_layer = Node2D.new()
	entities_layer.add_to_group("entities_layer")
	add_child(entities_layer)

	foreground_layer = Node2D.new()
	foreground_layer.add_to_group("foreground_layer")
	add_child(foreground_layer)


func after_each() -> void:
	get_tree().paused = false
	MetaProgression.save_data["meta_upgrade_currency"] = saved_currency
	if is_instance_valid(entities_layer):
		entities_layer.queue_free()
	if is_instance_valid(foreground_layer):
		foreground_layer.queue_free()
	await get_tree().process_frame


func test_magnet_pulls_only_uncollected_experience_vials() -> void:
	var player := player_scene.instantiate() as Node2D
	entities_layer.add_child(player)
	player.global_position = Vector2.ZERO

	var vial_a := vial_scene.instantiate() as Node2D
	var vial_b := vial_scene.instantiate() as Node2D
	var vial_already_collecting := vial_scene.instantiate() as Node2D
	entities_layer.add_child(vial_a)
	entities_layer.add_child(vial_b)
	entities_layer.add_child(vial_already_collecting)
	vial_a.global_position = Vector2(120, 0)
	vial_b.global_position = Vector2(-120, 40)
	vial_already_collecting.global_position = Vector2(50, 50)
	vial_already_collecting.is_collecting = true

	var magnet := magnet_scene.instantiate() as MagnetPickup
	entities_layer.add_child(magnet)
	magnet.global_position = Vector2(10, 0)

	var pulled: int = magnet.collect_pickup()
	assert_eq(pulled, 2, "Magnet should pull only the 2 uncollected vials")
	assert_true(vial_a.is_collecting, "Vial A should be collecting after magnet")
	assert_true(vial_b.is_collecting, "Vial B should be collecting after magnet")
	assert_eq(magnet.collect_pickup(), 0, "Magnet should not trigger twice")


func test_health_pickup_heals_damaged_player() -> void:
	var player := player_scene.instantiate() as Node2D
	entities_layer.add_child(player)
	var hc := player.get_node("HealthComponent") as HealthComponent
	hc.damage(5.0)
	var damaged_hp: float = hc.current_health

	var potion := health_pickup_scene.instantiate() as HealthPickup
	entities_layer.add_child(potion)
	assert_true(potion.collect_pickup(), "HealthPickup should collect cleanly")
	assert_almost_eq(hc.current_health, min(hc.max_health, damaged_hp + 3.0), 0.01, "HealthPickup should restore 3 HP")


func test_bomb_pickup_damages_and_freezes_nearby_enemies_only() -> void:
	var near_enemy := tank_enemy_scene.instantiate() as Node2D
	var far_enemy := tank_enemy_scene.instantiate() as Node2D
	entities_layer.add_child(near_enemy)
	entities_layer.add_child(far_enemy)
	near_enemy.global_position = Vector2(100, 0)
	far_enemy.global_position = Vector2(800, 0)

	var near_hc := near_enemy.get_node("HealthComponent") as HealthComponent
	var far_hc := far_enemy.get_node("HealthComponent") as HealthComponent
	var near_status := near_enemy.get_node("StatusEffectComponent") as StatusEffectComponent
	var far_status := far_enemy.get_node("StatusEffectComponent") as StatusEffectComponent
	var initial_hp: float = near_hc.current_health

	var bomb := bomb_scene.instantiate() as BombPickup
	entities_layer.add_child(bomb)
	bomb.global_position = Vector2.ZERO

	var affected: int = bomb.collect_pickup()
	assert_eq(affected, 1, "Bomb should only hit the enemy within blast radius")
	assert_almost_eq(near_hc.current_health, initial_hp - bomb.blast_damage, 0.01, "Nearby enemy should take blast damage")
	assert_true(near_status.is_frozen(), "Nearby enemy should be frozen by Frost Nova")
	assert_almost_eq(far_hc.current_health, initial_hp, 0.01, "Far enemy should take no damage")
	assert_false(far_status.is_frozen(), "Far enemy should not be frozen")


func test_treasure_chest_grants_upgrades_currency_and_opens_chest_screen() -> void:
	var upgrade_manager := upgrade_manager_scene.instantiate()
	add_child(upgrade_manager)

	var currency_before: int = MetaProgression.get_currency()
	var chest := chest_scene.instantiate() as TreasureChest
	entities_layer.add_child(chest)
	assert_true(chest.collect_pickup(), "TreasureChest should emit collection event")

	assert_not_null(upgrade_manager.active_upgrade_screen, "Collecting chest should open ChestScreen")
	assert_true(upgrade_manager.active_upgrade_screen is ChestScreen, "Opened screen should be ChestScreen")
	var chest_screen := upgrade_manager.active_upgrade_screen as ChestScreen
	assert_true(get_tree().paused, "ChestScreen should pause the game")
	assert_between(chest_screen.displayed_upgrades.size(), 1, 3, "Chest should grant 1 to 3 upgrades")
	assert_eq(
		MetaProgression.get_currency(),
		currency_before + upgrade_manager.CHEST_BONUS_CURRENCY,
		"Chest should grant bonus Meta XP currency"
	)

	chest_screen.on_claim_pressed()
	assert_false(get_tree().paused, "Claiming chest rewards should unpause the game")
	upgrade_manager.queue_free()
	await get_tree().process_frame


func test_mini_boss_drops_treasure_chest_on_death() -> void:
	var mini_boss := mini_boss_scene.instantiate() as NecromancerMiniBoss
	entities_layer.add_child(mini_boss)
	mini_boss.global_position = Vector2(64, -32)

	var hc := mini_boss.get_node("HealthComponent") as HealthComponent
	hc.damage(hc.max_health + 10.0)
	await get_tree().process_frame

	var found_chest: TreasureChest = null
	for child in entities_layer.get_children():
		if child is TreasureChest:
			found_chest = child as TreasureChest
			break

	assert_not_null(found_chest, "NecromancerMiniBoss should drop a TreasureChest on death")
	if found_chest != null:
		assert_almost_eq(found_chest.global_position.x, 64.0, 0.1, "Dropped chest X should match mini-boss position")
		assert_almost_eq(found_chest.global_position.y, -32.0, 0.1, "Dropped chest Y should match mini-boss position")


func test_destructible_crate_breaks_and_drops_once() -> void:
	var crate := crate_scene.instantiate() as DestructibleCrate
	entities_layer.add_child(crate)
	crate.global_position = Vector2(40, 20)

	var drops := crate.spawn_drop(&"health")
	assert_eq(drops.size(), 1, "Crate health drop should spawn 1 HealthPickup")
	assert_true(drops[0] is HealthPickup, "Spawned drop should be a HealthPickup")
	assert_eq(crate.spawn_drop(&"health").size(), 0, "Crate should not drop twice")

	var crate_vials := crate_scene.instantiate() as DestructibleCrate
	entities_layer.add_child(crate_vials)
	var vial_drops := crate_vials.spawn_drop(&"vial_cluster")
	assert_eq(vial_drops.size(), DestructibleCrate.VIAL_CLUSTER_COUNT, "Vial cluster drop should spawn 3 vials")

	var crate_damage := crate_scene.instantiate() as DestructibleCrate
	entities_layer.add_child(crate_damage)
	var children_before: int = entities_layer.get_child_count()
	var hc := crate_damage.get_node("HealthComponent") as HealthComponent
	hc.damage(1.0)
	await get_tree().process_frame
	assert_false(is_instance_valid(crate_damage), "Taking 1 damage should break and free the crate")
	assert_gt(entities_layer.get_child_count(), children_before - 1, "Breaking crate should spawn a drop and death VFX")


func test_crate_spawner_respects_max_crate_cap() -> void:
	var player := player_scene.instantiate() as Node2D
	entities_layer.add_child(player)
	player.global_position = Vector2.ZERO

	var spawner := crate_spawner_scene.instantiate() as CrateSpawner
	spawner.spawn_starter_crates = false
	add_child(spawner)

	var spawned_count: int = 0
	for i in 10:
		var crate := spawner.spawn_crate(Vector2(100 + i * 20, 0))
		if crate != null:
			spawned_count += 1

	assert_eq(spawned_count, CrateSpawner.MAX_CRATES, "CrateSpawner should cap active crates at MAX_CRATES")
	assert_eq(get_tree().get_nodes_in_group("destructible").size(), CrateSpawner.MAX_CRATES)
	spawner.queue_free()
	await get_tree().process_frame


func test_sword_targets_destructible_crate() -> void:
	var player := player_scene.instantiate() as Node2D
	entities_layer.add_child(player)
	player.global_position = Vector2.ZERO

	var crate := crate_scene.instantiate() as DestructibleCrate
	entities_layer.add_child(crate)
	crate.global_position = Vector2(60, 0)

	var sword_controller := player.get_node("Abilities/SwordAbilityController")
	var foreground_before: int = foreground_layer.get_child_count()
	sword_controller.on_timer_timeout()

	assert_eq(foreground_layer.get_child_count(), foreground_before + 1, "Sword should spawn a slash targeting a nearby crate")
	var slash := foreground_layer.get_child(foreground_layer.get_child_count() - 1) as Node2D
	assert_lt(slash.global_position.distance_to(crate.global_position), 10.0, "Sword slash should spawn on the crate")
