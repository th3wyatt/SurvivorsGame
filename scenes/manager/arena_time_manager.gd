extends Node

signal arena_difficulty_increased(arena_difficulty: int)
signal boss_phase_started

const DIFFICULTY_INTERVAL = 5

@export var end_screen_scene: PackedScene

@onready var timer = $Timer

var arena_difficulty: int = 0
var elapsed_time: float = 0.0
var boss_phase_active: bool = false
var victory_triggered: bool = false


func _ready():
	timer.timeout.connect(on_timer_timeout)
	if GameEvents != null:
		GameEvents.boss_died.connect(on_boss_died)


func _process(delta):
	elapsed_time += delta
	var next_difficulty_time: float = float(arena_difficulty + 1) * float(DIFFICULTY_INTERVAL)
	if elapsed_time >= next_difficulty_time:
		arena_difficulty += 1
		arena_difficulty_increased.emit(arena_difficulty)


func get_time_elapsed() -> float:
	return elapsed_time


func on_timer_timeout():
	if boss_phase_active:
		return
	boss_phase_active = true
	boss_phase_started.emit()


func on_boss_died(boss: Node2D) -> void:
	if victory_triggered:
		return
	if boss != null and "is_final_boss" in boss and !boss.is_final_boss:
		return
	victory_triggered = true
	trigger_victory()


func trigger_victory() -> void:
	if end_screen_scene == null:
		return
	var end_screen_instance = end_screen_scene.instantiate()
	add_child(end_screen_instance)
	if end_screen_instance.has_method("set_victory"):
		end_screen_instance.set_victory("You defeated the Cyclops!")
	else:
		end_screen_instance.play_jingle()
	if MetaProgression != null:
		MetaProgression.save()
