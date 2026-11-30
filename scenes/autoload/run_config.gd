extends Node

const SETTINGS_PATH: String = "user://settings.cfg"

const DIFFICULTY_NORMAL: int = 0
const DIFFICULTY_HARD: int = 1

const ARENA_MEADOW: String = "meadow"
const ARENA_COURTYARD: String = "courtyard"
const ARENA_CRYPT: String = "crypt"

const HARD_ENEMY_HP_MULTIPLIER: float = 1.3
const HARD_ENEMY_SPEED_MULTIPLIER: float = 1.3
const HARD_CURRENCY_MULTIPLIER: float = 1.25

var selected_character: CharacterDefinition = null
var selected_arena_id: String = ARENA_MEADOW
var difficulty_tier: int = DIFFICULTY_NORMAL

var screen_shake_enabled: bool = true
var damage_numbers_enabled: bool = true
var settings_path: String = SETTINGS_PATH


func _ready() -> void:
	load_settings()


func is_hard_mode() -> bool:
	return difficulty_tier == DIFFICULTY_HARD


func get_enemy_hp_multiplier() -> float:
	return HARD_ENEMY_HP_MULTIPLIER if is_hard_mode() else 1.0


func get_enemy_speed_multiplier() -> float:
	return HARD_ENEMY_SPEED_MULTIPLIER if is_hard_mode() else 1.0


func get_currency_multiplier() -> float:
	return HARD_CURRENCY_MULTIPLIER if is_hard_mode() else 1.0


func load_settings(path: String = "") -> void:
	var target_path: String = path if !path.is_empty() else settings_path
	var cfg := ConfigFile.new()
	if cfg.load(target_path) != OK:
		return
	screen_shake_enabled = _read_bool(cfg, "gameplay", "screen_shake", true)
	damage_numbers_enabled = _read_bool(cfg, "gameplay", "damage_numbers", true)
	set_bus_percent("sfx", _read_unit_float(cfg, "audio", "sfx", 1.0))
	set_bus_percent("music", _read_unit_float(cfg, "audio", "music", 1.0))


func save_settings(path: String = "") -> Error:
	var target_path: String = path if !path.is_empty() else settings_path
	var cfg := ConfigFile.new()
	cfg.set_value("gameplay", "screen_shake", screen_shake_enabled)
	cfg.set_value("gameplay", "damage_numbers", damage_numbers_enabled)
	cfg.set_value("audio", "sfx", get_bus_percent("sfx"))
	cfg.set_value("audio", "music", get_bus_percent("music"))
	var err: Error = cfg.save(target_path)
	if err != OK:
		push_warning("RunConfig: failed to save settings to %s (error %d)" % [target_path, err])
	return err


func _read_bool(cfg: ConfigFile, section: String, key: String, fallback: bool) -> bool:
	var raw: Variant = cfg.get_value(section, key, fallback)
	if typeof(raw) == TYPE_BOOL:
		return raw
	return fallback


func _read_unit_float(cfg: ConfigFile, section: String, key: String, fallback: float) -> float:
	var raw: Variant = cfg.get_value(section, key, fallback)
	var val: float = fallback
	if typeof(raw) == TYPE_FLOAT or typeof(raw) == TYPE_INT:
		val = float(raw)
	if is_nan(val) or is_inf(val):
		return fallback
	return clampf(val, 0.0, 1.0)


func get_bus_percent(bus_name: String) -> float:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return 1.0
	if AudioServer.is_bus_mute(idx):
		return 0.0
	var linear: float = db_to_linear(AudioServer.get_bus_volume_db(idx))
	if is_nan(linear) or is_inf(linear):
		return 1.0
	return clampf(linear, 0.0, 1.0)


func set_bus_percent(bus_name: String, percent: float) -> void:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	if is_nan(percent) or is_inf(percent):
		return
	var clamped: float = clampf(percent, 0.0, 1.0)
	if clamped <= 0.0001:
		AudioServer.set_bus_mute(idx, true)
		AudioServer.set_bus_volume_db(idx, -80.0)
	else:
		AudioServer.set_bus_mute(idx, false)
		AudioServer.set_bus_volume_db(idx, linear_to_db(clamped))


func reset() -> void:
	selected_character = null
	selected_arena_id = ARENA_MEADOW
	difficulty_tier = DIFFICULTY_NORMAL
