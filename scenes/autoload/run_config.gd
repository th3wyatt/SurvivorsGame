extends Node

const DIFFICULTY_NORMAL: int = 0
const DIFFICULTY_HARD: int = 1

const ARENA_MEADOW: String = "meadow"
const ARENA_COURTYARD: String = "courtyard"
const ARENA_CRYPT: String = "crypt"

const HARD_ENEMY_HP_MULTIPLIER: float = 1.3
const HARD_ENEMY_SPEED_MULTIPLIER: float = 1.3
const HARD_CURRENCY_MULTIPLIER: float = 1.25

var selected_character: CharacterDefinition = null
var selected_arena_id: String = ARENA_MEADOW
var difficulty_tier: int = DIFFICULTY_NORMAL


func is_hard_mode() -> bool:
	return difficulty_tier == DIFFICULTY_HARD


func get_enemy_hp_multiplier() -> float:
	return HARD_ENEMY_HP_MULTIPLIER if is_hard_mode() else 1.0


func get_enemy_speed_multiplier() -> float:
	return HARD_ENEMY_SPEED_MULTIPLIER if is_hard_mode() else 1.0


func get_currency_multiplier() -> float:
	return HARD_CURRENCY_MULTIPLIER if is_hard_mode() else 1.0


func reset() -> void:
	selected_character = null
	selected_arena_id = ARENA_MEADOW
	difficulty_tier = DIFFICULTY_NORMAL
