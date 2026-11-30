class_name RunHUD
extends CanvasLayer

const ICON_MAP: Dictionary = {
	"sword": preload("res://scenes/ability/sword_ability/sword.png"),
	"axe": preload("res://scenes/ability/axe_ability/axe.png"),
	"anvil": preload("res://scenes/ability/anvil_ability/anvil.png"),
	"fireball": preload("res://assets/UI/icons/fireball.png"),
	"frost_aura": preload("res://assets/UI/icons/frost_aura.png"),
	"lightning": preload("res://assets/UI/icons/lightning.png"),
	"orbital_shield": preload("res://assets/UI/icons/orbital_shield.png"),
	"phantom_blade": preload("res://assets/UI/icons/evolution.png"),
	"inferno_meteor": preload("res://assets/UI/icons/evolution.png"),
	"tempest_storm": preload("res://assets/UI/icons/evolution.png"),
	"player_speed": preload("res://assets/UI/icons/boot.png"),
	"pickup_radius": preload("res://assets/UI/icons/pickup_range.png"),
	"max_health": preload("res://assets/UI/icons/heart.png"),
	"armor": preload("res://assets/UI/icons/armor.png"),
	"crit_chance": preload("res://assets/UI/icons/crit.png"),
	"attack_area": preload("res://assets/UI/icons/area.png"),
	"cooldown_reduction": preload("res://assets/UI/icons/haste.png"),
}

const WEAPON_UPGRADE_PARENT: Dictionary = {
	"sword_rate": "sword",
	"sword_damage": "sword",
	"axe_damage": "axe",
	"anvil_count": "anvil",
	"fireball_damage": "fireball",
	"fireball_count": "fireball",
	"fireball_size": "fireball",
	"frost_aura_damage": "frost_aura",
	"frost_aura_radius": "frost_aura",
	"lightning_damage": "lightning",
	"lightning_chains": "lightning",
	"orbital_shield_count": "orbital_shield",
	"orbital_shield_speed": "orbital_shield",
}

const EVOLUTION_REPLACES: Dictionary = {
	"phantom_blade": "sword",
	"inferno_meteor": "fireball",
	"tempest_storm": "lightning",
}

const PASSIVE_IDS: Array[String] = [
	"player_speed",
	"pickup_radius",
	"max_health",
	"armor",
	"crit_chance",
	"attack_area",
	"cooldown_reduction",
]

@export var experience_manager: Node

@onready var weapons_bar: HBoxContainer = %WeaponsBar
@onready var passives_bar: HBoxContainer = %PassivesBar
@onready var level_label: Label = %LevelLabel
@onready var kill_count_label: Label = %KillCountLabel

var kill_count: int = 0
var player_level: int = 1
var starting_weapon_id: String = "sword"


func _ready() -> void:
	if RunConfig != null and RunConfig.selected_character != null and RunConfig.selected_character.starting_ability != null:
		starting_weapon_id = RunConfig.selected_character.starting_ability.id
	if experience_manager != null and experience_manager.has_signal("level_up"):
		experience_manager.level_up.connect(on_level_up)
	if GameEvents != null:
		GameEvents.enemy_killed.connect(on_enemy_killed)
		GameEvents.ability_upgrade_added.connect(on_ability_upgrade_added)
	update_level_display()
	update_kill_display()
	refresh_build_bar({})


func on_enemy_killed(_enemy: Node2D) -> void:
	kill_count += 1
	update_kill_display()


func on_level_up(new_level: int) -> void:
	player_level = new_level
	update_level_display()


func on_ability_upgrade_added(_upgrade: AbilityUpgrade, current_upgrades: Dictionary) -> void:
	refresh_build_bar(current_upgrades)


func update_level_display() -> void:
	level_label.text = "Lv. %d" % player_level


func update_kill_display() -> void:
	kill_count_label.text = "%d" % kill_count


func refresh_build_bar(current_upgrades: Dictionary) -> void:
	for child in weapons_bar.get_children():
		weapons_bar.remove_child(child)
		child.queue_free()
	for child in passives_bar.get_children():
		passives_bar.remove_child(child)
		child.queue_free()

	var weapon_levels: Dictionary = {}
	var weapon_order: Array[String] = []
	var evolved_weapons: Dictionary = {}

	# Ensure starting weapon is always shown from frame 1
	weapon_levels[starting_weapon_id] = 1
	weapon_order.append(starting_weapon_id)

	# Collect weapon unlocks, sub-upgrade levels, and evolutions
	for upgrade_id in current_upgrades.keys():
		var qty: int = int(current_upgrades[upgrade_id].get("quantity", 0))
		if qty <= 0:
			continue
		if EVOLUTION_REPLACES.has(upgrade_id):
			evolved_weapons[upgrade_id] = true
		elif WEAPON_UPGRADE_PARENT.has(upgrade_id):
			var parent_id: String = WEAPON_UPGRADE_PARENT[upgrade_id]
			if !weapon_levels.has(parent_id):
				weapon_levels[parent_id] = 1
				weapon_order.append(parent_id)
			weapon_levels[parent_id] += qty
		elif !(upgrade_id in PASSIVE_IDS) and ICON_MAP.has(upgrade_id):
			if !weapon_levels.has(upgrade_id):
				weapon_levels[upgrade_id] = qty
				weapon_order.append(upgrade_id)

	# Carry over each base weapon's level to its evolution and keep slot order stable
	for evo_id in evolved_weapons.keys():
		var base_id: String = EVOLUTION_REPLACES[evo_id]
		var carried_level: int = int(weapon_levels.get(base_id, 1))
		var explicit_level: int = int(current_upgrades[evo_id].get("weapon_level", 0))
		weapon_levels[evo_id] = maxi(carried_level, explicit_level)
		var base_idx: int = weapon_order.find(base_id)
		if base_idx >= 0:
			weapon_order[base_idx] = evo_id
		elif !(evo_id in weapon_order):
			weapon_order.append(evo_id)

	for weapon_id in weapon_order:
		var is_evolved: bool = evolved_weapons.has(weapon_id)
		var level_val: int = int(weapon_levels.get(weapon_id, 1))
		var rank_text: String = "★%d" % level_val if is_evolved else "%d" % level_val
		var custom_icon: Texture2D = null
		if current_upgrades.has(weapon_id):
			var res := current_upgrades[weapon_id].get("resource") as AbilityUpgrade
			if res != null and res.icon != null:
				custom_icon = res.icon
		weapons_bar.add_child(_create_slot(weapon_id, rank_text, is_evolved, custom_icon))

	for passive_id in PASSIVE_IDS:
		if !current_upgrades.has(passive_id):
			continue
		var qty: int = int(current_upgrades[passive_id].get("quantity", 0))
		if qty <= 0:
			continue
		var custom_icon: Texture2D = null
		var res := current_upgrades[passive_id].get("resource") as AbilityUpgrade
		if res != null and res.icon != null:
			custom_icon = res.icon
		passives_bar.add_child(_create_slot(passive_id, "%d" % qty, false, custom_icon))


func _create_slot(item_id: String, badge_text: String, is_evolved: bool, custom_icon: Texture2D = null) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = "Slot_%s" % item_id
	panel.custom_minimum_size = Vector2(22, 22)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.14, 0.10, 0.18, 0.80)
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.border_color = Color(1.0, 0.85, 0.30, 0.95) if is_evolved else Color(0.45, 0.40, 0.52, 0.85)
	style.content_margin_left = 2
	style.content_margin_top = 1
	style.content_margin_right = 2
	style.content_margin_bottom = 1
	panel.add_theme_stylebox_override("panel", style)

	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 0)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(vbox)

	var icon_rect := TextureRect.new()
	icon_rect.custom_minimum_size = Vector2(14, 14)
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_rect.texture = custom_icon if custom_icon != null else ICON_MAP.get(item_id)
	vbox.add_child(icon_rect)

	var lbl := Label.new()
	lbl.text = badge_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", 8)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.9, 0.35, 1.0) if is_evolved else Color.WHITE)
	vbox.add_child(lbl)

	return panel
