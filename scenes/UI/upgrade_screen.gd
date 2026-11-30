extends CanvasLayer

signal upgrade_selected(upgrade: AbilityUpgrade)
signal reroll_requested
signal skip_requested

@export var upgrade_card_scene: PackedScene

@onready var card_container = %CardContainer
@onready var reroll_button: Button = %RerollButton
@onready var skip_button: Button = %SkipButton

var is_closing: bool = false
var has_emitted_result: bool = false


func _ready():
	get_tree().paused = true
	reroll_button.pressed.connect(on_reroll_pressed)
	skip_button.pressed.connect(on_skip_pressed)


func set_ability_upgrades(upgrades: Array[AbilityUpgrade]):
	for child in card_container.get_children():
		card_container.remove_child(child)
		child.queue_free()

	var delay: float = 0.0
	for upgrade in upgrades:
		var card_instance = upgrade_card_scene.instantiate()
		card_container.add_child(card_instance)
		card_instance.set_ability_upgrade(upgrade)
		card_instance.play_in(delay)
		card_instance.selecting.connect(on_card_selecting)
		card_instance.selected.connect(on_upgrade_selected.bind(upgrade))
		delay += 0.15


func on_card_selecting() -> void:
	is_closing = true
	reroll_button.disabled = true
	skip_button.disabled = true


func set_rerolls_remaining(count: int) -> void:
	reroll_button.text = "Reroll (%d)" % count
	reroll_button.disabled = count <= 0 or is_closing


func _close_screen() -> void:
	is_closing = true
	reroll_button.disabled = true
	skip_button.disabled = true
	for child in card_container.get_children():
		if "disabled" in child:
			child.disabled = true
	$AnimationPlayer.play("out")
	await $AnimationPlayer.animation_finished
	get_tree().paused = false
	queue_free()


func on_upgrade_selected(upgrade: AbilityUpgrade):
	if has_emitted_result:
		return
	has_emitted_result = true
	upgrade_selected.emit(upgrade)
	_close_screen()


func on_reroll_pressed() -> void:
	if is_closing:
		return
	reroll_requested.emit()


func on_skip_pressed() -> void:
	if is_closing:
		return
	skip_requested.emit()
	_close_screen()
