extends Area2D
class_name HitboxComponent

var damage: float = 0.0
var is_crit: bool = false
var source_id: String = "unknown"
var knockback_force: float = 0.0
var knockback_origin: Vector2 = Vector2.ZERO
var has_knockback_origin: bool = false
var status_effect_type: StringName = &""
var status_duration: float = 0.0
var status_potency: float = 0.0

