extends CanvasLayer

signal continue_endless_requested

const MAX_DISPLAYED_WEAPONS: int = 5

@onready var panel_container = %PanelContainer
@onready var endless_button: Button = %EndlessButton
@onready var stats_container: VBoxContainer = %StatsContainer
@onready var time_stat_label: Label = %TimeStatLabel
@onready var kills_stat_label: Label = %KillsStatLabel
@onready var level_stat_label: Label = %LevelStatLabel
@onready var meta_stat_label: Label = %MetaStatLabel
@onready var weapon_stats_list: VBoxContainer = %WeaponStatsList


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


func set_run_stats(summary: Dictionary) -> void:
	if summary.is_empty():
		stats_container.visible = false
		return
	stats_container.visible = true

	var elapsed: float = float(summary.get("elapsed_seconds", 0.0))
	var mins: int = int(floor(elapsed / 60.0))
	var secs: int = int(floor(elapsed - float(mins * 60)))
	time_stat_label.text = "Time: %d:%02d" % [mins, secs]
	kills_stat_label.text = "Defeated: %d" % int(summary.get("kills", 0))
	level_stat_label.text = "Level: %d" % int(summary.get("highest_level", 1))
	meta_stat_label.text = "Meta XP: +%d" % int(summary.get("meta_currency_earned", 0))

	for child in weapon_stats_list.get_children():
		weapon_stats_list.remove_child(child)
		child.queue_free()

	var weapons: Array = summary.get("weapons", [])
	var count: int = mini(weapons.size(), MAX_DISPLAYED_WEAPONS)
	for i in count:
		var entry: Dictionary = weapons[i]
		weapon_stats_list.add_child(_create_weapon_stat_row(entry, i == 0))


func _create_weapon_stat_row(entry: Dictionary, is_top: bool) -> VBoxContainer:
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 1)

	var header := HBoxContainer.new()
	row.add_child(header)

	var name_lbl := Label.new()
	name_lbl.text = str(entry.get("name", "Unknown"))
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.theme_type_variation = &"BlueOutlineLabel"
	name_lbl.add_theme_font_size_override("font_size", 10)
	if is_top:
		name_lbl.modulate = Color(1.0, 0.9, 0.45, 1.0)
	header.add_child(name_lbl)

	var dmg_lbl := Label.new()
	dmg_lbl.text = "%d dmg (%.1f/s)" % [int(round(float(entry.get("damage", 0.0)))), float(entry.get("dps", 0.0))]
	dmg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	dmg_lbl.theme_type_variation = &"BlueOutlineLabel"
	dmg_lbl.add_theme_font_size_override("font_size", 10)
	header.add_child(dmg_lbl)

	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 4)
	bar.max_value = 1.0
	bar.value = clampf(float(entry.get("share", 0.0)), 0.0, 1.0)
	bar.show_percentage = false

	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(1.0, 0.82, 0.28, 1.0) if is_top else Color(0.28, 0.78, 0.96, 1.0)
	bar.add_theme_stylebox_override("fill", fill)
	row.add_child(bar)

	return row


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
