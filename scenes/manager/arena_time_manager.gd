extends Node

signal arena_difficulty_increased(arena_difficulty: int)
signal boss_phase_started
signal endless_started

const DIFFICULTY_INTERVAL = 5
const ENDLESS_HP_SCALING_PER_MINUTE: float = 0.12

@export var end_screen_scene: PackedScene
@export var victory_delay: float = 0.65

@onready var timer = $Timer

var arena_difficulty: int = 0
var elapsed_time: float = 0.0
var boss_phase_active: bool = false
var victory_triggered: bool = false
var is_endless: bool = false
var endless_start_time: float = 0.0


func _ready():
	timer.timeout.connect(on_timer_timeout)
	if GameEvents != null:
		GameEvents.boss_died.connect(on_boss_died)


func _process(delta):
	elapsed_time += delta
	var next_difficulty_time: float = float(arena_difficulty + 1) * float(DIFFICULTY_INTERVAL)
	while elapsed_time >= next_difficulty_time:
		arena_difficulty += 1
		arena_difficulty_increased.emit(arena_difficulty)
		next_difficulty_time = float(arena_difficulty + 1) * float(DIFFICULTY_INTERVAL)


func get_time_elapsed() -> float:
	return elapsed_time


func get_endless_extra_minutes() -> float:
	if !is_endless:
		return 0.0
	return max((elapsed_time - endless_start_time) / 60.0, 0.0)


func get_endless_hp_multiplier() -> float:
	if !is_endless:
		return 1.0
	return 1.0 + (ENDLESS_HP_SCALING_PER_MINUTE * get_endless_extra_minutes())


func start_endless_mode() -> void:
	if is_endless:
		return
	is_endless = true
	endless_start_time = elapsed_time
	endless_started.emit()
	if GameEvents != null:
		GameEvents.emit_wave_announcement("ENDLESS MODE! SURVIVE!")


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
	if victory_delay > 0.0 and is_inside_tree():
		await get_tree().create_timer(victory_delay, false).timeout
		if !is_inside_tree():
			return
	trigger_victory()


func trigger_victory() -> void:
	if MetaProgression != null:
		var arena_id: String = RunConfig.selected_arena_id if RunConfig != null else "meadow"
		MetaProgression.record_best_time(arena_id, elapsed_time)
	if end_screen_scene == null:
		return
	var end_screen_instance = end_screen_scene.instantiate()
	add_child(end_screen_instance)
	if end_screen_instance.has_method("set_victory"):
		end_screen_instance.set_victory("You defeated the Cyclops!", true)
	else:
		end_screen_instance.play_jingle()
	var stats_mgr := get_tree().get_first_node_in_group("run_stats_manager")
	if stats_mgr != null and stats_mgr.has_method("get_summary") and end_screen_instance.has_method("set_run_stats"):
		end_screen_instance.set_run_stats(stats_mgr.get_summary(elapsed_time))
	if end_screen_instance.has_signal("continue_endless_requested"):
		end_screen_instance.continue_endless_requested.connect(start_endless_mode)
	if MetaProgression != null:
		MetaProgression.save()
