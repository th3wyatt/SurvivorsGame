extends GutTest

const ENEMY_MANAGER_SCENE: PackedScene = preload("res://scenes/manager/enemy_manager.tscn")
const PLAYER_SCENE: PackedScene = preload("res://scenes/game_object/player/player.tscn")
const WAVE_ANNOUNCEMENT_SCENE: PackedScene = preload("res://scenes/UI/wave_announcement_ui.tscn")


func _create_wave_fixture() -> Dictionary:
	var entities := Node2D.new()
	entities.add_to_group("entities_layer")
	add_child_autofree(entities)

	var player: Node = PLAYER_SCENE.instantiate()
	entities.add_child(player)
	player.global_position = Vector2.ZERO

	var manager: Node = ENEMY_MANAGER_SCENE.instantiate()
	add_child_autofree(manager)

	var wave_ui: Node = WAVE_ANNOUNCEMENT_SCENE.instantiate()
	add_child_autofree(wave_ui)

	return {
		"entities": entities,
		"player": player,
		"manager": manager,
		"wave_ui": wave_ui,
	}


func test_swarm_wave_fires_once_at_exact_difficulty_and_announces() -> void:
	var fixture: Dictionary = _create_wave_fixture()
	var entities: Node2D = fixture["entities"]
	var manager: Node = fixture["manager"]
	var wave_ui: Node = fixture["wave_ui"]

	assert_false(wave_ui.banner.visible)
	manager.on_arena_difficulty_increased(20)

	# 1 player + 10 bats
	assert_eq(entities.get_child_count(), 11)
	assert_true(wave_ui.banner.visible)
	assert_eq(wave_ui.label.text, "Bat Swarm Incoming!")

	# Calling same difficulty again must not double-fire
	manager.on_arena_difficulty_increased(20)
	assert_eq(entities.get_child_count(), 11)


func test_encirclement_ring_spawns_circle_around_player() -> void:
	var fixture: Dictionary = _create_wave_fixture()
	var entities: Node2D = fixture["entities"]
	var manager: Node = fixture["manager"]
	var wave_ui: Node = fixture["wave_ui"]

	manager.on_arena_difficulty_increased(40)
	# 1 player + 16 ring enemies
	assert_eq(entities.get_child_count(), 17)
	assert_eq(wave_ui.label.text, "Surrounded! Break the Ring!")

	var enemies_checked: int = 0
	for child in entities.get_children():
		if child.is_in_group("enemy"):
			enemies_checked += 1
			assert_almost_eq((child as Node2D).global_position.length(), float(manager.RING_SPAWN_RADIUS), 1.0)
	assert_eq(enemies_checked, 16)


func test_elite_pack_applies_elite_buffs_and_group() -> void:
	var fixture: Dictionary = _create_wave_fixture()
	var manager: Node = fixture["manager"]
	var wave_ui: Node = fixture["wave_ui"]

	manager.on_arena_difficulty_increased(26)
	assert_eq(wave_ui.label.text, "Elite Charger Pack!")

	var elites: Array[Node] = get_tree().get_nodes_in_group("elite")
	assert_eq(elites.size(), 3)
	for elite in elites:
		var hc := elite.get_node("HealthComponent") as HealthComponent
		assert_almost_eq(hc.max_health, 56.0, 0.01)
		assert_almost_eq(hc.current_health, 56.0, 0.01)
		assert_almost_eq((elite.get_node("Visuals") as Node2D).scale.x, 1.25, 0.01)
		assert_almost_eq(elite.get_node("VialDropComponent").drop_percent, 1.6, 0.01)


func test_enemy_manager_enforces_active_cap_recycles_distant_and_always_spawns_boss() -> void:
	var fixture: Dictionary = _create_wave_fixture()
	var manager: Node = fixture["manager"]
	var entities: Node2D = fixture["entities"]
	manager.max_active_enemies = 5
	manager.number_to_spawn = 4

	# First spawn adds 4 enemies; second spawn only adds 1 to hit cap of 5
	manager.on_timer_timeout()
	assert_eq(manager.get_active_enemy_count(), 4)
	manager.on_timer_timeout()
	assert_eq(manager.get_active_enemy_count(), 5)

	# Move all 5 enemies close to the player -> third tick must NOT exceed cap
	for child in entities.get_children():
		if child.is_in_group("enemy"):
			(child as Node2D).global_position = Vector2(120, 0)
	manager.on_timer_timeout()
	assert_eq(manager.get_active_enemy_count(), 5, "Regular spawns must never exceed max_active_enemies")

	# Move one enemy far off-screen (> RECYCLE_DISTANCE) -> next tick recycles it cleanly
	var distant_enemy: Node2D = null
	for child in entities.get_children():
		if child.is_in_group("enemy"):
			distant_enemy = child as Node2D
			distant_enemy.global_position = Vector2(900, 0)
			break
	manager.on_timer_timeout()
	assert_true(distant_enemy.is_queued_for_deletion(), "Distant off-screen enemy should be recycled at cap")
	assert_eq(manager.get_active_enemy_count(), 5, "Active enemy count should remain at cap after recycling")

	# Bosses must ALWAYS spawn even when at the regular enemy cap
	var boss: Node2D = manager.spawn_boss()
	assert_not_null(boss, "Boss must still spawn even when at max_active_enemies")
	if GameEvents != null and GameEvents.has_method("reset_hitstop"):
		GameEvents.reset_hitstop()

	# Batch spawn count caps at MAX_SPAWN_BATCH
	for i in 20:
		manager.on_arena_difficulty_increased((i + 1) * 6)
	assert_lte(manager.number_to_spawn, manager.MAX_SPAWN_BATCH)
