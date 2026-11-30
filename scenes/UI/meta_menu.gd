extends CanvasLayer

@export var upgrades: Array[MetaUpgrade] = []

@onready var grid_container = %GridContainer
@onready var back_button = %BackButton
@onready var refund_button: Button = %RefundButton
@onready var currency_label: Label = %CurrencyLabel

var meta_upgrade_card_scene = preload("res://scenes/UI/meta_upgrade_card.tscn")


func _ready():
	back_button.pressed.connect(on_back_pressed)
	refund_button.pressed.connect(on_refund_pressed)
	MetaProgression.currency_changed.connect(on_currency_changed)
	MetaProgression.upgrades_changed.connect(update_currency_display)
	update_currency_display()
	for child in grid_container.get_children():
		child.queue_free()

	for upgrade in upgrades:
		var meta_upgrade_card_instance = meta_upgrade_card_scene.instantiate()
		grid_container.add_child(meta_upgrade_card_instance)
		meta_upgrade_card_instance.set_meta_upgrade(upgrade)


func update_currency_display() -> void:
	currency_label.text = "%d" % MetaProgression.get_currency()
	refund_button.disabled = !MetaProgression.has_any_meta_upgrades()


func on_currency_changed(_new_currency: int) -> void:
	update_currency_display()


func on_refund_pressed() -> void:
	MetaProgression.refund_all_meta_upgrades(upgrades)
	get_tree().call_group("meta_upgrade_card", "update_progress")
	update_currency_display()


func on_back_pressed():
	ScreenTransition.transition_to_scene("res://scenes/UI/main_menu.tscn")
