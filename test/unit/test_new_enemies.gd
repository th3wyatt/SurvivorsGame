extends GutTest

const PLAYER_SCENE: PackedScene = preload("res://scenes/game_object/player/player.tscn")
const ENEMY_MANAGER_SCENE: PackedScene = preload("res://scenes/manager/enemy_manager.tscn")
const RANGED_SCENE: PackedScene = preload("res://scenes/game_object/ranged_enemy/ranged_enemy.tscn")
const CHARGER_SCENE: PackedScene = preload("res://scenes/game_object/charger_enemy/charger_enemy.tscn")
const TANK_SCENE: PackedScene = preload("res://scenes/game_object/tank_enemy/tank_enemy.tscn")
const SPLITTER_SCENE: PackedScene = preload("res://scenes/game_object/splitter_enemy/splitter_enemy.tscn")
const WIZARD_SCENE: PackedScene = preload("res://scenes/game_object/wizard_enemy/wizard_enemy.tscn")
const BAT_SCENE: PackedScene = preload("res://scenes/game_object/bat_enemy/bat_enemy.tscn")
const BASIC_SCENE: PackedScene = preload("res://scenes/game_object/basic_enemy/basic_enemy.tscn")
const ARMOR_UPGRADE: AbilityUpgrade = preload("res://resources/upgrades/armor.tres")


func test_ranged_enemy_fires_projectile_and_damages_player_with_armor() -> void:
	var foreground := Node2D.new()
	foreground.add_to_group("foreground_layer")
	add_child_autofree(foreground)

	var player: Node = PLAYER_SCENE.instantiate()
	add_child_autofree(player)
	player.player_stats_component.apply_upgrades({"armor": {"resource": ARMOR_UPGRADE, "quantity": 2}})
	var initial_hp: float = player.health_component.current_health

	var ranged := RANGED_SCENE.instantiate() as RangedEnemy
	add_child_autofree(ranged)

	var projectile := ranged.fire_projectile(Vector2.RIGHT)
	assert_not_null(projectile)
	assert_eq(projectile.collision_layer, 8)
	assert_eq(projectile.collision_mask, 1)

	player.on_collision_area_entered(projectile)
	assert_almost_eq(player.health_component.current_health, initial_hp - 0.7, 0.001)
	assert_true(projectile.is_queued_for_deletion())


func test_charger_enemy_telegraphs_and_transitions_to_dash() -> void:
	var charger := CHARGER_SCENE.instantiate() as ChargerEnemy
	add_child_autofree(charger)

	charger.begin_telegraph(Vector2.RIGHT)
	assert_eq(charger.state, ChargerEnemy.State.TELEGRAPH)
	assert_true(charger.telegraph_line.visible)

	charger._physics_process(0.7)
	assert_eq(charger.state, ChargerEnemy.State.DASH)
	assert_false(charger.telegraph_line.visible)


func test_tank_enemy_stats_and_local_hit_flash_material() -> void:
	var tank := TANK_SCENE.instantiate() as TankEnemy
	add_child_autofree(tank)

	assert_eq(tank.health_component.max_health, 75.0)
	assert_eq(tank.velocity_component.max_speed, 28)
	assert_almost_eq(tank.get_node("VialDropComponent").drop_percent, 1.5, 0.001)
	assert_true(tank.get_node("HitFlashComponent").hit_flash_material.resource_local_to_scene)


func test_splitter_spawns_mini_slimes_once_on_death() -> void:
	var entities := Node2D.new()
	entities.add_to_group("entities_layer")
	add_child_autofree(entities)

	var splitter := SPLITTER_SCENE.instantiate() as SplitterEnemy
	entities.add_child(splitter)
	splitter.global_position = Vector2(50, 50)

	splitter.health_component.damage(100.0)
	await get_tree().process_frame

	var minis: Array[Node] = []
	for child in entities.get_children():
		if child is MiniSplitterEnemy:
			minis.append(child)
	assert_eq(minis.size(), 2)


func test_enemy_manager_unlocks_all_new_archetypes_at_thresholds() -> void:
	var manager: Node = ENEMY_MANAGER_SCENE.instantiate()
	add_child_autofree(manager)

	var get_scenes := func() -> Array:
		var list: Array = []
		for entry in manager.enemy_table.items:
			list.append(entry["item"])
		return list

	assert_does_not_have(get_scenes.call(), manager.ranged_enemy_scene)
	manager.on_arena_difficulty_increased(12)
	assert_has(get_scenes.call(), manager.ranged_enemy_scene)

	assert_does_not_have(get_scenes.call(), manager.charger_enemy_scene)
	manager.on_arena_difficulty_increased(24)
	assert_has(get_scenes.call(), manager.charger_enemy_scene)

	assert_does_not_have(get_scenes.call(), manager.tank_enemy_scene)
	manager.on_arena_difficulty_increased(36)
	assert_has(get_scenes.call(), manager.tank_enemy_scene)

	assert_does_not_have(get_scenes.call(), manager.splitter_enemy_scene)
	manager.on_arena_difficulty_increased(48)
	assert_has(get_scenes.call(), manager.splitter_enemy_scene)


func test_adapted_wizard_casts_enemy_projectile() -> void:
	var foreground := Node2D.new()
	foreground.add_to_group("foreground_layer")
	add_child_autofree(foreground)

	var wizard: Node = WIZARD_SCENE.instantiate()
	add_child_autofree(wizard)

	var projectile: EnemyProjectile = wizard.fire_projectile(Vector2.RIGHT)
	assert_not_null(projectile)
	assert_eq(foreground.get_child_count(), 1)


func test_adapted_bat_telegraphs_and_swoops() -> void:
	var bat: Node = BAT_SCENE.instantiate()
	add_child_autofree(bat)

	bat.begin_swoop_telegraph(Vector2.LEFT)
	assert_true(bat.telegraph_line.visible)
	bat._physics_process(0.5)
	assert_false(bat.telegraph_line.visible)


func test_adapted_basic_enemy_lunges_near_player() -> void:
	var player: Node = PLAYER_SCENE.instantiate()
	add_child_autofree(player)
	player.global_position = Vector2.ZERO

	var basic: Node = BASIC_SCENE.instantiate()
	add_child_autofree(basic)
	basic.global_position = Vector2(30, 0)
	var base_speed: int = basic.base_max_speed

	basic._physics_process(0.016)
	assert_gt(basic.velocity_component.max_speed, base_speed)
	basic._physics_process(0.3)
	assert_eq(basic.velocity_component.max_speed, base_speed)
