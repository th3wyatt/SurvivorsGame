extends GutTest

const ExperienceManagerScene = preload("res://scenes/manager/experience_manager.tscn")


func test_level_up_increments_level_and_target_experience():
	var manager = add_child_autofree(ExperienceManagerScene.instantiate())
	watch_signals(manager)

	manager.increment_experience(1)

	assert_eq(manager.current_level, 2)
	assert_eq(manager.current_experience, 0)
	assert_eq(manager.target_experience, 6)
	assert_signal_emitted_with_parameters(manager, "level_up", [2])


func test_partial_experience_emits_update_without_level_up():
	var manager = add_child_autofree(ExperienceManagerScene.instantiate())
	manager.increment_experience(1) # Reach level 2 (target = 6)
	watch_signals(manager)

	manager.increment_experience(3)

	assert_eq(manager.current_level, 2)
	assert_eq(manager.current_experience, 3.0)
	assert_signal_emitted_with_parameters(manager, "experience_updated", [3.0, 6])
	assert_signal_not_emitted(manager, "level_up")
