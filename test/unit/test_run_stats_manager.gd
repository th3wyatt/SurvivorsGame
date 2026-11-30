extends GutTest

const RUN_STATS_SCENE: PackedScene = preload("res://scenes/manager/run_stats_manager.tscn")
const END_SCREEN_SCENE: PackedScene = preload("res://scenes/UI/end_screen.tscn")
const EXPERIENCE_MANAGER_SCENE: PackedScene = preload("res://scenes/manager/experience_manager.tscn")

var _saved_data_backup: Dictionary = {}


func before_each() -> void:
	_saved_data_backup = MetaProgression.save_data.duplicate(true)
	MetaProgression.save_data = MetaProgression.create_default_save_data()


func after_each() -> void:
	get_tree().paused = false
	MetaProgression.save_data = _saved_data_backup.duplicate(true)
	await get_tree().process_frame


func test_run_stats_tracks_kills_damage_dps_and_guards_zero_elapsed() -> void:
	var exp_mgr := EXPERIENCE_MANAGER_SCENE.instantiate()
	add_child_autofree(exp_mgr)

	var stats := RUN_STATS_SCENE.instantiate() as RunStatsManager
	stats.experience_manager = exp_mgr
	add_child_autofree(stats)

	GameEvents.emit_damage_dealt("sword", 40.0, false)
	GameEvents.emit_damage_dealt("fireball", 120.0, true)
	GameEvents.emit_damage_dealt("sword", 20.0, false)
	GameEvents.emit_damage_dealt("lightning", 20.0, false)
	GameEvents.emit_enemy_killed(null)
	GameEvents.emit_enemy_killed(null)
	GameEvents.emit_experience_vial_collected(5.0)
	exp_mgr.level_up.emit(3)

	# Zero elapsed time must not divide by zero
	var zero_summary: Dictionary = stats.get_summary(0.0)
	assert_eq(zero_summary["kills"], 2)
	assert_eq(zero_summary["highest_level"], 3)
	assert_eq(zero_summary["xp_collected"], 5)
	assert_eq(zero_summary["meta_currency_earned"], 5)
	assert_almost_eq(float(zero_summary["total_damage"]), 200.0, 0.01)
	assert_eq(zero_summary["weapons"].size(), 3)
	assert_eq(zero_summary["weapons"][0]["id"], "fireball", "Highest-damage weapon should sort first")
	assert_almost_eq(float(zero_summary["weapons"][0]["dps"]), 120.0, 0.01)
	assert_almost_eq(float(zero_summary["weapons"][0]["share"]), 0.6, 0.001)

	# Non-zero elapsed time uses float division
	var timed_summary: Dictionary = stats.get_summary(40.0)
	assert_almost_eq(float(timed_summary["weapons"][0]["dps"]), 3.0, 0.01, "120 dmg / 40s = 3.0 DPS")
	assert_almost_eq(float(timed_summary["weapons"][1]["dps"]), 1.5, 0.01, "60 dmg / 40s = 1.5 DPS")


func test_end_screen_displays_run_stats_and_fits_viewport() -> void:
	var stats := RUN_STATS_SCENE.instantiate() as RunStatsManager
	add_child_autofree(stats)

	for pair in [["fireball", 600.0], ["sword", 400.0], ["lightning", 300.0], ["axe", 200.0], ["anvil", 150.0], ["frost_aura", 100.0]]:
		GameEvents.emit_damage_dealt(pair[0], pair[1], false)
	for _i in 25:
		GameEvents.emit_enemy_killed(null)

	var summary: Dictionary = stats.get_summary(125.0)
	var end_screen := END_SCREEN_SCENE.instantiate()
	add_child_autofree(end_screen)
	end_screen.set_victory("You defeated the Cyclops!", true)
	end_screen.set_run_stats(summary)
	await get_tree().process_frame
	await get_tree().process_frame

	assert_true(end_screen.stats_container.visible, "Stats container should become visible")
	assert_eq(end_screen.time_stat_label.text, "Time: 2:05")
	assert_eq(end_screen.kills_stat_label.text, "Defeated: 25")
	assert_eq(end_screen.weapon_stats_list.get_child_count(), end_screen.MAX_DISPLAYED_WEAPONS, "Should cap weapon rows at MAX_DISPLAYED_WEAPONS")

	var panel_rect: Rect2 = end_screen.panel_container.get_global_rect()
	assert_lte(panel_rect.size.y, 356.0, "EndScreen panel with 5 weapons + Endless button should fit within 360px height")
	assert_lte(panel_rect.size.x, 636.0, "EndScreen panel should fit within 640px width")
