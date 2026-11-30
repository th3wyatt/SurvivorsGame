class_name RunStatsManager
extends Node

const DISPLAY_NAMES: Dictionary = {
	"sword": "Sword",
	"phantom_blade": "Phantom Blade",
	"axe": "Axe",
	"anvil": "Anvil",
	"fireball": "Fireball",
	"inferno_meteor": "Inferno Meteor",
	"frost_aura": "Frost Aura",
	"lightning": "Chain Lightning",
	"tempest_storm": "Tempest Storm",
	"orbital_shield": "Orbital Shields",
	"frost_nova": "Frost Nova",
	"burn": "Burn",
}

@export var experience_manager: Node

var kills: int = 0
var damage_by_source: Dictionary = {}
var total_damage: float = 0.0
var crit_hits: int = 0
var highest_level: int = 1
var xp_collected: int = 0
var starting_meta_currency: int = 0


func _ready() -> void:
	add_to_group("run_stats_manager")
	if MetaProgression != null:
		starting_meta_currency = MetaProgression.get_currency()
	if experience_manager != null and experience_manager.has_signal("level_up"):
		experience_manager.level_up.connect(on_level_up)
	if GameEvents != null:
		GameEvents.enemy_killed.connect(on_enemy_killed)
		GameEvents.damage_dealt.connect(on_damage_dealt)
		GameEvents.experience_vial_collected.connect(on_experience_vial_collected)


func on_enemy_killed(_enemy: Node2D) -> void:
	kills += 1
	if MetaProgression != null:
		MetaProgression.save_data["total_kills"] = int(MetaProgression.save_data.get("total_kills", 0)) + 1


func on_damage_dealt(source_id: String, amount: float, is_crit: bool) -> void:
	if amount <= 0.0:
		return
	var key: String = source_id if source_id != "" else "unknown"
	damage_by_source[key] = float(damage_by_source.get(key, 0.0)) + amount
	total_damage += amount
	if is_crit:
		crit_hits += 1


func on_experience_vial_collected(amount: float) -> void:
	xp_collected += int(round(amount))


func on_level_up(new_level: int) -> void:
	highest_level = maxi(highest_level, new_level)


func get_weapon_display_name(source_id: String) -> String:
	if DISPLAY_NAMES.has(source_id):
		return DISPLAY_NAMES[source_id]
	return source_id.capitalize()


func get_summary(elapsed_seconds: float) -> Dictionary:
	var clamped_elapsed: float = max(float(elapsed_seconds), 0.0)
	var safe_time: float = max(clamped_elapsed, 1.0)
	var meta_earned: int = 0
	if MetaProgression != null:
		meta_earned = maxi(MetaProgression.get_currency() - starting_meta_currency, 0)

	var weapons: Array[Dictionary] = []
	for source_id in damage_by_source.keys():
		var dmg: float = float(damage_by_source[source_id])
		var dps: float = dmg / safe_time
		var share: float = (dmg / total_damage) if total_damage > 0.0 else 0.0
		weapons.append({
			"id": source_id,
			"name": get_weapon_display_name(source_id),
			"damage": dmg,
			"dps": dps,
			"share": clampf(share, 0.0, 1.0),
		})

	weapons.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["damage"]) > float(b["damage"])
	)

	return {
		"elapsed_seconds": clamped_elapsed,
		"kills": kills,
		"highest_level": highest_level,
		"xp_collected": xp_collected,
		"meta_currency_earned": meta_earned,
		"total_damage": total_damage,
		"crit_hits": crit_hits,
		"weapons": weapons,
	}
