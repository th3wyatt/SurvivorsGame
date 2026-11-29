class_name FrostAuraAbility
extends Node2D

const BASE_RADIUS: float = 48.0
const ACTIVE_DURATION: float = 0.12
const VISUAL_DURATION: float = 0.45
const CRYSTAL_COUNT: int = 8

@onready var hitbox_component: HitboxComponent = $HitBoxComponent
@onready var hitbox_collision: CollisionShape2D = $HitBoxComponent/CollisionShape2D
@onready var particles: GPUParticles2D = $GPUParticles2D

var pulse_progress: float = 0.0
var start_angle: float = 0.0


func _ready() -> void:
	start_angle = randf_range(0.0, TAU)
	particles.emitting = true
	var tween := create_tween()
	tween.tween_method(set_pulse_progress, 0.0, 1.0, VISUAL_DURATION)
	tween.parallel().tween_callback(disable_hitbox).set_delay(ACTIVE_DURATION)
	tween.chain().tween_callback(queue_free)
	queue_redraw()


func _process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player != null:
		global_position = player.global_position


func _draw() -> void:
	var alpha: float = 1.0 - pulse_progress
	var wave_radius: float = lerpf(BASE_RADIUS * 0.35, BASE_RADIUS, pulse_progress)

	draw_circle(Vector2.ZERO, BASE_RADIUS, Color(0.38, 0.84, 1.0, 0.20 * alpha))
	draw_arc(Vector2.ZERO, BASE_RADIUS, 0.0, TAU, 36, Color(0.62, 0.93, 1.0, 0.80 * alpha), 2.0)
	draw_arc(Vector2.ZERO, wave_radius, 0.0, TAU, 36, Color(0.90, 0.99, 1.0, 0.95 * alpha), 2.0)

	var crystal_radius: float = lerpf(BASE_RADIUS * 0.5, BASE_RADIUS * 0.96, pulse_progress)
	var crystal_color := Color(0.88, 0.98, 1.0, 0.90 * alpha)
	for i in CRYSTAL_COUNT:
		var angle: float = start_angle + (float(i) / float(CRYSTAL_COUNT)) * TAU + (pulse_progress * 0.35)
		var dir: Vector2 = Vector2.RIGHT.rotated(angle)
		var center: Vector2 = dir * crystal_radius
		var perp: Vector2 = Vector2(-dir.y, dir.x)
		var diamond := PackedVector2Array([
			center + dir * 4.0,
			center + perp * 2.0,
			center - dir * 4.0,
			center - perp * 2.0,
		])
		draw_colored_polygon(diamond, crystal_color)


func set_pulse_progress(value: float) -> void:
	pulse_progress = value
	queue_redraw()


func disable_hitbox() -> void:
	if is_instance_valid(hitbox_collision):
		hitbox_collision.disabled = true
