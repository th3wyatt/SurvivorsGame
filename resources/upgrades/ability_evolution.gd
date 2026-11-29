extends Ability
class_name AbilityEvolution

@export var required_ability_id: String = ""
@export var required_upgrade_id: String = ""
@export var required_upgrade_level: int = 3
@export var replaces_controller_name: String = ""


func is_unlocked_by(current_upgrades: Dictionary) -> bool:
	if required_ability_id != "":
		if !current_upgrades.has(required_ability_id):
			return false
		if int(current_upgrades[required_ability_id].get("quantity", 0)) < 1:
			return false

	if required_upgrade_id != "":
		if !current_upgrades.has(required_upgrade_id):
			return false
		if int(current_upgrades[required_upgrade_id].get("quantity", 0)) < required_upgrade_level:
			return false

	return true
