extends GutTest

const ARENA_TIME_MANAGER_SCENE: PackedScene = preload("res://scenes/manager/arena_time_manager.tscn")
const ENEMY_MANAGER_SCENE: PackedScene = preload("res://scenes/manager/enemy_manager.tscn")
const BOSS_HEALTH_BAR_SCENE: PackedScene = preload("res://scenes/UI/boss_health_bar.tscn")
const PLAYER_SCENE: PackedScene = preload("res://scenes/game_object/player/player.tscn")
const CYCLOPS_BOSS_SCENE: PackedScene = preload("res://scenes/game_object/cyclops_boss/cyclops_boss.tscn")


func after_each() -> void:
	get_tree().paused = false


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
	var boss_bar: Node = fixture["boss_bar"]

	arena_time.on_timer_timeout()
	var boss := get_tree().get_first_node_in_group("boss") as CyclopsBoss
	assert_not_null(boss)

	boss.health_component.damage(250.0)
	assert_almost_eq(boss_bar.health_progress_bar.value, 0.5, 0.01)
	assert_false(arena_time.victory_triggered)

	boss.health_component.damage(250.0)
	await get_tree().process_frame

	assert_true(arena_time.victory_triggered)
	assert_false(boss_bar.container.visible)
	assert_almost_eq(boss_bar.health_progress_bar.value, 0.0, 0.001)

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
