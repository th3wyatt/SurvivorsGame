extends GutTest

const ExperienceManagerScene = preload("res://scenes/manager/experience_manager.tscn")


func test_level_up_increments_level_and_target_experience():
	var manager = add_child_autofree(ExperienceManagerScene.instantiate())
	watch_signals(manager)

	assert_eq(manager.target_experience, 5.0)
	manager.increment_experience(5)

	assert_eq(manager.current_level, 2)
	assert_eq(manager.current_experience, 0.0)
	assert_eq(manager.target_experience, 12.0)
	assert_signal_emitted_with_parameters(manager, "level_up", [2])


func test_partial_experience_emits_update_without_level_up():
	var manager = add_child_autofree(ExperienceManagerScene.instantiate())
	manager.increment_experience(5) # Reach level 2 (target = 12)
	watch_signals(manager)

	manager.increment_experience(4)

	assert_eq(manager.current_level, 2)
	assert_eq(manager.current_experience, 4.0)
	assert_signal_emitted_with_parameters(manager, "experience_updated", [4.0, 12.0])
	assert_signal_not_emitted(manager, "level_up")


func test_accelerating_curve_and_overflow_carryover():
	var manager = add_child_autofree(ExperienceManagerScene.instantiate())
	assert_eq(manager.get_target_experience_for_level(1), 5.0)
	assert_eq(manager.get_target_experience_for_level(2), 12.0)
	assert_eq(manager.get_target_experience_for_level(3), 21.0)
	assert_eq(manager.get_target_experience_for_level(10), 140.0)

	manager.increment_experience(8) # 5 to level 2, 3 leftover toward 12
	assert_eq(manager.current_level, 2)
	assert_eq(manager.current_experience, 3.0)
	assert_eq(manager.target_experience, 12.0)
