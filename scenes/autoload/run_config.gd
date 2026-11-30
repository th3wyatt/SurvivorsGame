extends Node

var selected_character: CharacterDefinition = null
var selected_arena_id: String = "meadow"
var difficulty_tier: int = 0


func reset() -> void:
	selected_character = null
	selected_arena_id = "meadow"
	difficulty_tier = 0
