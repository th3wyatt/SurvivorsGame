extends Node

@export var end_screen_scene: PackedScene

@onready var arena_time_manager: Node = $ArenaTimeManager
@onready var layer0: TileMapLayer = $Layer0
@onready var arena_obstacles: ArenaObstacles = $ArenaObstacles

var pause_menu_scene = preload("res://scenes/UI/pause_menu.tscn")


func _ready():
	%Player.health_component.died.connect(on_player_died)
	var arena_id: String = RunConfig.selected_arena_id if RunConfig != null else "meadow"
	if arena_obstacles != null:
		arena_obstacles.apply_arena_layout(arena_id, layer0)


func _unhandled_input(event):
	if event.is_action_pressed("pause"):
		add_child(pause_menu_scene.instantiate())
		get_tree().root.set_input_as_handled()


func on_player_died():
	if MetaProgression != null and arena_time_manager != null and arena_time_manager.has_method("get_time_elapsed"):
		var arena_id: String = RunConfig.selected_arena_id if RunConfig != null else "meadow"
		MetaProgression.record_best_time(arena_id, float(arena_time_manager.get_time_elapsed()))
	var end_screen_instance = end_screen_scene.instantiate()
	add_child(end_screen_instance)
	end_screen_instance.set_defeat()
	var stats_mgr := get_tree().get_first_node_in_group("run_stats_manager")
	if stats_mgr != null and stats_mgr.has_method("get_summary") and end_screen_instance.has_method("set_run_stats"):
		var elapsed: float = float(arena_time_manager.get_time_elapsed()) if arena_time_manager != null else 0.0
		end_screen_instance.set_run_stats(stats_mgr.get_summary(elapsed))
	MetaProgression.save()
