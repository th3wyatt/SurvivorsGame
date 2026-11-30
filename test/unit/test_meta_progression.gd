extends GutTest

const META_MENU_SCENE: PackedScene = preload("res://scenes/UI/meta_menu.tscn")
const PLAYER_SCENE: PackedScene = preload("res://scenes/game_object/player/player.tscn")
const UPGRADE_MANAGER_SCENE: PackedScene = preload("res://scenes/manager/upgrade_manager.tscn")
const BASIC_ENEMY_SCENE: PackedScene = preload("res://scenes/game_object/basic_enemy/basic_enemy.tscn")

var _saved_data_backup: Dictionary = {}
var entities_layer: Node2D
var foreground_layer: Node2D


func before_each() -> void:
	_saved_data_backup = MetaProgression.save_data.duplicate(true)
	MetaProgression.save_data = MetaProgression.create_default_save_data()
	entities_layer = Node2D.new()
	entities_layer.add_to_group("entities_layer")
	add_child(entities_layer)
	foreground_layer = Node2D.new()
	foreground_layer.add_to_group("foreground_layer")
	add_child(foreground_layer)


func after_each() -> void:
	MetaProgression.save_data = _saved_data_backup.duplicate(true)
	if is_instance_valid(entities_layer):
		entities_layer.queue_free()
	if is_instance_valid(foreground_layer):
		foreground_layer.queue_free()
	await get_tree().process_frame


func test_v1_to_v2_save_migration_preserves_existing_data() -> void:
	var legacy_v1 := {
		"meta_upgrade_currency": 345.0,
		"meta_upgrades": {
			"experience_gain": {"quantity": 3},
			"health_regeneration": {"quantity": 2},
		},
	}

	var migrated: Dictionary = MetaProgression.migrate_save_data(legacy_v1)
	assert_eq(migrated["save_version"], MetaProgression.SAVE_VERSION)
	assert_eq(migrated["meta_upgrade_currency"], 345)
	assert_eq(migrated["meta_upgrades"]["experience_gain"]["quantity"], 3)
	assert_eq(migrated["meta_upgrades"]["health_regeneration"]["quantity"], 2)
	assert_true("knight" in migrated["unlocked_characters"])
	assert_true(migrated["best_times"] is Dictionary)
	assert_eq(migrated["total_kills"], 0)


func test_character_unlock_deducts_currency_and_persists() -> void:
	MetaProgression.save_data["meta_upgrade_currency"] = 80
	assert_true(MetaProgression.is_character_unlocked("knight"))
	assert_false(MetaProgression.is_character_unlocked("berserker"))
	assert_false(MetaProgression.unlock_character("smith", 100), "Should fail when unaffordable")
	assert_eq(MetaProgression.get_currency(), 80)

	assert_true(MetaProgression.unlock_character("berserker", 50), "Should unlock affordable character")
	assert_true(MetaProgression.is_character_unlocked("berserker"))
	assert_eq(MetaProgression.get_currency(), 30)


func test_meta_menu_lists_all_8_upgrades_and_refund_restores_currency() -> void:
	MetaProgression.save_data["meta_upgrade_currency"] = 100
	MetaProgression.save_data["meta_upgrades"] = {
		"base_damage": {"quantity": 2},
		"revival": {"quantity": 1},
	}

	var menu := META_MENU_SCENE.instantiate()
	add_child_autofree(menu)
	await get_tree().process_frame

	assert_eq(menu.upgrades.size(), 8, "MetaMenu should expose all 8 meta upgrades")
	assert_eq(menu.grid_container.get_child_count(), 8, "MetaMenu should instantiate 8 upgrade cards")
	assert_false(menu.refund_button.disabled, "Refund button should be enabled when upgrades are owned")

	menu.on_refund_pressed()
	assert_eq(MetaProgression.get_currency(), 100 + 60 + 90 + 250, "Refund should restore exact escalating cost of all upgrades")
	assert_eq(MetaProgression.get_upgrade_count("base_damage"), 0)
	assert_eq(MetaProgression.get_upgrade_count("revival"), 0)
	assert_true(menu.refund_button.disabled, "Refund button should disable after refunding all upgrades")


func test_legacy_overcapped_meta_upgrades_clamp_and_refund_and_vial_drop_is_multiplicative() -> void:
	var overcapped := {
		"meta_upgrade_currency": 100,
		"meta_upgrades": {
			"experience_gain": {"quantity": 20},
			"health_regeneration": {"quantity": 12},
		},
	}
	var migrated: Dictionary = MetaProgression.migrate_save_data(overcapped)
	assert_eq(migrated["meta_upgrades"]["experience_gain"]["quantity"], 5)
	assert_eq(migrated["meta_upgrades"]["health_regeneration"]["quantity"], 5)
	assert_eq(migrated["meta_upgrade_currency"], 100 + (15 * 50) + (7 * 100))

	MetaProgression.save_data = migrated
	var enemy := BASIC_ENEMY_SCENE.instantiate() as Node2D
	entities_layer.add_child(enemy)
	var vial_drop := enemy.get_node("VialDropComponent")
	# Basic enemy base drop 0.35 * (1 + 5 * 0.08) = 0.49 (never multi-dropping 5+ vials)
	assert_almost_eq(vial_drop.get_adjusted_drop_percent(), 0.35 * 1.40, 0.001)
	vial_drop.drop_percent = 0.85
	assert_almost_eq(vial_drop.get_adjusted_drop_percent(), 0.95, 0.001, "Normal enemy drop chance must cap below 1.0")


func test_all_8_meta_cards_fit_viewport_and_can_be_purchased() -> void:
	MetaProgression.save_data["meta_upgrade_currency"] = 1000
	var menu := META_MENU_SCENE.instantiate()
	add_child_autofree(menu)
	await get_tree().process_frame
	await get_tree().process_frame

	for card in menu.grid_container.get_children():
		var btn: Button = card.purchase_button
		var btn_rect: Rect2 = btn.get_global_rect()
		assert_lte(btn_rect.end.x, 640.0, "%s button should fit horizontally in 640px viewport" % card.upgrade.title)
		assert_lte(btn_rect.end.y, 360.0, "%s button should fit vertically in 360px viewport" % card.upgrade.title)
		assert_eq(card.mouse_filter, Control.MOUSE_FILTER_PASS, "Card should pass scroll wheel events")
		assert_false(btn.disabled, "%s should be purchasable with 1000 currency" % card.upgrade.title)

		var before_qty: int = MetaProgression.get_upgrade_count(card.upgrade.id)
		var before_currency: int = MetaProgression.get_currency()
		card.on_purchased_pressed()
		assert_eq(MetaProgression.get_upgrade_count(card.upgrade.id), before_qty + 1, "%s rank should increment" % card.upgrade.title)
		assert_eq(MetaProgression.get_currency(), before_currency - card.upgrade.experience_cost, "%s cost should be deducted" % card.upgrade.title)


func test_new_meta_upgrades_apply_to_player_stats_and_rerolls() -> void:
	MetaProgression.save_data["meta_upgrades"] = {
		"base_damage": {"quantity": 2},
		"max_health": {"quantity": 3},
		"move_speed": {"quantity": 2},
		"pickup_range": {"quantity": 2},
		"starting_rerolls": {"quantity": 2},
	}

	var player := PLAYER_SCENE.instantiate()
	entities_layer.add_child(player)
	var upgrade_manager := UPGRADE_MANAGER_SCENE.instantiate()
	add_child_autofree(upgrade_manager)

	var stats: PlayerStatsComponent = player.player_stats_component
	assert_almost_eq(stats.damage_multiplier, 1.16, 0.001, "base_damage rank 2 should grant +16% damage")
	assert_almost_eq(stats.pickup_radius_multiplier, 1.30, 0.001, "pickup_range rank 2 should grant +30% radius")
	assert_almost_eq(player.health_component.max_health, 16.0, 0.001, "max_health rank 3 should grant +6 starting HP")
	assert_almost_eq(player.health_component.current_health, 16.0, 0.001, "Player should start healed to boosted max HP")
	assert_almost_eq(float(player.velocity_component.max_speed), 90.0 * 1.10, 0.05, "move_speed rank 2 should grant +10% speed")
	assert_eq(upgrade_manager.rerolls_remaining, upgrade_manager.BASE_REROLLS + 2, "starting_rerolls rank 2 should add 2 rerolls")


func test_revival_meta_upgrade_saves_player_once_and_knocks_back_enemies() -> void:
	MetaProgression.save_data["meta_upgrades"] = {
		"revival": {"quantity": 1},
	}

	var player := PLAYER_SCENE.instantiate() as Node2D
	entities_layer.add_child(player)
	player.global_position = Vector2.ZERO

	var enemy := BASIC_ENEMY_SCENE.instantiate() as Node2D
	entities_layer.add_child(enemy)
	enemy.global_position = Vector2(40, 0)

	var hc: HealthComponent = player.health_component
	var revived_count := [0]
	var died_count := [0]
	hc.revived.connect(func(): revived_count[0] += 1)
	hc.died.connect(func(): died_count[0] += 1)

	hc.damage(hc.max_health)
	await get_tree().process_frame

	assert_true(is_instance_valid(player), "Player should survive first lethal hit with Revival")
	assert_eq(revived_count[0], 1, "revived signal should emit once")
	assert_eq(died_count[0], 0, "died signal should not emit on revival")
	assert_almost_eq(hc.current_health, ceil(hc.max_health * 0.5), 0.01, "Revival should restore 50% HP")
	assert_true(player.is_invulnerable(), "Revival should grant brief invulnerability")
	var enemy_vel = enemy.get_node("VelocityComponent")
	assert_gt(enemy_vel.knockback_velocity.x, 100.0, "Revival burst should push nearby enemies away")

	hc.damage(hc.current_health)
	await get_tree().process_frame
	assert_eq(died_count[0], 1, "Second lethal hit should emit died once")
	assert_false(is_instance_valid(player), "Player should be freed after second lethal hit")
