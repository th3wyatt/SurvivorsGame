extends Node

signal experience_updated(current_experience: float, target_experience: float)
signal level_up(new_level: int)

const BASE_TARGET_EXPERIENCE: int = 5
const LINEAR_EXPERIENCE_GROWTH: int = 6
const QUADRATIC_EXPERIENCE_GROWTH: int = 1

var current_experience: float = 0.0
var current_level: int = 1
var target_experience: float = float(BASE_TARGET_EXPERIENCE)


func _ready() -> void:
	target_experience = get_target_experience_for_level(current_level)
	GameEvents.experience_vial_collected.connect(on_experience_vial_collected)


static func get_target_experience_for_level(level: int) -> float:
	var step: int = maxi(level - 1, 0)
	return float(BASE_TARGET_EXPERIENCE + (step * LINEAR_EXPERIENCE_GROWTH) + (step * step * QUADRATIC_EXPERIENCE_GROWTH))


func increment_experience(number: float) -> void:
	if number <= 0.0:
		return
	current_experience += number
	if current_experience < target_experience:
		experience_updated.emit(current_experience, target_experience)
		return
	while current_experience >= target_experience:
		current_experience -= target_experience
		current_level += 1
		target_experience = get_target_experience_for_level(current_level)
		experience_updated.emit(current_experience, target_experience)
		level_up.emit(current_level)


func on_experience_vial_collected(number: float) -> void:
	increment_experience(number)
