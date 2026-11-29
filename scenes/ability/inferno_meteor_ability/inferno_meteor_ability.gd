class_name InfernoMeteorAbility
extends Node2D

const SPEED: float = 140.0
const LIFETIME: float = 2.6
const PULSE_INTERVAL: float = 0.24

@onready var hitbox_component: HitboxComponent = $HitBoxComponent
@onready var hitbox_collision: CollisionShape2D = $HitBoxComponent/CollisionShape2D
@onready var particles: GPUParticles2D = $GPUParticles2D

var direction: Vector2 = Vector2.RIGHT
var elapsed_time: float = 0.0
var pulse_timer: float = 0.0


func _ready() -> void:
	particles.emitting = true
	queue_redraw()


func _physics_process(delta: float) -> void:
	elapsed_time += delta
	pulse_timer += delta
	global_position += direction * SPEED * delta

	if pulse_timer >= PULSE_INTERVAL:
		pulse_timer -= PULSE_INTERVAL
		_pulse_hitbox()

	queue_redraw()
	if elapsed_time >= LIFETIME:
		queue_free()


func _draw() -> void:
	var pulse: float = 0.85 + (0.15 * sin(elapsed_time * 18.0))
	draw_circle(Vector2(-8, 0), 10.0 * pulse, Color(0.95, 0.22, 0.05, 0.45))
	draw_circle(Vector2.ZERO, 14.0 * pulse, Color(1.0, 0.40, 0.08, 0.70))
	draw_circle(Vector2.ZERO, 8.5, Color(1.0, 0.78, 0.22, 0.95))
	draw_circle(Vector2(2, 0), 4.5, Color(1.0, 0.97, 0.78, 1.0))
	draw_arc(Vector2.ZERO, 22.0 * pulse, 0.0, TAU, 28, Color(1.0, 0.55, 0.15, 0.75), 2.0)


func launch(launch_direction: Vector2) -> void:
	direction = launch_direction.normalized()
	if direction == Vector2.ZERO:
		direction = Vector2.RIGHT
	rotation = direction.angle()


func _pulse_hitbox() -> void:
	if !is_instance_valid(hitbox_collision):
		return
	hitbox_collision.disabled = true
	hitbox_collision.set_deferred("disabled", false)
