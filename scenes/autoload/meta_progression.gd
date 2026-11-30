extends Node

signal currency_changed(new_currency: int)
signal upgrades_changed

const SAVE_FILE_PATH = "user://game.save"
const SAVE_VERSION: int = 2
const COST_ESCALATION_PER_RANK: float = 0.5
const LEGACY_UPGRADE_CAPS: Dictionary = {
	"experience_gain": {"max": 5, "refund_unit": 50},
	"health_regeneration": {"max": 5, "refund_unit": 100},
}

var save_data: Dictionary = create_default_save_data()
var _currency_fraction: float = 0.0


func _ready():
	GameEvents.experience_vial_collected.connect(on_experience_collected)
	load_save_file()


func create_default_save_data() -> Dictionary:
	return {
		"save_version": SAVE_VERSION,
		"meta_upgrade_currency": 0,
		"meta_upgrades": {},
		"unlocked_characters": ["knight"],
		"best_times": {},
		"total_kills": 0,
	}


func migrate_save_data(raw_data: Variant) -> Dictionary:
	var merged: Dictionary = create_default_save_data()
	if !(raw_data is Dictionary):
		return merged
	var src: Dictionary = raw_data as Dictionary

	merged["meta_upgrade_currency"] = max(int(round(float(src.get("meta_upgrade_currency", 0)))), 0)

	var raw_upgrades: Variant = src.get("meta_upgrades", {})
	if raw_upgrades is Dictionary:
		var cleaned_upgrades: Dictionary = (raw_upgrades as Dictionary).duplicate(true)
		for cap_id in LEGACY_UPGRADE_CAPS.keys():
			if cleaned_upgrades.has(cap_id) and cleaned_upgrades[cap_id] is Dictionary:
				var qty: int = int(cleaned_upgrades[cap_id].get("quantity", 0))
				var cap: int = int(LEGACY_UPGRADE_CAPS[cap_id]["max"])
				if qty > cap:
					var excess: int = qty - cap
					cleaned_upgrades[cap_id]["quantity"] = cap
					merged["meta_upgrade_currency"] += excess * int(LEGACY_UPGRADE_CAPS[cap_id]["refund_unit"])
		merged["meta_upgrades"] = cleaned_upgrades

	var raw_chars: Variant = src.get("unlocked_characters", ["knight"])
	var unlocked: Array = ["knight"]
	if raw_chars is Array:
		for c in raw_chars:
			var cid: String = str(c)
			if cid != "" and !(cid in unlocked):
				unlocked.append(cid)
	merged["unlocked_characters"] = unlocked

	var raw_times: Variant = src.get("best_times", {})
	if raw_times is Dictionary:
		merged["best_times"] = (raw_times as Dictionary).duplicate(true)

	merged["total_kills"] = max(int(src.get("total_kills", 0)), 0)
	merged["save_version"] = SAVE_VERSION
	return merged


func load_save_file():
	if !FileAccess.file_exists(SAVE_FILE_PATH):
		save_data = create_default_save_data()
		return
	var file = FileAccess.open(SAVE_FILE_PATH, FileAccess.READ)
	if file == null:
		return
	save_data = migrate_save_data(file.get_var())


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
	upgrades_changed.emit()
	save()


func spend_currency(amount: int) -> bool:
	var current_currency: int = get_currency()
	if amount < 0 or current_currency < amount:
		return false
	save_data["meta_upgrade_currency"] = current_currency - amount
	currency_changed.emit(save_data["meta_upgrade_currency"])
	save()
	return true


func get_upgrade_count(upgrade_id: String) -> int:
	var meta_upgrades: Dictionary = save_data.get("meta_upgrades", {})
	if meta_upgrades.has(upgrade_id):
		return int(meta_upgrades[upgrade_id].get("quantity", 0))
	return 0


func has_any_meta_upgrades() -> bool:
	var meta_upgrades: Dictionary = save_data.get("meta_upgrades", {})
	for id in meta_upgrades.keys():
		if int(meta_upgrades[id].get("quantity", 0)) > 0:
			return true
	return false


func get_upgrade_cost(upgrade: MetaUpgrade, current_rank: int = -1) -> int:
	if upgrade == null:
		return 0
	var rank: int = current_rank if current_rank >= 0 else get_upgrade_count(upgrade.id)
	return int(round(float(upgrade.experience_cost) * (1.0 + (COST_ESCALATION_PER_RANK * float(rank)))))


func refund_all_meta_upgrades(upgrades: Array[MetaUpgrade]) -> int:
	var total_refund: int = 0
	for upgrade in upgrades:
		if upgrade == null:
			continue
		var qty: int = get_upgrade_count(upgrade.id)
		for rank in qty:
			total_refund += get_upgrade_cost(upgrade, rank)
	save_data["meta_upgrades"] = {}
	if total_refund > 0:
		save_data["meta_upgrade_currency"] = get_currency() + total_refund
		currency_changed.emit(save_data["meta_upgrade_currency"])
	upgrades_changed.emit()
	save()
	return total_refund


func is_character_unlocked(character_id: String) -> bool:
	var unlocked: Array = save_data.get("unlocked_characters", ["knight"])
	return character_id in unlocked


func unlock_character(character_id: String, cost: int = 0) -> bool:
	if character_id == "":
		return false
	if is_character_unlocked(character_id):
		return true
	if cost > 0 and !spend_currency(cost):
		return false
	var unlocked: Array = save_data.get("unlocked_characters", ["knight"])
	if !(character_id in unlocked):
		unlocked.append(character_id)
	save_data["unlocked_characters"] = unlocked
	save()
	return true


func record_best_time(arena_id: String, seconds: float) -> void:
	if arena_id == "" or seconds <= 0.0:
		return
	var best_times: Dictionary = save_data.get("best_times", {})
	var current_best: float = float(best_times.get(arena_id, 0.0))
	if seconds > current_best:
		best_times[arena_id] = seconds
		save_data["best_times"] = best_times
		save()


func get_best_time(arena_id: String) -> float:
	var best_times: Dictionary = save_data.get("best_times", {})
	return float(best_times.get(arena_id, 0.0))


func on_experience_collected(number):
	var mult: float = RunConfig.get_currency_multiplier() if RunConfig != null else 1.0
	var scaled: float = float(number) * mult
	if is_equal_approx(mult, 1.0):
		save_data["meta_upgrade_currency"] = get_currency() + int(round(scaled))
	else:
		_currency_fraction += scaled
		var whole: int = int(floor(_currency_fraction + 0.0001))
		_currency_fraction -= float(whole)
		save_data["meta_upgrade_currency"] = get_currency() + whole
	currency_changed.emit(save_data["meta_upgrade_currency"])
