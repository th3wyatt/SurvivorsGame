extends GutTest


func test_initial_health_matches_max_health():
	var health := HealthComponent.new()
	health.max_health = 20.0
	add_child_autofree(health)

	assert_eq(health.current_health, 20.0)
	assert_eq(health.get_health_percent(), 1.0)


func test_damage_and_heal_clamp_within_bounds():
	var health := HealthComponent.new()
	health.max_health = 10.0
	add_child_autofree(health)
	watch_signals(health)

	health.damage(4.0)
	assert_eq(health.current_health, 6.0)
	assert_almost_eq(health.get_health_percent(), 0.6, 0.001)
	assert_signal_emitted(health, "health_changed")
	assert_signal_emitted(health, "health_decreased")

	health.heal(10)
	assert_eq(health.current_health, 10.0)


func test_zero_max_health_returns_zero_percent():
	var health := HealthComponent.new()
	health.max_health = 0.0
	add_child_autofree(health)

	assert_eq(health.get_health_percent(), 0)


func test_increase_max_health_with_and_without_heal():
	var health := HealthComponent.new()
	health.max_health = 10.0
	add_child_autofree(health)
	health.damage(4.0)
	watch_signals(health)

	health.increase_max_health(2.0, true)
	assert_eq(health.max_health, 12.0)
	assert_eq(health.current_health, 8.0)
	assert_signal_emitted(health, "health_changed")

	health.increase_max_health(3.0, false)
	assert_eq(health.max_health, 15.0)
	assert_eq(health.current_health, 8.0)
