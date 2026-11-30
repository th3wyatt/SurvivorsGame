class_name RunSetupMenu
extends CanvasLayer

const VIAL_ICON: Texture2D = preload("res://scenes/game_object/experience_vial/experience_vial.png")

@export var characters: Array[CharacterDefinition] = []

@onready var back_button: Button = %BackButton
@onready var currency_label: Label = %CurrencyLabel
@onready var character_container: HBoxContainer = %CharacterContainer
@onready var start_run_button: Button = %StartRunButton

var selected_character: CharacterDefinition = null
var card_buttons: Dictionary = {}
var card_panels: Dictionary = {}
var card_titles: Dictionary = {}


func _ready() -> void:
	back_button.pressed.connect(on_back_pressed)
	start_run_button.pressed.connect(on_start_run_pressed)
	MetaProgression.currency_changed.connect(on_currency_changed)
	_init_selected_character()
	_build_character_cards()
	refresh_ui()


func _init_selected_character() -> void:
	if RunConfig != null and RunConfig.selected_character != null and MetaProgression.is_character_unlocked(RunConfig.selected_character.id):
		selected_character = RunConfig.selected_character
		return
	for character in characters:
		if character != null and MetaProgression.is_character_unlocked(character.id):
			selected_character = character
			return
	if !characters.is_empty():
		selected_character = characters[0]


func _build_character_cards() -> void:
	for child in character_container.get_children():
		child.queue_free()
	card_buttons.clear()
	card_panels.clear()
	card_titles.clear()

	for character in characters:
		if character == null:
			continue
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(184, 232)
		card.size_flags_vertical = Control.SIZE_SHRINK_CENTER

		var margin := MarginContainer.new()
		margin.add_theme_constant_override("margin_left", 8)
		margin.add_theme_constant_override("margin_top", 8)
		margin.add_theme_constant_override("margin_right", 8)
		margin.add_theme_constant_override("margin_bottom", 8)
		card.add_child(margin)

		var vbox := VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 5)
		margin.add_child(vbox)

		var title_panel := PanelContainer.new()
		title_panel.theme_type_variation = &"AlternatePanelContainer"
		vbox.add_child(title_panel)

		var title_label := Label.new()
		title_label.text = character.display_name
		title_label.theme_type_variation = &"BlueOutlineLabel"
		title_label.add_theme_font_size_override("font_size", 16)
		title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title_panel.add_child(title_label)

		var sprite_rect := TextureRect.new()
		sprite_rect.texture = character.sprite_texture
		sprite_rect.custom_minimum_size = Vector2(36, 36)
		sprite_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sprite_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		vbox.add_child(sprite_rect)

		var weapon_name: String = character.starting_ability.name if character.starting_ability != null else "Sword"
		var weapon_label := Label.new()
		weapon_label.text = "Weapon: %s" % weapon_name
		weapon_label.theme_type_variation = &"BlueOutlineLabel"
		weapon_label.add_theme_font_size_override("font_size", 11)
		weapon_label.modulate = Color(0.55, 0.92, 1.0, 1.0)
		weapon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vbox.add_child(weapon_label)

		var dmg_pct: int = int(round(character.damage_bonus * 100.0))
		var stats_label := Label.new()
		stats_label.text = "HP %d | SPD %d | DMG +%d%%" % [int(round(character.max_health)), int(round(character.base_speed)), dmg_pct]
		stats_label.theme_type_variation = &"BlueOutlineLabel"
		stats_label.add_theme_font_size_override("font_size", 10)
		stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vbox.add_child(stats_label)

		var desc_label := Label.new()
		desc_label.text = character.description
		desc_label.theme_type_variation = &"BlueOutlineLabel"
		desc_label.add_theme_font_size_override("font_size", 11)
		desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vbox.add_child(desc_label)

		var action_btn := Button.new()
		action_btn.pressed.connect(on_character_action_pressed.bind(character))
		vbox.add_child(action_btn)

		character_container.add_child(card)
		card_buttons[character.id] = action_btn
		card_panels[character.id] = card
		card_titles[character.id] = title_label


func refresh_ui() -> void:
	var currency: int = MetaProgression.get_currency()
	currency_label.text = "%d" % currency

	for character in characters:
		if character == null or !card_buttons.has(character.id):
			continue
		var btn: Button = card_buttons[character.id]
		var card: PanelContainer = card_panels[character.id]
		var title_label: Label = card_titles[character.id]
		var unlocked: bool = MetaProgression.is_character_unlocked(character.id)
		var is_selected: bool = selected_character != null and selected_character.id == character.id

		if unlocked:
			btn.icon = null
			if is_selected:
				btn.text = "Selected"
				btn.disabled = true
				card.modulate = Color(1.0, 0.96, 0.78, 1.0)
				title_label.modulate = Color(1.0, 0.88, 0.35, 1.0)
			else:
				btn.text = "Select"
				btn.disabled = false
				card.modulate = Color.WHITE
				title_label.modulate = Color.WHITE
		else:
			btn.icon = VIAL_ICON
			btn.text = "Unlock (%d)" % character.unlock_cost
			btn.disabled = currency < character.unlock_cost
			card.modulate = Color(0.82, 0.82, 0.88, 1.0)
			title_label.modulate = Color(0.75, 0.75, 0.82, 1.0)

	start_run_button.disabled = selected_character == null or !MetaProgression.is_character_unlocked(selected_character.id)


func on_character_action_pressed(character: CharacterDefinition) -> void:
	if character == null:
		return
	if MetaProgression.is_character_unlocked(character.id):
		selected_character = character
	else:
		if MetaProgression.unlock_character(character.id, character.unlock_cost):
			selected_character = character
	refresh_ui()


func on_currency_changed(_new_currency: int) -> void:
	refresh_ui()


func on_start_run_pressed() -> void:
	if selected_character == null or !MetaProgression.is_character_unlocked(selected_character.id):
		return
	if RunConfig != null:
		RunConfig.selected_character = selected_character
	ScreenTransition.transition_to_scene("res://scenes/main/main.tscn")


func on_back_pressed() -> void:
	ScreenTransition.transition_to_scene("res://scenes/UI/main_menu.tscn")
