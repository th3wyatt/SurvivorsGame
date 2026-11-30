class_name ChestScreen
extends CanvasLayer

signal claimed

@onready var panel_container: PanelContainer = %PanelContainer
@onready var reward_list: VBoxContainer = %RewardList
@onready var bonus_label: Label = %BonusLabel
@onready var claim_button: Button = %ClaimButton
@onready var fanfare_player: AudioStreamPlayer = $FanfareStreamPlayer

var displayed_upgrades: Array[AbilityUpgrade] = []
var bonus_currency_amount: int = 0


func _ready() -> void:
	get_tree().paused = true
	claim_button.pressed.connect(on_claim_pressed)
	fanfare_player.play()
	panel_container.pivot_offset = panel_container.size / 2.0
	var tween := create_tween()
	tween.tween_property(panel_container, "scale", Vector2.ZERO, 0.0)
	tween.tween_property(panel_container, "scale", Vector2.ONE, 0.3)\
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


func set_rewards(upgrades: Array[AbilityUpgrade], bonus_currency: int) -> void:
	displayed_upgrades = upgrades.duplicate()
	bonus_currency_amount = bonus_currency
	for child in reward_list.get_children():
		child.queue_free()

	for upgrade in upgrades:
		if upgrade == null:
			continue
		var entry_panel := PanelContainer.new()
		entry_panel.theme_type_variation = &"AlternatePanelContainer"
		var margin := MarginContainer.new()
		margin.add_theme_constant_override("margin_left", 6)
		margin.add_theme_constant_override("margin_top", 4)
		margin.add_theme_constant_override("margin_right", 6)
		margin.add_theme_constant_override("margin_bottom", 4)
		entry_panel.add_child(margin)

		var vbox := VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 2)
		margin.add_child(vbox)

		var name_label := Label.new()
		name_label.text = upgrade.name
		name_label.theme_type_variation = &"BlueOutlineLabel"
		name_label.modulate = Color(1.0, 0.9, 0.4, 1.0)
		vbox.add_child(name_label)

		var desc_label := Label.new()
		desc_label.text = upgrade.description
		desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_label.theme_type_variation = &"BlueOutlineLabel"
		desc_label.add_theme_font_size_override("font_size", 10)
		vbox.add_child(desc_label)

		reward_list.add_child(entry_panel)

	if bonus_currency > 0:
		bonus_label.visible = true
		bonus_label.text = "+%d Bonus Meta XP" % bonus_currency
	else:
		bonus_label.visible = false


func on_claim_pressed() -> void:
	get_tree().paused = false
	claimed.emit()
	queue_free()
