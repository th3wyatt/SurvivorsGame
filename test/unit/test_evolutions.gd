extends GutTest

const UPGRADE_MANAGER_SCENE: PackedScene = preload("res://scenes/manager/upgrade_manager.tscn")
const PLAYER_SCENE: PackedScene = preload("res://scenes/game_object/player/player.tscn")
const UPGRADE_CARD_SCENE: PackedScene = preload("res://scenes/UI/ability_upgrade_card.tscn")


func _get_pool_ids(manager: Node) -> Array[String]:
	var ids: Array[String] = []
	for entry in manager.upgrade_pool.items:
		ids.append((entry["item"] as AbilityUpgrade).id)
	return ids


func _create_dummy_enemy(pos: Vector2, hp: float = 100.0) -> Node2D:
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


func test_evolutions_unlock_only_when_prerequisites_are_met():
	var manager := UPGRADE_MANAGER_SCENE.instantiate()
	add_child_autofree(manager)

	var initial_ids: Array[String] = _get_pool_ids(manager)
	assert_does_not_have(initial_ids, "phantom_blade")
	assert_does_not_have(initial_ids, "inferno_meteor")
	assert_does_not_have(initial_ids, "tempest_storm")

	# Phantom Blade needs sword_rate >= 3
	manager.apply_upgrade(manager.upgrade_sword_rate)
	manager.apply_upgrade(manager.upgrade_sword_rate)
	assert_does_not_have(_get_pool_ids(manager), "phantom_blade")
	manager.apply_upgrade(manager.upgrade_sword_rate)
	assert_has(_get_pool_ids(manager), "phantom_blade")

	# Applying phantom_blade removes it from pool
	manager.apply_upgrade(manager.evolution_phantom_blade)
	assert_does_not_have(_get_pool_ids(manager), "phantom_blade")

	# Inferno Meteor needs fireball + attack_area >= 3
	for _i in 3:
		manager.apply_upgrade(manager.upgrade_attack_area)
	assert_does_not_have(_get_pool_ids(manager), "inferno_meteor")
	manager.apply_upgrade(manager.upgrade_fireball)
	assert_has(_get_pool_ids(manager), "inferno_meteor")

	# Tempest Storm needs lightning + cooldown_reduction >= 3
	manager.apply_upgrade(manager.upgrade_lightning)
	for _i in 2:
		manager.apply_upgrade(manager.upgrade_cooldown_reduction)
	assert_does_not_have(_get_pool_ids(manager), "tempest_storm")
	manager.apply_upgrade(manager.upgrade_cooldown_reduction)
	assert_has(_get_pool_ids(manager), "tempest_storm")


func test_player_replaces_controllers_and_syncs_upgrades_on_evolution():
	var foreground := Node2D.new()
	foreground.add_to_group("foreground_layer")
	add_child_autofree(foreground)

	var player: Node = PLAYER_SCENE.instantiate()
	add_child_autofree(player)
	player.global_position = Vector2.ZERO

	var manager := UPGRADE_MANAGER_SCENE.instantiate()
	add_child_autofree(manager)

	_create_dummy_enemy(Vector2(70, 0))
	_create_dummy_enemy(Vector2(-70, 0))

	# Evolve Sword -> Phantom Blade
	manager.apply_upgrade(manager.upgrade_sword_damage)
	for _i in 3:
		manager.apply_upgrade(manager.upgrade_sword_rate)
	manager.apply_upgrade(manager.evolution_phantom_blade)
	await get_tree().process_frame

	assert_null(player.abilities.get_node_or_null("SwordAbilityController"))
	var phantom_ctrl: Node = player.abilities.get_node_or_null("PhantomBladeAbilityController")
	assert_not_null(phantom_ctrl)
	assert_almost_eq(phantom_ctrl.additional_damage_percent, 1.15, 0.001)
	phantom_ctrl.on_timer_timeout()
	assert_eq(foreground.get_child_count(), 2)

	# Evolve Fireball -> Inferno Meteor
	manager.apply_upgrade(manager.upgrade_fireball)
	manager.apply_upgrade(manager.upgrade_fireball_count)
	for _i in 3:
		manager.apply_upgrade(manager.upgrade_attack_area)
	manager.apply_upgrade(manager.evolution_inferno_meteor)
	await get_tree().process_frame

	assert_null(player.abilities.get_node_or_null("FireballAbilityController"))
	var meteor_ctrl: Node = player.abilities.get_node_or_null("InfernoMeteorAbilityController")
	assert_not_null(meteor_ctrl)
	assert_eq(meteor_ctrl.projectile_count, 2)
	var before_meteor: int = foreground.get_child_count()
	meteor_ctrl.on_timer_timeout()
	assert_eq(foreground.get_child_count(), before_meteor + 2)

	# Evolve Lightning -> Tempest Storm
	manager.apply_upgrade(manager.upgrade_lightning)
	for _i in 3:
		manager.apply_upgrade(manager.upgrade_cooldown_reduction)
	manager.apply_upgrade(manager.evolution_tempest_storm)
	await get_tree().process_frame

	assert_null(player.abilities.get_node_or_null("LightningAbilityController"))
	var storm_ctrl: Node = player.abilities.get_node_or_null("TempestStormAbilityController")
	assert_not_null(storm_ctrl)
	var before_storm: int = foreground.get_child_count()
	storm_ctrl.on_timer_timeout()
	assert_gte(foreground.get_child_count(), before_storm + 2)


func test_upgrade_card_highlights_evolution_resources():
	var manager := UPGRADE_MANAGER_SCENE.instantiate()
	add_child_autofree(manager)

	var card: Node = UPGRADE_CARD_SCENE.instantiate()
	add_child_autofree(card)

	card.set_ability_upgrade(manager.upgrade_sword_rate)
	assert_false(card.evolution_badge.visible)
	assert_eq(card.self_modulate, Color.WHITE)

	card.set_ability_upgrade(manager.evolution_phantom_blade)
	assert_true(card.evolution_badge.visible)
	assert_ne(card.self_modulate, Color.WHITE)
