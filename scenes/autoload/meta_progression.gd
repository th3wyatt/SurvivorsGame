extends Node

signal currency_changed(new_currency: int)

const SAVE_FILE_PATH = "user://game.save"

var save_data: Dictionary = {
	"meta_upgrade_currency": 0,
	"meta_upgrades": {}
}


func _ready():
	GameEvents.experience_vial_collected.connect(on_experience_collected)
	load_save_file()


func load_save_file():
	if !FileAccess.file_exists(SAVE_FILE_PATH):
		return
	var file = FileAccess.open(SAVE_FILE_PATH, FileAccess.READ)
	if file == null:
		return
	save_data = file.get_var()
	save_data["meta_upgrade_currency"] = int(round(float(save_data.get("meta_upgrade_currency", 0))))


func save():
	var file = FileAccess.open(SAVE_FILE_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_var(save_data)


func get_currency() -> int:
	return int(round(float(save_data.get("meta_upgrade_currency", 0))))


func add_currency(amount: int) -> void:
	if amount <= 0:
		return
	save_data["meta_upgrade_currency"] = get_currency() + amount
	currency_changed.emit(save_data["meta_upgrade_currency"])
	save()


func add_meta_upgrade(upgrade: MetaUpgrade):
	if !save_data["meta_upgrades"].has(upgrade.id):
		save_data["meta_upgrades"][upgrade.id] = {
			"quantity": 0
		}
		
	save_data["meta_upgrades"][upgrade.id]["quantity"] += 1
	save()


func spend_currency(amount: int) -> bool:
	var current_currency: int = get_currency()
	if amount < 0 or current_currency < amount:
		return false
	save_data["meta_upgrade_currency"] = current_currency - amount
	currency_changed.emit(save_data["meta_upgrade_currency"])
	save()
	return true


func get_upgrade_count(upgrade_id: String):
	if MetaProgression.save_data["meta_upgrades"].has(upgrade_id):
		return save_data["meta_upgrades"][upgrade_id]["quantity"]
	return 0


func on_experience_collected(number):
	save_data["meta_upgrade_currency"] = get_currency() + int(round(float(number)))
	currency_changed.emit(save_data["meta_upgrade_currency"])
	

