extends GutTest

const RUN_HUD_SCENE: PackedScene = preload("res://scenes/UI/run_hud.tscn")
const EXPERIENCE_MANAGER_SCENE: PackedScene = preload("res://scenes/manager/experience_manager.tscn")
const BASIC_ENEMY_SCENE: PackedScene = preload("res://scenes/game_object/basic_enemy/basic_enemy.tscn")
const CRATE_SCENE: PackedScene = preload("res://scenes/game_object/destructible_crate/destructible_crate.tscn")
const AXE_UPGRADE: AbilityUpgrade = preload("res://resources/upgrades/axe.tres")
const AXE_DMG_UPGRADE: AbilityUpgrade = preload("res://resources/upgrades/axe_damage.tres")
const SWORD_RATE_UPGRADE: AbilityUpgrade = preload("res://resources/upgrades/sword_rate.tres")
const SWORD_DMG_UPGRADE: AbilityUpgrade = preload("res://resources/upgrades/sword_damage.tres")
const ARMOR_UPGRADE: AbilityUpgrade = preload("res://resources/upgrades/armor.tres")
const PHANTOM_BLADE: AbilityEvolution = preload("res://resources/upgrades/evolutions/phantom_blade.tres")

var entities_layer: Node2D


func before_each() -> void:
	RunConfig.reset()
	entities_layer = Node2D.new()
	entities_layer.add_to_group("entities_layer")
	add_child(entities_layer)


func after_each() -> void:
	RunConfig.reset()
	if is_instance_valid(entities_layer):
		entities_layer.queue_free()
	await get_tree().process_frame


func test_run_hud_tracks_weapons_passives_evolutions_level_and_kills() -> void:
	var exp_mgr := EXPERIENCE_MANAGER_SCENE.instantiate()
	add_child_autofree(exp_mgr)

	var hud := RUN_HUD_SCENE.instantiate() as RunHUD
	hud.experience_manager = exp_mgr
	add_child_autofree(hud)

	assert_eq(hud.weapons_bar.get_child_count(), 1, "HUD should display starting Sword on frame 1")
	assert_eq(hud.passives_bar.get_child_count(), 0)
	assert_eq(hud.level_label.text, "Lv. 1")
	assert_eq(hud.kill_count_label.text, "0")

	var upgrades := {
		"sword_rate": {"resource": SWORD_RATE_UPGRADE, "quantity": 3},
		"sword_damage": {"resource": SWORD_DMG_UPGRADE, "quantity": 1},
		"axe": {"resource": AXE_UPGRADE, "quantity": 1},
		"axe_damage": {"resource": AXE_DMG_UPGRADE, "quantity": 2},
		"armor": {"resource": ARMOR_UPGRADE, "quantity": 3},
	}
	GameEvents.emit_ability_upgrade_added(ARMOR_UPGRADE, upgrades)
	assert_eq(hud.weapons_bar.get_child_count(), 2, "Weapons bar should show Sword + Axe")
	assert_eq(hud.passives_bar.get_child_count(), 1, "Passives bar should show Armor")

	upgrades["phantom_blade"] = {"resource": PHANTOM_BLADE, "quantity": 1, "weapon_level": 5}
	GameEvents.emit_ability_upgrade_added(PHANTOM_BLADE, upgrades)
	assert_eq(hud.weapons_bar.get_child_count(), 2, "Phantom Blade evolution should replace base Sword slot")
	var evo_slot := hud.weapons_bar.get_child(0)
	assert_eq(evo_slot.name, "Slot_phantom_blade", "Evolution should replace base Sword in-place")
	var evo_label := evo_slot.get_child(0).get_child(1) as Label
	assert_eq(evo_label.text, "★5", "Evolution badge should carry over base Sword level")

	upgrades["sword_damage"]["quantity"] = 2
	upgrades["phantom_blade"]["weapon_level"] = 6
	GameEvents.emit_ability_upgrade_added(SWORD_DMG_UPGRADE, upgrades)
	var updated_label := hud.weapons_bar.get_child(0).get_child(0).get_child(1) as Label
	assert_eq(updated_label.text, "★6", "Evolution badge should keep tracking upgrades after evolution")

	exp_mgr.level_up.emit(4)
	assert_eq(hud.level_label.text, "Lv. 4")

	# Killing an enemy increments kills, breaking a crate does NOT
	var enemy := BASIC_ENEMY_SCENE.instantiate() as Node2D
	entities_layer.add_child(enemy)
	enemy.get_node("HealthComponent").damage(999.0)

	var crate := CRATE_SCENE.instantiate() as DestructibleCrate
	entities_layer.add_child(crate)
	crate.get_node("HealthComponent").damage(10.0)
	await get_tree().process_frame

	assert_eq(hud.kill_count, 1, "Only enemy deaths should increment kill counter (not crates)")
	assert_eq(hud.kill_count_label.text, "1")
