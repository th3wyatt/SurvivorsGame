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
