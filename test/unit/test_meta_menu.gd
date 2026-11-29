extends GutTest

const META_MENU_SCENE: PackedScene = preload("res://scenes/UI/meta_menu.tscn")
const META_CARD_SCENE: PackedScene = preload("res://scenes/UI/meta_upgrade_card.tscn")
const HEALTH_REGEN_UPGRADE: MetaUpgrade = preload("res://resources/meta_upgrades/health_regeneration.tres")

var _saved_data_backup: Dictionary = {}


func before_each() -> void:
	_saved_data_backup = MetaProgression.save_data.duplicate(true)


func after_each() -> void:
	MetaProgression.save_data = _saved_data_backup.duplicate(true)


func test_meta_menu_displays_integer_wallet_and_card_shows_rank_progress() -> void:
	MetaProgression.save_data = {
		"meta_upgrade_currency": 214.0,
		"meta_upgrades": {
			"health_regeneration": {"quantity": 1}
		}
	}

	var menu: Node = META_MENU_SCENE.instantiate()
	add_child_autofree(menu)
	assert_eq(menu.currency_label.text, "214")

	var card: Node = META_CARD_SCENE.instantiate()
	add_child_autofree(card)
	card.set_meta_upgrade(HEALTH_REGEN_UPGRADE)

	assert_eq(card.progress_label.text, "Lv. 1/50")
	assert_eq(card.count_label.text, "Cost: 100")
	assert_almost_eq(card.progress_bar.value, 1.0 / 50.0, 0.01)
	assert_false(card.purchase_button.disabled)
	assert_eq(card.purchase_button.text, "Purchase (100)")


func test_meta_card_disables_when_unaffordable_or_maxed() -> void:
	MetaProgression.save_data = {
		"meta_upgrade_currency": 40,
		"meta_upgrades": {}
	}

	var card: Node = META_CARD_SCENE.instantiate()
	add_child_autofree(card)
	card.set_meta_upgrade(HEALTH_REGEN_UPGRADE)
	assert_true(card.purchase_button.disabled)
	assert_eq(card.progress_label.text, "Lv. 0/50")
	assert_almost_eq(card.progress_bar.value, 0.0, 0.001)

	MetaProgression.save_data = {
		"meta_upgrade_currency": 500,
		"meta_upgrades": {
			"health_regeneration": {"quantity": 50}
		}
	}
	card.update_progress()
	assert_true(card.purchase_button.disabled)
	assert_eq(card.purchase_button.text, "Max")
	assert_eq(card.count_label.text, "Maxed")
	assert_eq(card.progress_label.text, "Lv. 50/50")
	assert_almost_eq(card.progress_bar.value, 1.0, 0.001)
