extends GutTest

const ARENA_TIME_MANAGER_SCENE: PackedScene = preload("res://scenes/manager/arena_time_manager.tscn")
const ENEMY_MANAGER_SCENE: PackedScene = preload("res://scenes/manager/enemy_manager.tscn")
const BOSS_HEALTH_BAR_SCENE: PackedScene = preload("res://scenes/UI/boss_health_bar.tscn")
const PLAYER_SCENE: PackedScene = preload("res://scenes/game_object/player/player.tscn")
const CYCLOPS_BOSS_SCENE: PackedScene = preload("res://scenes/game_object/cyclops_boss/cyclops_boss.tscn")


func after_each() -> void:
	get_tree().paused = false
	if GameEvents != null and GameEvents.has_method("reset_hitstop"):
		GameEvents.reset_hitstop()


func _create_boss_fixture() -> Dictionary:
	var entities := Node2D.new()
	entities.add_to_group("entities_layer")
	add_child_autofree(entities)

	var player: Node = PLAYER_SCENE.instantiate()
	entities.add_child(player)
	player.global_position = Vector2.ZERO

	var arena_time: Node = ARENA_TIME_MANAGER_SCENE.instantiate()
	add_child_autofree(arena_time)

	var enemy_manager: Node = ENEMY_MANAGER_SCENE.instantiate()
	enemy_manager.arena_time_manager = arena_time
	add_child_autofree(enemy_manager)

	var boss_bar: Node = BOSS_HEALTH_BAR_SCENE.instantiate()
	add_child_autofree(boss_bar)

	return {
		"entities": entities,
		"player": player,
		"arena_time": arena_time,
		"enemy_manager": enemy_manager,
		"boss_bar": boss_bar,
	}


func test_timer_timeout_spawns_cyclops_without_immediate_victory() -> void:
	var fixture: Dictionary = _create_boss_fixture()
	var arena_time: Node = fixture["arena_time"]
	var enemy_manager: Node = fixture["enemy_manager"]
	var boss_bar: Node = fixture["boss_bar"]

	assert_false(arena_time.boss_phase_active)
	assert_false(arena_time.victory_triggered)
	assert_false(boss_bar.container.visible)

	arena_time.on_timer_timeout()

	assert_true(arena_time.boss_phase_active)
	assert_false(arena_time.victory_triggered)
	assert_true(enemy_manager.boss_spawned)
	assert_true(boss_bar.container.visible)
	assert_eq(boss_bar.boss_name_label.text, "CYCLOPS")

	var bosses: Array[Node] = get_tree().get_nodes_in_group("boss")
	assert_eq(bosses.size(), 1)
	assert_true(bosses[0] is CyclopsBoss)
	assert_true(bosses[0].is_in_group("enemy"))


func test_boss_health_bar_tracks_damage_and_defeat_triggers_victory() -> void:
	var fixture: Dictionary = _create_boss_fixture()
	var arena_time: Node = fixture["arena_time"]
	arena_time.victory_delay = 0.05
	var boss_bar: Node = fixture["boss_bar"]

	arena_time.on_timer_timeout()
	var boss := get_tree().get_first_node_in_group("boss") as CyclopsBoss
	assert_not_null(boss)

	boss.health_component.damage(400.0)
	assert_almost_eq(boss_bar.health_progress_bar.value, 0.5, 0.01)
	assert_false(arena_time.victory_triggered)

	boss.health_component.damage(400.0)
	await get_tree().process_frame

	assert_true(arena_time.victory_triggered)
	assert_false(boss_bar.container.visible)
	assert_almost_eq(boss_bar.health_progress_bar.value, 0.0, 0.001)
	assert_null(arena_time.get_node_or_null("EndScreen"), "EndScreen should wait for victory_delay so boss death juice plays")

	await get_tree().create_timer(0.12, true, false, true).timeout

	var end_screen: Node = arena_time.get_node_or_null("EndScreen")
	assert_not_null(end_screen)
	assert_eq(end_screen.get_node("%TitleLabel").text, "Victory")
	assert_eq(end_screen.get_node("%DescriptionLabel").text, "You defeated the Cyclops!")


func test_cyclops_boss_scene_loads_and_velocity_jump_eases_cleanly() -> void:
	var boss := CYCLOPS_BOSS_SCENE.instantiate() as CyclopsBoss
	add_child_autofree(boss)

	boss.velocity_component.jump_to_target(Vector2.ZERO, Vector2(100, 0), 0.0)
	assert_eq(boss.velocity_component.target_position, Vector2.ZERO)

	boss.velocity_component.jump_to_target(Vector2.ZERO, Vector2(100, 0), 1.0)
	assert_eq(boss.velocity_component.target_position, Vector2(100, 0))


func test_mini_boss_spawns_at_difficulty_30_and_does_not_trigger_victory() -> void:
	var foreground := Node2D.new()
	foreground.add_to_group("foreground_layer")
	add_child_autofree(foreground)

	var fixture: Dictionary = _create_boss_fixture()
	var arena_time: Node = fixture["arena_time"]
	var enemy_manager: Node = fixture["enemy_manager"]
	var boss_bar: Node = fixture["boss_bar"]

	enemy_manager.on_arena_difficulty_increased(30)
	assert_true(enemy_manager.mini_boss_spawned)
	assert_true(boss_bar.container.visible)
	assert_eq(boss_bar.boss_name_label.text, "NECROMANCER LORD")

	var mini_boss := get_tree().get_first_node_in_group("mini_boss") as NecromancerMiniBoss
	assert_not_null(mini_boss)
	assert_false(mini_boss.is_final_boss)

	var fired: Array[EnemyProjectile] = mini_boss.fire_radial_volley()
	assert_eq(fired.size(), NecromancerMiniBoss.VOLLEY_COUNT)

	var summoned: Array[Node2D] = mini_boss.summon_minions()
	assert_eq(summoned.size(), NecromancerMiniBoss.SUMMON_COUNT)

	mini_boss.health_component.damage(500.0)
	await get_tree().process_frame

	assert_false(arena_time.victory_triggered)
	assert_false(boss_bar.container.visible)


func test_cyclops_enrages_at_half_health_and_expands_shockwave_volley() -> void:
	var foreground := Node2D.new()
	foreground.add_to_group("foreground_layer")
	add_child_autofree(foreground)

	var entities := Node2D.new()
	entities.add_to_group("entities_layer")
	add_child_autofree(entities)

	var boss := CYCLOPS_BOSS_SCENE.instantiate() as CyclopsBoss
	entities.add_child(boss)

	assert_false(boss.is_enraged)
	var base_volley: Array[EnemyProjectile] = boss.fire_shockwave_volley()
	assert_eq(base_volley.size(), CyclopsBoss.BASE_VOLLEY_COUNT)

	boss.health_component.damage(400.0)
	assert_true(boss.is_enraged)
	assert_eq(boss.velocity_component.max_speed, CyclopsBoss.ENRAGE_SPEED)
	assert_almost_eq(boss.jump_timer.wait_time, CyclopsBoss.ENRAGE_JUMP_WAIT_TIME, 0.01)

	var enraged_volley: Array[EnemyProjectile] = boss.fire_shockwave_volley()
	assert_eq(enraged_volley.size(), CyclopsBoss.ENRAGED_VOLLEY_COUNT)


func test_enemy_manager_scales_enemy_hp_over_five_minute_run() -> void:
	var fixture: Dictionary = _create_boss_fixture()
	var arena_time: Node = fixture["arena_time"]
	var enemy_manager: Node = fixture["enemy_manager"]

	arena_time.elapsed_time = 0.0
	assert_almost_eq(enemy_manager.get_enemy_hp_multiplier(), 1.0, 0.001)

	arena_time.elapsed_time = 150.0
	assert_almost_eq(enemy_manager.get_enemy_hp_multiplier(), 1.8, 0.001)

	arena_time.elapsed_time = 300.0
	assert_almost_eq(enemy_manager.get_enemy_hp_multiplier(), 2.6, 0.001)
