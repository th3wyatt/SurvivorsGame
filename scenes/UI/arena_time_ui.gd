extends CanvasLayer

@export var arena_time_manager:Node
@onready var label = %Label

func _process(delta):
	if arena_time_manager == null:
		return
	var time_elapsed = arena_time_manager.get_time_elapsed()
	var formatted: String = format_seconds_to_string(time_elapsed)
	if "is_endless" in arena_time_manager and arena_time_manager.is_endless:
		label.text = "ENDLESS " + formatted
		label.modulate = Color(1.0, 0.88, 0.35, 1.0)
	else:
		label.text = formatted
		label.modulate = Color.WHITE
	

func format_seconds_to_string(seconds: float):
	var minutes = floor(seconds / 60)
	var remaining_seconds = seconds - (minutes * 60)
	return str(minutes) + ":" + ("%02d" % floor(remaining_seconds))
