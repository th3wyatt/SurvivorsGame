class_name OrbitalShieldAbility
extends Node2D

@onready var hitbox_component: HitboxComponent = $HitBoxComponent


func _ready() -> void:
	queue_redraw()


func _draw() -> void:
	# Pixel-style round steel shield with gold trim
	draw_circle(Vector2.ZERO, 8.0, Color(0.22, 0.28, 0.38, 1.0))
	draw_circle(Vector2.ZERO, 6.2, Color(0.45, 0.62, 0.85, 1.0))
	draw_arc(Vector2.ZERO, 7.2, 0.0, TAU, 20, Color(0.92, 0.78, 0.32, 1.0), 1.5)
	draw_circle(Vector2.ZERO, 2.2, Color(0.98, 0.88, 0.45, 1.0))
