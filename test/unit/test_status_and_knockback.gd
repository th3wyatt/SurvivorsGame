extends GutTest

const BASIC_SCENE: PackedScene = preload("res://scenes/game_object/basic_enemy/basic_enemy.tscn")
const TANK_SCENE: PackedScene = preload("res://scenes/game_object/tank_enemy/tank_enemy.tscn")
const CYCLOPS_SCENE: PackedScene = preload("res://scenes/game_object/cyclops_boss/cyclops_boss.tscn")


func test_knockback_respects_resistance_and_decays() -> void:
	var basic: Node = BASIC_SCENE.instantiate()
	add_child_autofree(basic)
	basic.velocity_component.apply_knockback(Vector2.RIGHT, 100.0)
	assert_almost_eq(basic.velocity_component.knockback_velocity.x, 100.0, 0.01)

	for _i in 30:
		basic.velocity_component.move(basic)
	assert_lt(basic.velocity_component.knockback_velocity.length(), 100.0)

	var tank: Node = TANK_SCENE.instantiate()
	add_child_autofree(tank)
	tank.velocity_component.apply_knockback(Vector2.RIGHT, 100.0)
	assert_almost_eq(tank.velocity_component.knockback_velocity.x, 25.0, 0.01)

	var boss: Node = CYCLOPS_SCENE.instantiate()
	add_child_autofree(boss)
	boss.velocity_component.apply_knockback(Vector2.RIGHT, 100.0)
	assert_eq(boss.velocity_component.knockback_velocity, Vector2.ZERO)


func test_burn_ticks_damage_over_time_and_expires() -> void:
	var tank: Node = TANK_SCENE.instantiate()
	add_child_autofree(tank)
	var status := tank.get_node("StatusEffectComponent") as StatusEffectComponent
	var initial_hp: float = tank.health_component.current_health

	status.apply_status(&"burn", 1.1, 4.0)
	assert_true(status.is_burning())
	assert_true(status.burn_particles.emitting)

	status._physics_process(0.5)
	assert_almost_eq(tank.health_component.current_health, initial_hp - 4.0, 0.01)

	status._physics_process(0.5)
	assert_almost_eq(tank.health_component.current_health, initial_hp - 8.0, 0.01)

	status._physics_process(0.5)
	assert_false(status.is_burning())
	assert_false(status.burn_particles.emitting)
	assert_eq(status.sprite.modulate, Color.WHITE)


func test_slow_and_freeze_scale_speed_and_restore_on_expiry() -> void:
	var basic: Node = BASIC_SCENE.instantiate()
	add_child_autofree(basic)
	var status := basic.get_node("StatusEffectComponent") as StatusEffectComponent

	status.apply_status(&"slow", 1.0, 0.5)
	assert_true(status.is_slowed())
	assert_true(status.frost_particles.emitting)
	assert_almost_eq(basic.velocity_component.speed_multiplier, 0.5, 0.01)

	status.apply_status(&"freeze", 0.4)
	assert_true(status.is_frozen())
	assert_true(status.frost_particles.emitting)
	assert_almost_eq(basic.velocity_component.speed_multiplier, 0.0, 0.01)

	status._physics_process(0.5)
	assert_false(status.is_frozen())
	assert_true(status.is_slowed())
	assert_true(status.frost_particles.emitting)
	assert_almost_eq(basic.velocity_component.speed_multiplier, 0.5, 0.01)

	status._physics_process(0.6)
	assert_false(status.is_slowed())
	assert_false(status.frost_particles.emitting)
	assert_almost_eq(basic.velocity_component.speed_multiplier, 1.0, 0.01)
	assert_eq(status.sprite.modulate, Color.WHITE)


func test_hurtbox_delivers_knockback_and_status_from_hitbox() -> void:
	var tank: Node = TANK_SCENE.instantiate()
	add_child_autofree(tank)
	tank.global_position = Vector2(50, 0)

	var hitbox := HitboxComponent.new()
	add_child_autofree(hitbox)
	hitbox.damage = 10.0
	hitbox.knockback_force = 120.0
	hitbox.knockback_origin = Vector2.ZERO
	hitbox.has_knockback_origin = true
	hitbox.status_effect_type = &"burn"
	hitbox.status_duration = 2.0
	hitbox.status_potency = 3.0

	var hurt_box := tank.get_node("HurtBoxComponent") as HurtBoxComponent
	hurt_box.apply_hitbox(hitbox)

	assert_almost_eq(tank.health_component.current_health, 65.0, 0.01)
	assert_almost_eq(tank.velocity_component.knockback_velocity.x, 30.0, 0.5)
	var status := tank.get_node("StatusEffectComponent") as StatusEffectComponent
	assert_true(status.is_burning())
