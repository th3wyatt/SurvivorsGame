extends GutTest

const ARENA_TIME_MANAGER_SCENE: PackedScene = preload("res://scenes/manager/arena_time_manager.tscn")
const ENEMY_MANAGER_SCENE: PackedScene = preload("res://scenes/manager/enemy_manager.tscn")
const PLAYER_SCENE: PackedScene = preload("res://scenes/game_object/player/player.tscn")
const RUN_SETUP_SCENE: PackedScene = preload("res://scenes/UI/run_setup_menu.tscn")
const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const TILESET: TileSet = preload("res://resources/tileset.tres")

var _saved_data_backup: Dictionary = {}
var entities_layer: Node2D
var foreground_layer: Node2D


func before_each() -> void:
	_saved_data_backup = MetaProgression.save_data.duplicate(true)
	MetaProgression.save_data = MetaProgression.create_default_save_data()
	MetaProgression._currency_fraction = 0.0
	RunConfig.reset()
	entities_layer = Node2D.new()
	entities_layer.add_to_group("entities_layer")
	add_child(entities_layer)
	foreground_layer = Node2D.new()
	foreground_layer.add_to_group("foreground_layer")
	add_child(foreground_layer)


func after_each() -> void:
	get_tree().paused = false
	MetaProgression.save_data = _saved_data_backup.duplicate(true)
	MetaProgression._currency_fraction = 0.0
	RunConfig.reset()
	if is_instance_valid(entities_layer):
		entities_layer.queue_free()
	if is_instance_valid(foreground_layer):
		foreground_layer.queue_free()
	await get_tree().process_frame


func test_endless_mode_resumes_from_victory_and_scales_difficulty_and_hp() -> void:
	var atm := ARENA_TIME_MANAGER_SCENE.instantiate()
	add_child_autofree(atm)
	atm.elapsed_time = 300.0
	atm.arena_difficulty = 60

	atm.trigger_victory()
	assert_true(get_tree().paused, "Victory should pause tree and show EndScreen")
	assert_almost_eq(MetaProgression.get_best_time("meadow"), 300.0, 0.01, "Victory should record arena best time")

	var end_screen: Node = null
	for child in atm.get_children():
		if child.has_signal("continue_endless_requested"):
			end_screen = child
			break
	assert_not_null(end_screen, "Victory should spawn EndScreen")
	assert_true(end_screen.endless_button.visible, "Continue Endless button should be visible on victory")

	end_screen.on_endless_button_pressed()
	assert_false(get_tree().paused, "Continue Endless should unpause the tree")
	assert_true(atm.is_endless, "ArenaTimeManager should enter Endless Mode")

	var difficulty_signals := [0]
	atm.arena_difficulty_increased.connect(func(_d): difficulty_signals[0] += 1)
	atm._process(60.0)
	assert_almost_eq(atm.get_time_elapsed(), 360.0, 0.01, "Elapsed time should keep climbing past victory")
	assert_eq(atm.arena_difficulty, 72, "Difficulty should keep incrementing every 5s in Endless Mode")
	assert_eq(difficulty_signals[0], 12, "All 12 difficulty intervals over 60s should emit")
	assert_almost_eq(atm.get_endless_hp_multiplier(), 1.12, 0.001, "Endless HP should scale +12% per extra minute")


func test_hard_mode_scales_enemy_stats_and_meta_currency() -> void:
	RunConfig.difficulty_tier = RunConfig.DIFFICULTY_HARD

	var player := PLAYER_SCENE.instantiate() as Node2D
	entities_layer.add_child(player)
	player.global_position = Vector2.ZERO

	var atm := ARENA_TIME_MANAGER_SCENE.instantiate()
	add_child_autofree(atm)
	atm.elapsed_time = 300.0
	atm.start_endless_mode()
	atm.elapsed_time = 420.0 # +2 extra endless minutes => 1.24x endless HP

	var enemy_manager := ENEMY_MANAGER_SCENE.instantiate()
	enemy_manager.arena_time_manager = atm
	add_child_autofree(enemy_manager)

	var expected_hp_mult: float = 1.3 * 2.6 * 1.24
	assert_almost_eq(enemy_manager.get_enemy_hp_multiplier(), expected_hp_mult, 0.001)
	assert_almost_eq(enemy_manager.get_enemy_speed_multiplier(), 1.3, 0.001)

	enemy_manager.on_timer_timeout()
	var spawned_enemy: Node2D = null
	for child in entities_layer.get_children():
		if child.is_in_group("enemy"):
			spawned_enemy = child as Node2D
			break
	assert_not_null(spawned_enemy, "EnemyManager should spawn an enemy")
	var hc := spawned_enemy.get_node("HealthComponent") as HealthComponent
	assert_almost_eq(hc.max_health, 10.0 * expected_hp_mult, 0.05, "Spawned enemy HP should reflect Hard + Run-Time + Endless multipliers")

	var start_currency: int = MetaProgression.get_currency()
	for i in 4:
		MetaProgression.on_experience_collected(1)
	assert_eq(MetaProgression.get_currency(), start_currency + 5, "Hard mode should grant +25% meta currency (4 vials -> 5 XP)")


func test_arena_obstacles_builds_three_layouts_and_keeps_player_spawn_clear() -> void:
	var floor_layer := TileMapLayer.new()
	floor_layer.tile_set = TILESET
	add_child_autofree(floor_layer)

	var obstacles := ArenaObstacles.new()
	obstacles.tile_set = TILESET
	add_child_autofree(obstacles)

	var player_tile := Vector2i(19, 16)

	obstacles.apply_arena_layout("meadow", floor_layer)
	assert_eq(obstacles.get_used_cells().size(), 0, "Meadow should have no interior obstacle tiles")

	obstacles.apply_arena_layout("courtyard", floor_layer)
	assert_gt(obstacles.get_used_cells().size(), 30, "Courtyard should stamp ruined stone pillars and braziers")
	assert_eq(obstacles.get_cell_source_id(Vector2i(11, 9)), ArenaObstacles.SOURCE_COURTYARD, "Courtyard should use custom courtyard tileset source")
	assert_eq(obstacles.landmark_nodes.size(), 2, "Courtyard should place 2 custom fountain monuments")
	assert_eq(obstacles.floor_overlay_layer.get_cell_source_id(Vector2i(-15, -12)), ArenaObstacles.SOURCE_COURTYARD, "Courtyard exterior should be surrounded by castle tiles")
	assert_eq(obstacles.get_cell_source_id(player_tile), -1, "Courtyard must keep player spawn tile clear")

	obstacles.apply_arena_layout("crypt", floor_layer)
	assert_gt(obstacles.get_used_cells().size(), 40, "Crypt should stamp corridor walls and soul braziers")
	assert_eq(obstacles.get_cell_source_id(Vector2i(8, 10)), ArenaObstacles.SOURCE_CRYPT, "Crypt should use custom crypt tileset source")
	assert_eq(obstacles.landmark_nodes.size(), 2, "Crypt should place 2 custom skull altars")
	assert_eq(obstacles.floor_overlay_layer.get_cell_source_id(Vector2i(-15, -12)), ArenaObstacles.SOURCE_CRYPT, "Crypt exterior should be surrounded by cave tiles")
	assert_eq(obstacles.get_cell_source_id(player_tile), -1, "Crypt must keep player spawn tile clear")


func test_run_setup_menu_arena_and_difficulty_selectors_fit_viewport() -> void:
	var menu := RUN_SETUP_SCENE.instantiate() as RunSetupMenu
	add_child_autofree(menu)
	await get_tree().process_frame
	await get_tree().process_frame

	assert_eq(menu.selected_arena_id, "meadow")
	assert_eq(menu.selected_difficulty_tier, RunConfig.DIFFICULTY_NORMAL)

	menu.on_arena_selected("crypt")
	menu.on_difficulty_toggled()
	assert_eq(menu.selected_arena_id, "crypt")
	assert_eq(menu.selected_difficulty_tier, RunConfig.DIFFICULTY_HARD)
	assert_true(menu.arena_buttons["crypt"].disabled, "Selected arena button should be highlighted/disabled")

	var start_rect: Rect2 = menu.start_run_button.get_global_rect()
	var diff_rect: Rect2 = menu.difficulty_button.get_global_rect()
	assert_lte(start_rect.end.y, 360.0, "Start Run button should fit vertically in 360px viewport")
	assert_lte(diff_rect.end.x, 640.0, "Difficulty button should fit horizontally in 640px viewport")


func test_enemy_spawns_stay_inside_arena_walls_on_courtyard_and_crypt() -> void:
	for arena_id in ["courtyard", "crypt"]:
		RunConfig.selected_arena_id = arena_id
		var main := MAIN_SCENE.instantiate()
		add_child(main)
		await get_tree().process_frame

		var obstacles: ArenaObstacles = main.get_node("ArenaObstacles")
		var enemy_manager: Node = main.get_node("EnemyManager")
		var player: Node2D = main.get_node("%Player")
		assert_true(obstacles.has_playable_bounds(), "%s should compute playable arena bounds" % arena_id)

		for test_pos in [player.global_position, Vector2(-170, -160), Vector2(790, 560)]:
			player.global_position = test_pos
			for _i in 30:
				var spawn_pos: Vector2 = enemy_manager.get_spawn_position()
				assert_true(
					obstacles.is_point_valid_spawn(spawn_pos),
					"%s enemy spawn %s from %s must be inside outer walls and clear of obstacles" % [arena_id, str(spawn_pos), str(test_pos)]
				)

		main.queue_free()
		await get_tree().process_frame
