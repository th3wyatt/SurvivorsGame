extends GutTest

const PLAYER_SCENE: PackedScene = preload("res://scenes/game_object/player/player.tscn")
const DASH_UI_SCENE: PackedScene = preload("res://scenes/UI/dash_cooldown_ui.tscn")
const PROJECTILE_SCENE: PackedScene = preload("res://scenes/game_object/enemy_projectile/enemy_projectile.tscn")
const COOLDOWN_UPGRADE: AbilityUpgrade = preload("res://resources/upgrades/cooldown_reduction.tres")


func test_dash_activates_spawns_ghost_and_updates_hud() -> void:
	var entities := Node2D.new()
	entities.add_to_group("entities_layer")
	add_child_autofree(entities)

	var player: Node = PLAYER_SCENE.instantiate()
	entities.add_child(player)

	var dash_ui: Node = DASH_UI_SCENE.instantiate()
	add_child_autofree(dash_ui)
	assert_almost_eq(dash_ui.cooldown_bar.value, 1.0, 0.001)

	assert_true(player.try_dash(Vector2.RIGHT))
	assert_true(player.is_dashing)
	assert_false(player.try_dash(Vector2.LEFT))
	assert_eq(entities.get_child_count(), 2)
	assert_almost_eq(dash_ui.cooldown_bar.value, 0.0, 0.001)

	dash_ui._process(1.0)
	assert_almost_eq(dash_ui.cooldown_bar.value, 0.5, 0.02)
	dash_ui._process(1.1)
	assert_almost_eq(dash_ui.cooldown_bar.value, 1.0, 0.001)


func test_dash_grants_iframes_against_contact_and_projectiles() -> void:
	var player: Node = PLAYER_SCENE.instantiate()
	add_child_autofree(player)
	var initial_hp: float = player.health_component.current_health

	var projectile := PROJECTILE_SCENE.instantiate() as EnemyProjectile
	add_child_autofree(projectile)

	assert_true(player.try_dash(Vector2.RIGHT))
	player.number_colliding_bodies = 1
	player.check_deal_damage()
	assert_almost_eq(player.health_component.current_health, initial_hp, 0.001)

	player.on_collision_area_entered(projectile)
	assert_almost_eq(player.health_component.current_health, initial_hp, 0.001)
	assert_false(projectile.is_queued_for_deletion())

	player.on_dash_duration_timeout()
	assert_false(player.is_dashing)
	assert_lt(player.health_component.current_health, initial_hp)


func test_dash_cooldown_scales_with_haste_upgrade() -> void:
	var player: Node = PLAYER_SCENE.instantiate()
	add_child_autofree(player)
	player.player_stats_component.apply_upgrades({
		"cooldown_reduction": {"resource": COOLDOWN_UPGRADE, "quantity": 3}
	})

	assert_true(player.try_dash(Vector2.UP))
	assert_almost_eq(player.dash_cooldown_timer.wait_time, 1.52, 0.01)
