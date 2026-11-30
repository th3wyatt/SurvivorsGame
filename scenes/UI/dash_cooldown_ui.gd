extends CanvasLayer

@onready var dash_label: Label = %DashLabel
@onready var cooldown_bar: ProgressBar = %CooldownBar

var total_cooldown: float = 0.0
var remaining_cooldown: float = 0.0


func _ready() -> void:
	cooldown_bar.value = 1.0
	dash_label.text = "DASH"
	if GameEvents != null:
		GameEvents.player_dashed.connect(on_player_dashed)


func _process(delta: float) -> void:
	if remaining_cooldown <= 0.0:
		return
	remaining_cooldown = max(remaining_cooldown - delta, 0.0)
	if total_cooldown > 0.0:
		cooldown_bar.value = clamp(1.0 - (remaining_cooldown / total_cooldown), 0.0, 1.0)
	if remaining_cooldown <= 0.0:
		cooldown_bar.value = 1.0
		dash_label.modulate = Color(0.65, 0.96, 1.0, 1.0)


func on_player_dashed(cooldown_duration: float) -> void:
	total_cooldown = max(cooldown_duration, 0.01)
	remaining_cooldown = total_cooldown
	cooldown_bar.value = 0.0
	dash_label.modulate = Color(0.75, 0.78, 0.85, 0.85)
