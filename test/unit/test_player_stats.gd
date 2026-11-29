extends GutTest

const PLAYER_SCENE: PackedScene = preload("res://scenes/game_object/player/player.tscn")
const PICKUP_RADIUS_UPGRADE: AbilityUpgrade = preload("res://resources/upgrades/pickup_radius.tres")
const MAX_HEALTH_UPGRADE: AbilityUpgrade = preload("res://resources/upgrades/max_health.tres")
const ARMOR_UPGRADE: AbilityUpgrade = preload("res://resources/upgrades/armor.tres")
const COOLDOWN_UPGRADE: AbilityUpgrade = preload("res://resources/upgrades/cooldown_reduction.tres")


func test_default_stat_values():
	var stats := PlayerStatsComponent.new()
	add_child_autofree(stats)

	assert_eq(stats.damage_multiplier, 1.0)
	assert_eq(stats.cooldown_multiplier, 1.0)
	assert_eq(stats.area_multiplier, 1.0)
	assert_eq(stats.crit_chance, 0.0)
	assert_eq(stats.armor_reduction, 0.0)
	assert_eq(stats.pickup_radius_multiplier, 1.0)


func test_apply_upgrades_updates_all_passives_and_emits_signal():
	var stats := PlayerStatsComponent.new()
	add_child_autofree(stats)
	watch_signals(stats)

	stats.apply_upgrades({
		"pickup_radius": {"quantity": 2},
		"armor": {"quantity": 2},
		"crit_chance": {"quantity": 3},
		"attack_area": {"quantity": 2},
		"cooldown_reduction": {"quantity": 3},
	})

	assert_almost_eq(stats.pickup_radius_multiplier, 1.4, 0.001)
	assert_almost_eq(stats.armor_reduction, 0.30, 0.001)
	assert_almost_eq(stats.crit_chance, 0.24, 0.001)
	assert_almost_eq(stats.area_multiplier, 1.24, 0.001)
	assert_almost_eq(stats.cooldown_multiplier, 0.76, 0.001)
	assert_signal_emitted(stats, "stats_changed")


func test_stat_clamping_prevents_invalid_values():
	var stats := PlayerStatsComponent.new()
	add_child_autofree(stats)

	stats.apply_upgrades({
		"armor": {"quantity": 99},
		"crit_chance": {"quantity": 99},
		"cooldown_reduction": {"quantity": 99},
	})

	assert_almost_eq(stats.armor_reduction, PlayerStatsComponent.MAX_ARMOR_REDUCTION, 0.001)
	assert_almost_eq(stats.crit_chance, PlayerStatsComponent.MAX_CRIT_CHANCE, 0.001)
	assert_almost_eq(stats.cooldown_multiplier, PlayerStatsComponent.MIN_COOLDOWN_MULTIPLIER, 0.001)
	assert_gt(stats.get_adjusted_wait_time(0.01, 0.1), 0.0)
	assert_almost_eq(stats.get_adjusted_wait_time(0.01, 0.1), PlayerStatsComponent.MIN_WAIT_TIME, 0.001)


func test_calculate_damage_taken_and_roll_damage():
	var stats := PlayerStatsComponent.new()
	add_child_autofree(stats)
	stats.damage_multiplier = 1.5
	stats.apply_upgrades({
		"armor": {"quantity": 2},
		"crit_chance": {"quantity": 5},
	})

	assert_almost_eq(stats.calculate_damage_taken(1.0), 0.7, 0.001)
	assert_almost_eq(stats.calculate_damage_taken(0.1), 0.1, 0.001)
	assert_eq(stats.calculate_damage_taken(0.0), 0.0)

	var non_crit: Dictionary = stats.roll_damage(10.0, 0.99)
	assert_false(non_crit["is_crit"])
	assert_almost_eq(non_crit["damage"], 15.0, 0.001)

	var crit: Dictionary = stats.roll_damage(10.0, 0.10)
	assert_true(crit["is_crit"])
	assert_almost_eq(crit["damage"], 30.0, 0.001)


func test_player_integrates_passives_and_sword_cooldown():
	var player: Node = PLAYER_SCENE.instantiate()
	add_child_autofree(player)

	var initial_radius: float = (player.pickup_collision_shape.shape as CircleShape2D).radius
	var initial_max_hp: float = player.health_component.max_health
	var sword_controller: Node = player.abilities.get_node("SwordAbilityController")
	var sword_timer: Timer = sword_controller.get_node("Timer") as Timer
	var initial_wait_time: float = sword_timer.wait_time

	var upgrades := {
		"pickup_radius": {"resource": PICKUP_RADIUS_UPGRADE, "quantity": 1},
		"max_health": {"resource": MAX_HEALTH_UPGRADE, "quantity": 1},
		"armor": {"resource": ARMOR_UPGRADE, "quantity": 2},
		"cooldown_reduction": {"resource": COOLDOWN_UPGRADE, "quantity": 2},
	}

	GameEvents.emit_ability_upgrade_added(PICKUP_RADIUS_UPGRADE, upgrades)
	GameEvents.emit_ability_upgrade_added(MAX_HEALTH_UPGRADE, upgrades)
	GameEvents.emit_ability_upgrade_added(ARMOR_UPGRADE, upgrades)
	GameEvents.emit_ability_upgrade_added(COOLDOWN_UPGRADE, upgrades)

	assert_almost_eq((player.pickup_collision_shape.shape as CircleShape2D).radius, initial_radius * 1.2, 0.001)
	assert_almost_eq(player.health_component.max_health, initial_max_hp + 2.0, 0.001)
	assert_almost_eq(player.health_component.current_health, initial_max_hp + 2.0, 0.001)
	assert_almost_eq(sword_timer.wait_time, initial_wait_time * 0.84, 0.001)
	assert_almost_eq(player.player_stats_component.calculate_damage_taken(1.0), 0.7, 0.001)
