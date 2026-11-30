extends PanelContainer

signal selecting
signal selected

@onready var name_label: Label = %NameLabel
@onready var description_label: Label = %DescriptionLabel
@onready var evolution_badge: Label = %EvolutionBadge

var disabled = false

func _ready():
	gui_input.connect(on_gui_input)
	mouse_entered.connect(on_mouse_entered)
	


func play_in(delay: float = 0):
	modulate = Color.TRANSPARENT
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
	if !is_instance_valid(self) or !is_inside_tree():
		return
	$AnimationPlayer.play("in")


func play_discard():
	disabled = true
	$AnimationPlayer.play("discard")


func set_ability_upgrade(upgrade: AbilityUpgrade):
	name_label.text = upgrade.name
	description_label.text = upgrade.description
	var is_evolution: bool = upgrade is AbilityEvolution
	evolution_badge.visible = is_evolution
	self_modulate = Color(1.0, 0.86, 0.35, 1.0) if is_evolution else Color.WHITE
	name_label.modulate = Color(1.0, 0.94, 0.55, 1.0) if is_evolution else Color.WHITE


func select_card():
	disabled = true
	selecting.emit()
	$AnimationPlayer.play("selected")
	
	for other_card in get_tree().get_nodes_in_group("upgrade_card"):
		if other_card == self:
			continue
		other_card.play_discard()
	await $AnimationPlayer.animation_finished
	selected.emit()


func on_gui_input(event: InputEvent):
	if disabled:
		return
	if event.is_action_pressed("left_click"):
		select_card()


func on_mouse_entered():
	if disabled:
		return
	$HoverAnimationPlayer.play("hover")
