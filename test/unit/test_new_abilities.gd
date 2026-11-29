extends GutTest

const PLAYER_SCENE: PackedScene = preload("res://scenes/game_object/player/player.tscn")
const FIREBALL_CTRL_SCENE: PackedScene = preload("res://scenes/ability/fireball_ability_controller/fireball_ability_controller.tscn")
const FROST_CTRL_SCENE: PackedScene = preload("res://scenes/ability/frost_aura_ability_controller/frost_aura_ability_controller.tscn")
const LIGHTNING_CTRL_SCENE: PackedScene = preload("res://scenes/ability/lightning_ability_controller/lightning_ability_controller.tscn")
const SHIELD_CTRL_SCENE: PackedScene = preload("res://scenes/ability/orbital_shield_ability_controller/orbital_shield_ability_controller.tscn")

const FIREBALL_COUNT_UPGRADE: AbilityUpgrade = preload("res://resources/upgrades/fireball_count.tres")
const FIREBALL_SIZE_UPGRADE: AbilityUpgrade = preload("res://resources/upgrades/fireball_size.tres")
const FROST_DAMAGE_UPGRADE: AbilityUpgrade = preload("res://resources/upgrades/frost_aura_damage.tres")
const FROST_RADIUS_UPGRADE: AbilityUpgrade = preload("res://resources/upgrades/frost_aura_radius.tres")
const LIGHTNING_CHAINS_UPGRADE: AbilityUpgrade = preload("res://resources/upgrades/lightning_chains.tres")
const SHIELD_COUNT_UPGRADE: AbilityUpgrade = preload("res://resources/upgrades/orbital_shield_count.tres")
const SHIELD_SPEED_UPGRADE: AbilityUpgrade = preload("res://resources/upgrades/orbital_shield_speed.tres")


func _create_arena_fixture() -> Dictionary:
	var foreground := Node2D.new()
	foreground.add_to_group("foreground_layer")
	add_child_autofree(foreground)

	var player: Node = PLAYER_SCENE.instantiate()
	add_child_autofree(player)
	player.global_position = Vector2.ZERO

	return {
		"foreground": foreground,
		"player": player,
	}


func _create_dummy_enemy(pos: Vector2, hp: float = 50.0) -> Node2D:
	var enemy := Node2D.new()
	enemy.add_to_group("enemy")
	enemy.global_position = pos

	var health := HealthComponent.new()
	health.name = "HealthComponent"
	health.max_health = hp
	enemy.add_child(health)

	var hurt_box := HurtBoxComponent.new()
	hurt_box.name = "HurtBoxComponent"
	hurt_box.health_component = health
	enemy.add_child(hurt_box)

	add_child_autofree(enemy)
	return enemy


func test_fireball_spawns_scaled_projectiles_and_explodes():
	var fixture: Dictionary = _create_arena_fixture()
	var foreground: Node2D = fixture["foreground"]
	var player: Node = fixture["player"]
	_create_dummy_enemy(Vector2(100, 0))

	var ctrl: Node = FIREBALL_CTRL_SCENE.instantiate()
	player.abilities.add_child(ctrl)

	var upgrades := {
		"fireball_count": {"resource": FIREBALL_COUNT_UPGRADE, "quantity": 2},
		"fireball_size": {"resource": FIREBALL_SIZE_UPGRADE, "quantity": 1},
	}
	ctrl.on_ability_upgrade_added(FIREBALL_COUNT_UPGRADE, upgrades)
	ctrl.on_ability_upgrade_added(FIREBALL_SIZE_UPGRADE, upgrades)
	ctrl.on_timer_timeout()

	assert_eq(foreground.get_child_count(), 3)
	var first_fireball := foreground.get_child(0) as FireballAbility
	assert_not_null(first_fireball)
	assert_almost_eq(first_fireball.scale.x, 1.2, 0.001)
	assert_almost_eq(first_fireball.hitbox_component.damage, 14.0, 0.001)

	first_fireball.explode()
	assert_true(first_fireball.is_exploded)


func test_frost_aura_scales_damage_and_radius():
	var fixture: Dictionary = _create_arena_fixture()
	var foreground: Node2D = fixture["foreground"]
	var player: Node = fixture["player"]

	var ctrl: Node = FROST_CTRL_SCENE.instantiate()
	player.abilities.add_child(ctrl)

	var upgrades := {
		"frost_aura_damage": {"resource": FROST_DAMAGE_UPGRADE, "quantity": 2},
		"frost_aura_radius": {"resource": FROST_RADIUS_UPGRADE, "quantity": 2},
	}
	ctrl.on_ability_upgrade_added(FROST_DAMAGE_UPGRADE, upgrades)
	ctrl.on_ability_upgrade_added(FROST_RADIUS_UPGRADE, upgrades)
	ctrl.on_timer_timeout()

	assert_eq(foreground.get_child_count(), 1)
	var aura := foreground.get_child(0) as FrostAuraAbility
	assert_not_null(aura)
	assert_gte(aura.z_index, 0)
	assert_almost_eq(aura.hitbox_component.damage, 7.5, 0.001)
	assert_almost_eq(aura.scale.x, 1.3, 0.001)


func test_chain_lightning_chains_and_damages_targets():
	var fixture: Dictionary = _create_arena_fixture()
	var foreground: Node2D = fixture["foreground"]
	var player: Node = fixture["player"]

	var e1 := _create_dummy_enemy(Vector2(60, 0), 50.0)
	var e2 := _create_dummy_enemy(Vector2(95, 0), 50.0)
	var e3 := _create_dummy_enemy(Vector2(130, 0), 50.0)
	var e4 := _create_dummy_enemy(Vector2(165, 0), 50.0)
	var far_enemy := _create_dummy_enemy(Vector2(500, 0), 50.0)

	var ctrl: Node = LIGHTNING_CTRL_SCENE.instantiate()
	player.abilities.add_child(ctrl)

	var upgrades := {
		"lightning_chains": {"resource": LIGHTNING_CHAINS_UPGRADE, "quantity": 1},
	}
	ctrl.on_ability_upgrade_added(LIGHTNING_CHAINS_UPGRADE, upgrades)
	ctrl.on_timer_timeout()

	assert_gte(foreground.get_child_count(), 1)
	var hit_count: int = 0
	for enemy in [e1, e2, e3, e4]:
		var hc := enemy.get_node("HealthComponent") as HealthComponent
		if hc.current_health < 50.0:
			hit_count += 1
			assert_almost_eq(hc.current_health, 34.0, 0.001)

	assert_eq(hit_count, 4)
	assert_almost_eq((far_enemy.get_node("HealthComponent") as HealthComponent).current_health, 50.0, 0.001)


func test_orbital_shields_spawn_upgrade_and_cleanup():
	var fixture: Dictionary = _create_arena_fixture()
	var foreground: Node2D = fixture["foreground"]
	var player: Node = fixture["player"]

	var ctrl: Node = SHIELD_CTRL_SCENE.instantiate()
	player.abilities.add_child(ctrl)

	assert_eq(ctrl.active_shields.size(), 2)
	assert_eq(foreground.get_child_count(), 2)

	var upgrades := {
		"orbital_shield_count": {"resource": SHIELD_COUNT_UPGRADE, "quantity": 2},
		"orbital_shield_speed": {"resource": SHIELD_SPEED_UPGRADE, "quantity": 2},
	}
	ctrl.on_ability_upgrade_added(SHIELD_COUNT_UPGRADE, upgrades)
	ctrl.on_ability_upgrade_added(SHIELD_SPEED_UPGRADE, upgrades)

	assert_eq(ctrl.active_shields.size(), 4)
	assert_almost_eq(ctrl.get_effective_angular_speed(), 2.8 * 1.5, 0.001)
	assert_almost_eq(ctrl.active_shields[0].hitbox_component.damage, 9.0 * 1.2, 0.001)

	ctrl.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq(foreground.get_child_count(), 0)
