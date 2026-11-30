extends CanvasLayer

signal continue_endless_requested

@onready var panel_container = %PanelContainer
@onready var endless_button: Button = %EndlessButton


func _ready():
	panel_container.pivot_offset = panel_container.size / 2
	var tween = create_tween()
	tween.tween_property(panel_container, "scale", Vector2.ZERO, 0)
	tween.tween_property(panel_container, "scale", Vector2.ONE, .3)\
	.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	
	get_tree().paused = true
	endless_button.pressed.connect(on_endless_button_pressed)
	%ContinueButton.pressed.connect(on_continue_button_pressed)
	%QuitButton.pressed.connect(on_quit_button_pressed)


func set_victory(description: String = "You Won!", allow_endless: bool = false) -> void:
	%TitleLabel.text = "Victory"
	%DescriptionLabel.text = description
	endless_button.visible = allow_endless
	play_jingle(false)


func set_defeat():
	%TitleLabel.text = "Defeat"
	%DescriptionLabel.text = "You Lost"
	endless_button.visible = false
	play_jingle(true)


func on_endless_button_pressed() -> void:
	get_tree().paused = false
	continue_endless_requested.emit()
	queue_free()


func play_jingle(defeat: bool = false):
	if defeat:
		$DefeatStreamPlayer.play()
	else:
		$VictoryStreamPlayer.play()


func on_continue_button_pressed():
	ScreenTransition.transition()
	await ScreenTransition.transition_halfway
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/UI/meta_menu.tscn")
	

func on_quit_button_pressed():
	ScreenTransition.transition()
	await ScreenTransition.transition_halfway
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/UI/main_menu.tscn")
	
