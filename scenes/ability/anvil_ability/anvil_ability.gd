extends Node2D

const IMPACT_SHAKE_TRAUMA: float = 0.38

@onready var hit_box_component = $HitBoxComponent

var emit_impact_shake: bool = false


func on_impact() -> void:
	if emit_impact_shake and GameEvents != null:
		GameEvents.emit_screen_shake_requested(IMPACT_SHAKE_TRAUMA)

