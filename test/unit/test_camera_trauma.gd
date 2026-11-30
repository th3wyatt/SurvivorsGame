extends GutTest

const CAMERA_SCENE: PackedScene = preload("res://scenes/game_object/game_camera/game_camera.tscn")
const OPTIONS_MENU_SCENE: PackedScene = preload("res://scenes/UI/options_menu.tscn")
const HURT_BOX_SCENE: PackedScene = preload("res://scenes/component/hurt_box_component.tscn")
const HEALTH_COMPONENT_SCENE: PackedScene = preload("res://scenes/component/health_component.tscn")
const PLAYER_SCENE: PackedScene = preload("res://scenes/game_object/player/player.tscn")
const ANVIL_ABILITY_SCENE: PackedScene = preload("res://scenes/ability/anvil_ability/anvil_ability.tscn")
const EXPERIENCE_VIAL_SCRIPT := preload("res://scenes/game_object/experience_vial/experience_vial.gd")

var _test_settings_path: String = ""
var _orig_settings_path: String = ""
var _orig_shake_enabled: bool = true
var _orig_damage_numbers_enabled: bool = true
var _orig_sfx_db: float = 0.0
var _orig_sfx_muted: bool = false
var _orig_music_db: float = 0.0
var _orig_music_muted: bool = false


func _resolve_writable_test_settings_path() -> String:
	var candidates: Array[String] = [
		"user://test_settings.cfg",
		ProjectSettings.globalize_path("res://.godot/test_settings.cfg"),
	]
	for candidate in candidates:
		var probe := FileAccess.open(candidate, FileAccess.WRITE)
		if probe != null:
			probe.close()
			DirAccess.remove_absolute(ProjectSettings.globalize_path(candidate))
			return candidate
	return candidates[0]


func before_each() -> void:
	_orig_settings_path = RunConfig.settings_path
	_test_settings_path = _resolve_writable_test_settings_path()
	RunConfig.settings_path = _test_settings_path

	_orig_shake_enabled = RunConfig.screen_shake_enabled
	_orig_damage_numbers_enabled = RunConfig.damage_numbers_enabled
	var sfx_idx: int = AudioServer.get_bus_index("sfx")
	if sfx_idx >= 0:
		_orig_sfx_db = AudioServer.get_bus_volume_db(sfx_idx)
		_orig_sfx_muted = AudioServer.is_bus_mute(sfx_idx)
	var music_idx: int = AudioServer.get_bus_index("music")
	if music_idx >= 0:
		_orig_music_db = AudioServer.get_bus_volume_db(music_idx)
		_orig_music_muted = AudioServer.is_bus_mute(music_idx)
	RunConfig.screen_shake_enabled = true
	RunConfig.damage_numbers_enabled = true
	RunConfig.set_bus_percent("sfx", 1.0)
	RunConfig.set_bus_percent("music", 1.0)
	EXPERIENCE_VIAL_SCRIPT.reset_pitch_chain()


func after_each() -> void:
	get_tree().paused = false
	GameEvents.reset_hitstop()
	RunConfig.settings_path = _orig_settings_path
	RunConfig.screen_shake_enabled = _orig_shake_enabled
	RunConfig.damage_numbers_enabled = _orig_damage_numbers_enabled
	var sfx_idx: int = AudioServer.get_bus_index("sfx")
	if sfx_idx >= 0:
		AudioServer.set_bus_volume_db(sfx_idx, _orig_sfx_db)
		AudioServer.set_bus_mute(sfx_idx, _orig_sfx_muted)
	var music_idx: int = AudioServer.get_bus_index("music")
	if music_idx >= 0:
		AudioServer.set_bus_volume_db(music_idx, _orig_music_db)
		AudioServer.set_bus_mute(music_idx, _orig_music_muted)
	var abs_path: String = ProjectSettings.globalize_path(_test_settings_path)
	if FileAccess.file_exists(abs_path):
		DirAccess.remove_absolute(abs_path)
	EXPERIENCE_VIAL_SCRIPT.reset_pitch_chain()


func test_camera_trauma_clamps_snaps_to_pixels_decays_and_clears_on_pause() -> void:
	var camera := CAMERA_SCENE.instantiate() as Camera2D
	add_child_autofree(camera)

	camera.add_trauma(0.6)
	assert_almost_eq(camera.trauma, 0.6, 0.001)
	camera.add_trauma(0.8)
	assert_almost_eq(camera.trauma, 1.0, 0.001, "Trauma should clamp at 1.0")

	camera.update_shake(0.01)
	assert_lt(camera.trauma, 1.0, "Trauma should decay over time")
	assert_eq(camera.offset, camera.offset.round(), "Pixel-art camera shake should snap to integer pixels")
	assert_lte(absf(camera.offset.x), camera.MAX_OFFSET.x)
	assert_lte(absf(camera.offset.y), camera.MAX_OFFSET.y)

	camera.notification(Node.NOTIFICATION_PAUSED)
	assert_eq(camera.trauma, 0.0, "Pausing should clear remaining camera trauma")
	assert_eq(camera.offset, Vector2.ZERO, "Pausing should zero camera shake offset")

	camera.add_trauma(0.9)
	camera.update_shake(1.0)
	assert_eq(camera.trauma, 0.0, "Trauma should fully decay to 0.0")
	assert_eq(camera.offset, Vector2.ZERO)


func test_camera_respects_screen_shake_disabled_setting() -> void:
	var camera := CAMERA_SCENE.instantiate() as Camera2D
	add_child_autofree(camera)

	RunConfig.screen_shake_enabled = false
	camera.add_trauma(0.9)
	camera.update_shake(0.01)
	assert_eq(camera.offset, Vector2.ZERO, "Camera offset must stay zero when screen shake is disabled")


func test_camera_responds_to_game_events_signals() -> void:
	var camera := CAMERA_SCENE.instantiate() as Camera2D
	add_child_autofree(camera)

	GameEvents.emit_screen_shake_requested(0.35)
	assert_almost_eq(camera.trauma, 0.35, 0.001)

	GameEvents.emit_player_damaged()
	assert_almost_eq(camera.trauma, 0.80, 0.001)


func test_run_config_settings_roundtrip_including_zero_volume_and_corrupt_file() -> void:
	RunConfig.screen_shake_enabled = false
	RunConfig.damage_numbers_enabled = false
	RunConfig.set_bus_percent("sfx", 0.0)
	RunConfig.set_bus_percent("music", 0.65)

	var save_err: Error = RunConfig.save_settings()
	assert_eq(save_err, OK, "Settings should save cleanly to isolated test path")

	RunConfig.screen_shake_enabled = true
	RunConfig.damage_numbers_enabled = true
	RunConfig.set_bus_percent("sfx", 1.0)
	RunConfig.set_bus_percent("music", 1.0)

	RunConfig.load_settings()
	assert_false(RunConfig.screen_shake_enabled)
	assert_false(RunConfig.damage_numbers_enabled)
	assert_almost_eq(RunConfig.get_bus_percent("sfx"), 0.0, 0.001, "0.0 SFX volume should reload cleanly as muted")
	assert_true(AudioServer.is_bus_mute(AudioServer.get_bus_index("sfx")))
	assert_almost_eq(RunConfig.get_bus_percent("music"), 0.65, 0.02)

	# Corrupt / mismatched types should fall back cleanly without crashing or producing NaN
	var bad_cfg := ConfigFile.new()
	bad_cfg.set_value("gameplay", "screen_shake", "not_a_bool")
	bad_cfg.set_value("gameplay", "damage_numbers", [1, 2, 3])
	bad_cfg.set_value("audio", "sfx", NAN)
	bad_cfg.set_value("audio", "music", "loud")
	assert_eq(bad_cfg.save(_test_settings_path), OK)

	RunConfig.load_settings()
	assert_true(RunConfig.screen_shake_enabled, "Invalid bool should fall back to true")
	assert_true(RunConfig.damage_numbers_enabled, "Invalid bool should fall back to true")
	assert_almost_eq(RunConfig.get_bus_percent("sfx"), 1.0, 0.01, "NaN volume should fall back to 1.0")
	assert_almost_eq(RunConfig.get_bus_percent("music"), 1.0, 0.01, "String volume should fall back to 1.0")


func test_hurtbox_respects_damage_numbers_toggle() -> void:
	var foreground := Node2D.new()
	foreground.add_to_group("foreground_layer")
	add_child_autofree(foreground)

	var health := HEALTH_COMPONENT_SCENE.instantiate() as HealthComponent
	health.max_health = 50.0
	add_child_autofree(health)

	var hurtbox := HURT_BOX_SCENE.instantiate() as HurtBoxComponent
	hurtbox.health_component = health
	add_child_autofree(hurtbox)

	var hitbox := HitboxComponent.new()
	hitbox.damage = 5.0
	hitbox.source_id = "sword"
	add_child_autofree(hitbox)

	RunConfig.damage_numbers_enabled = false
	hurtbox.on_area_entered(hitbox)
	assert_eq(foreground.get_child_count(), 0)

	RunConfig.damage_numbers_enabled = true
	hurtbox.on_area_entered(hitbox)
	assert_eq(foreground.get_child_count(), 1)


func test_options_menu_fits_viewport_saves_on_interaction_and_works_paused() -> void:
	get_tree().paused = true
	var menu := OPTIONS_MENU_SCENE.instantiate()
	menu.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child_autofree(menu)
	await get_tree().process_frame

	assert_false(FileAccess.file_exists(ProjectSettings.globalize_path(_test_settings_path)), "Opening OptionsMenu should not write settings.cfg")

	var panel := menu.get_node("MarginContainer/PanelContainer") as Control
	var panel_rect: Rect2 = panel.get_global_rect()
	assert_lte(panel_rect.size.x, 640.0, "Options panel width must fit 640px viewport")
	assert_lte(panel_rect.size.y, 360.0, "Options panel height must fit 360px viewport")

	assert_eq(menu.screen_shake_button.text, "On")
	assert_eq(menu.damage_numbers_button.text, "On")

	menu.on_audio_slider_changed(0.35, "sfx")
	assert_almost_eq(RunConfig.get_bus_percent("sfx"), 0.35, 0.02)
	assert_false(FileAccess.file_exists(ProjectSettings.globalize_path(_test_settings_path)), "Slider step should not save until drag ends")

	menu.on_audio_slider_drag_ended(true)
	assert_true(FileAccess.file_exists(ProjectSettings.globalize_path(_test_settings_path)), "Ending slider drag should persist settings")

	menu.on_screen_shake_pressed()
	assert_false(RunConfig.screen_shake_enabled)
	assert_eq(menu.screen_shake_button.text, "Off")

	menu.on_damage_numbers_pressed()
	assert_false(RunConfig.damage_numbers_enabled)
	assert_eq(menu.damage_numbers_button.text, "Off")


func test_hitstop_scales_extends_and_restores_even_while_paused() -> void:
	GameEvents.request_hitstop(0.03, 0.08)
	assert_almost_eq(Engine.time_scale, 0.08, 0.001, "Hitstop should apply time_scale immediately")

	# Overlapping stronger/longer hitstop should extend rather than being dropped
	GameEvents.request_hitstop(0.06, 0.04)
	assert_almost_eq(Engine.time_scale, 0.04, 0.001, "Stronger overlapping hitstop should apply lower time_scale")

	# Pausing mid-hitstop must not trap Engine.time_scale at 0.04
	get_tree().paused = true
	await get_tree().create_timer(0.10, true, false, true).timeout
	assert_almost_eq(Engine.time_scale, 1.0, 0.001, "Engine.time_scale must restore to 1.0 after hitstop even while paused")


func test_anvil_impact_emits_shake_only_for_lead_anvil() -> void:
	var received: Array[float] = []
	var listener := func(t: float) -> void: received.append(t)
	GameEvents.screen_shake_requested.connect(listener)

	var lead_anvil := ANVIL_ABILITY_SCENE.instantiate()
	lead_anvil.emit_impact_shake = true
	add_child_autofree(lead_anvil)

	var extra_anvil := ANVIL_ABILITY_SCENE.instantiate()
	extra_anvil.emit_impact_shake = false
	add_child_autofree(extra_anvil)

	extra_anvil.on_impact()
	assert_eq(received.size(), 0, "Secondary volley anvils should not double-trigger shake")

	lead_anvil.on_impact()
	assert_eq(received.size(), 1, "Lead anvil impact should emit shake once")
	assert_almost_eq(received[0], 0.38, 0.001)

	GameEvents.screen_shake_requested.disconnect(listener)


func test_player_level_up_burst_spawns_vfx_on_foreground() -> void:
	var foreground := Node2D.new()
	foreground.add_to_group("foreground_layer")
	add_child_autofree(foreground)

	var player := PLAYER_SCENE.instantiate()
	add_child_autofree(player)
	player.spawn_level_up_burst()

	assert_not_null(foreground.get_node_or_null("LevelUpBurstRing"))
	assert_not_null(foreground.get_node_or_null("LevelUpBurstParticles"))


func test_experience_vial_pitch_chain_throttles_ramps_and_resets() -> void:
	var p0: float = EXPERIENCE_VIAL_SCRIPT.try_get_collect_pitch(1000)
	var throttled: float = EXPERIENCE_VIAL_SCRIPT.try_get_collect_pitch(1005)
	var p1: float = EXPERIENCE_VIAL_SCRIPT.try_get_collect_pitch(1030)
	var p2: float = EXPERIENCE_VIAL_SCRIPT.try_get_collect_pitch(1060)

	assert_almost_eq(p0, 0.95, 0.001)
	assert_eq(throttled, -1.0, "Same-burst pickups within 25ms should be throttled without advancing chain")
	assert_almost_eq(p1, 0.99, 0.001, "Next unthrottled pickup should step cleanly by one PITCH_STEP")
	assert_almost_eq(p2, 1.03, 0.001, "Third unthrottled pickup should step cleanly by another PITCH_STEP")

	var capped: float = 0.0
	for i in 25:
		capped = EXPERIENCE_VIAL_SCRIPT.try_get_collect_pitch(1090 + (i * 30))
	assert_almost_eq(capped, 1.55, 0.001, "Pitch ramp should clamp at MAX_PITCH")

	var reset_pitch: float = EXPERIENCE_VIAL_SCRIPT.try_get_collect_pitch(5000)
	assert_almost_eq(reset_pitch, 0.95, 0.001, "Pitch should reset to BASE_PITCH after chain window expires")
