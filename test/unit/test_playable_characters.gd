extends GutTest

const RUN_SETUP_SCENE: PackedScene = preload("res://scenes/UI/run_setup_menu.tscn")
const PLAYER_SCENE: PackedScene = preload("res://scenes/game_object/player/player.tscn")
const UPGRADE_MANAGER_SCENE: PackedScene = preload("res://scenes/manager/upgrade_manager.tscn")
const KNIGHT: CharacterDefinition = preload("res://resources/characters/knight.tres")
const BERSERKER: CharacterDefinition = preload("res://resources/characters/berserker.tres")
const STORM_MAGE: CharacterDefinition = preload("res://resources/characters/storm_mage.tres")

var _saved_data_backup: Dictionary = {}
var _saved_character: CharacterDefinition = null
var entities_layer: Node2D
var foreground_layer: Node2D


func before_each() -> void:
	_saved_data_backup = MetaProgression.save_data.duplicate(true)
	_saved_character = RunConfig.selected_character
	MetaProgression.save_data = MetaProgression.create_default_save_data()
	RunConfig.reset()
	entities_layer = Node2D.new()
	entities_layer.add_to_group("entities_layer")
	add_child(entities_layer)
	foreground_layer = Node2D.new()
	foreground_layer.add_to_group("foreground_layer")
	add_child(foreground_layer)


func after_each() -> void:
	MetaProgression.save_data = _saved_data_backup.duplicate(true)
	RunConfig.selected_character = _saved_character
	if is_instance_valid(entities_layer):
		entities_layer.queue_free()
	if is_instance_valid(foreground_layer):
		foreground_layer.queue_free()
	await get_tree().process_frame


func _pool_has_id(upgrade_manager: Node, target_id: String) -> bool:
	for entry in upgrade_manager.upgrade_pool.items:
		var upg := entry["item"] as AbilityUpgrade
		if upg != null and upg.id == target_id:
			return true
	return false


func test_run_setup_menu_fits_viewport_and_unlocks_character() -> void:
	MetaProgression.save_data["meta_upgrade_currency"] = 60
	var menu := RUN_SETUP_SCENE.instantiate() as RunSetupMenu
	add_child_autofree(menu)
	await get_tree().process_frame
	await get_tree().process_frame

	assert_eq(menu.characters.size(), 3, "RunSetupMenu should expose 3 playable characters")
	assert_eq(menu.selected_character.id, "knight", "Knight should be selected by default")
	assert_true(menu.card_buttons["knight"].disabled, "Selected Knight button should show Selected")
	assert_false(menu.card_buttons["berserker"].disabled, "Berserker (cost 50) should be unlockable with 60 currency")
	assert_true(menu.card_buttons["storm_mage"].disabled, "Storm Mage (cost 100) should be disabled with 60 currency")

	for cid in menu.card_buttons.keys():
		var btn: Button = menu.card_buttons[cid]
		var rect: Rect2 = btn.get_global_rect()
		assert_lte(rect.end.x, 640.0, "%s button should fit horizontally" % cid)
		assert_lte(rect.end.y, 360.0, "%s button should fit vertically" % cid)

	menu.on_character_action_pressed(BERSERKER)
	assert_true(MetaProgression.is_character_unlocked("berserker"), "Berserker should now be unlocked")
	assert_eq(MetaProgression.get_currency(), 10, "Unlocking Berserker should deduct 50 currency")
	assert_eq(menu.selected_character.id, "berserker", "Newly unlocked Berserker should become selected")


func test_berserker_injection_and_upgrade_pool_configuration() -> void:
	RunConfig.selected_character = BERSERKER
	MetaProgression.save_data["meta_upgrades"] = {
		"max_health": {"quantity": 1},
		"base_damage": {"quantity": 1},
	}

	var player := PLAYER_SCENE.instantiate()
	entities_layer.add_child(player)
	var upgrade_manager := UPGRADE_MANAGER_SCENE.instantiate()
	add_child_autofree(upgrade_manager)

	assert_eq(player.sprite.texture, BERSERKER.sprite_texture, "Player should use Berserker sprite")
	assert_almost_eq(player.health_component.max_health, 10.0, 0.01, "Berserker 8 HP + Vitality rank 1 (+2) = 10 HP")
	assert_almost_eq(float(player.velocity_component.max_speed), 95.0, 0.05, "Berserker should have 95 base speed")
	assert_almost_eq(player.player_stats_component.damage_multiplier, 1.23, 0.001, "Berserker +15% + Might rank 1 (+8%) = 1.23x")
	assert_eq(player.abilities.get_child_count(), 1, "Player should start with exactly 1 ability controller")
	assert_not_null(player.abilities.get_node_or_null("AxeAbilityController"), "Berserker should start with AxeAbilityController")

	assert_true(upgrade_manager.current_upgrades.has("axe"), "UpgradeManager should track Axe as owned")
	assert_false(_pool_has_id(upgrade_manager, "axe"), "Axe should not be offered again in pool")
	assert_true(_pool_has_id(upgrade_manager, "axe_damage"), "Axe Damage should be unlocked immediately")
	assert_true(_pool_has_id(upgrade_manager, "sword"), "Sword should be unlockable in pool for non-Sword heroes")
	assert_false(_pool_has_id(upgrade_manager, "sword_rate"), "Sword Rate should not appear before Sword is owned")


func test_storm_mage_injection_and_upgrade_pool_configuration() -> void:
	RunConfig.selected_character = STORM_MAGE

	var player := PLAYER_SCENE.instantiate()
	entities_layer.add_child(player)
	var upgrade_manager := UPGRADE_MANAGER_SCENE.instantiate()
	add_child_autofree(upgrade_manager)

	assert_eq(player.sprite.texture, STORM_MAGE.sprite_texture, "Player should use Storm Mage sprite")
	assert_almost_eq(player.health_component.max_health, 10.0, 0.01)
	assert_almost_eq(float(player.velocity_component.max_speed), 99.0, 0.05)
	assert_almost_eq(player.player_stats_component.damage_multiplier, 1.05, 0.001)
	assert_not_null(player.abilities.get_node_or_null("LightningAbilityController"), "Storm Mage should start with LightningAbilityController")
	assert_true(upgrade_manager.current_upgrades.has("lightning"))
	assert_true(_pool_has_id(upgrade_manager, "lightning_damage"))
	assert_true(_pool_has_id(upgrade_manager, "lightning_chains"))
