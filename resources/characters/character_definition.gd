class_name CharacterDefinition
extends Resource

@export var id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var sprite_texture: Texture2D
@export var starting_ability: Ability
@export var max_health: float = 10.0
@export var base_speed: float = 90.0
@export var damage_bonus: float = 0.0
@export var unlock_cost: int = 0
