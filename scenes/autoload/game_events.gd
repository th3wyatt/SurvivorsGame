extends Node

signal experience_vial_collected(number:float)
signal ability_upgrade_added(upgrade: AbilityUpgrade, current_upgrades: Dictionary)
signal player_damaged
signal boss_spawned(boss_name: String, health_component: HealthComponent)
signal boss_died(boss: Node2D)
signal wave_announcement(text: String)
signal player_dashed(cooldown_duration: float)
signal treasure_chest_collected
signal enemy_killed(enemy: Node2D)
signal damage_dealt(source_id: String, amount: float, is_crit: bool)
signal screen_shake_requested(trauma: float)

var _hitstop_active: bool = false
var _hitstop_end_msec: int = 0
var _hitstop_prev_time_scale: float = 1.0
var _hitstop_token: int = 0


func emit_experience_vial_collected(number:float):
	experience_vial_collected.emit(number)


func emit_ability_upgrade_added(upgrade: AbilityUpgrade, current_upgrades: Dictionary):
	ability_upgrade_added.emit(upgrade, current_upgrades)
	

func emit_player_damaged():
	player_damaged.emit()


func emit_boss_spawned(boss_name: String, health_component: HealthComponent) -> void:
	boss_spawned.emit(boss_name, health_component)


func emit_boss_died(boss: Node2D) -> void:
	boss_died.emit(boss)


func emit_wave_announcement(text: String) -> void:
	wave_announcement.emit(text)


func emit_player_dashed(cooldown_duration: float) -> void:
	player_dashed.emit(cooldown_duration)


func emit_treasure_chest_collected() -> void:
	treasure_chest_collected.emit()


func emit_enemy_killed(enemy: Node2D) -> void:
	enemy_killed.emit(enemy)


func emit_damage_dealt(source_id: String, amount: float, is_crit: bool = false) -> void:
	damage_dealt.emit(source_id, amount, is_crit)


func emit_screen_shake_requested(trauma: float) -> void:
	screen_shake_requested.emit(trauma)


func request_hitstop(duration: float = 0.04, scale: float = 0.05) -> void:
	if duration <= 0.0 or !is_inside_tree():
		return
	if get_tree().paused:
		return
	var clamped_scale: float = clampf(scale, 0.01, 1.0)
	var target_end_msec: int = Time.get_ticks_msec() + int(round(duration * 1000.0))
	if _hitstop_active:
		_hitstop_end_msec = maxi(_hitstop_end_msec, target_end_msec)
		Engine.time_scale = minf(Engine.time_scale, clamped_scale)
		return

	_hitstop_prev_time_scale = Engine.time_scale
	_hitstop_active = true
	_hitstop_end_msec = target_end_msec
	_hitstop_token += 1
	var my_token: int = _hitstop_token
	Engine.time_scale = clamped_scale

	while _hitstop_active and my_token == _hitstop_token and is_inside_tree():
		var remaining_msec: int = _hitstop_end_msec - Time.get_ticks_msec()
		if remaining_msec <= 0:
			break
		await get_tree().create_timer(float(remaining_msec) / 1000.0, true, false, true).timeout

	if my_token == _hitstop_token and _hitstop_active:
		Engine.time_scale = _hitstop_prev_time_scale
		_hitstop_active = false
		_hitstop_end_msec = 0


func reset_hitstop() -> void:
	_hitstop_token += 1
	_hitstop_active = false
	_hitstop_end_msec = 0
	Engine.time_scale = 1.0
