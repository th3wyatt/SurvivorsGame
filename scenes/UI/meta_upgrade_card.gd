extends PanelContainer

@onready var name_label: Label = %NameLabel
@onready var description_label: Label = %DescriptionLabel
@onready var progress_bar = %ProgressBar
@onready var purchase_button = %PurchaseButton
@onready var progress_label = %ProgressLabel
@onready var count_label = %CountLabel
@onready var cost_icon: TextureRect = %CostIcon

var upgrade: MetaUpgrade

func _ready():
	purchase_button.pressed.connect(on_purchased_pressed)
	


func set_meta_upgrade(upgrade: MetaUpgrade):
	self.upgrade = upgrade
	name_label.text = upgrade.title
	description_label.text = upgrade.description
	update_progress()


func update_progress():
	if upgrade == null:
		return
	var current_quantity: int = MetaProgression.get_upgrade_count(upgrade.id)
	var max_quantity: int = max(upgrade.max_quantity, 1)
	var is_maxed: bool = current_quantity >= max_quantity
	var currency: int = MetaProgression.get_currency()
	var next_cost: int = MetaProgression.get_upgrade_cost(upgrade, current_quantity)
	var can_afford: bool = currency >= next_cost

	progress_bar.value = min(float(current_quantity) / float(max_quantity), 1.0)
	purchase_button.disabled = !can_afford || is_maxed
	if is_maxed:
		purchase_button.text = "Max"
		count_label.text = "Maxed"
		cost_icon.visible = false
	else:
		purchase_button.text = "Purchase (%d)" % next_cost
		count_label.text = "Cost: %d" % next_cost
		cost_icon.visible = true
	progress_label.text = "Lv. %d/%d" % [current_quantity, max_quantity]


func on_purchased_pressed():
	if upgrade == null:
		return
	var current_quantity: int = int(MetaProgression.get_upgrade_count(upgrade.id))
	if current_quantity >= upgrade.max_quantity:
		return
	var next_cost: int = MetaProgression.get_upgrade_cost(upgrade, current_quantity)
	if !MetaProgression.spend_currency(next_cost):
		return
	MetaProgression.add_meta_upgrade(upgrade)
	get_tree().call_group("meta_upgrade_card", "update_progress")
	$AnimationPlayer.play("selected")
