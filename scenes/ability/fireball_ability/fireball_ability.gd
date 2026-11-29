class_name FireballAbility
extends Node2D

const SPEED: float = 175.0
const LIFETIME: float = 2.2
const EXPLOSION_ACTIVE_DURATION: float = 0.14
const EXPLOSION_VISUAL_DURATION: float = 0.24

@onready var hitbox_component: HitboxComponent = $HitBoxComponent
@onready var hitbox_collision: CollisionShape2D = $HitBoxComponent/CollisionShape2D
@onready var impact_area: Area2D = $ImpactArea2D
@onready var impact_collision: CollisionShape2D = $ImpactArea2D/CollisionShape2D
@onready var particles: GPUParticles2D = $GPUParticles2D

var direction: Vector2 = Vector2.RIGHT
var is_exploded: bool = false
var elapsed_time: float = 0.0
var explosion_progress: float = 0.0


func _ready() -> void:
	hitbox_collision.disabled = true
	impact_area.body_entered.connect(on_impact_body_entered)
	queue_redraw()


func _physics_process(delta: float) -> void:
	if is_exploded:
		return
	elapsed_time += delta
	global_position += direction * SPEED * delta
	if elapsed_time >= LIFETIME:
		queue_free()


func _draw() -> void:
	if !is_exploded:
		# Fiery pixel-style projectile core + tail
		draw_circle(Vector2(-4, 0), 3.0, Color(0.95, 0.32, 0.08, 0.75))
		draw_circle(Vector2.ZERO, 4.5, Color(1.0, 0.52, 0.12, 1.0))
		draw_circle(Vector2(1, 0), 2.5, Color(1.0, 0.92, 0.55, 1.0))
	else:
		var radius: float = lerpf(8.0, 28.0, explosion_progress)
		var alpha: float = 1.0 - explosion_progress
		draw_circle(Vector2.ZERO, radius, Color(1.0, 0.42, 0.10, alpha * 0.45))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, Color(1.0, 0.82, 0.30, alpha * 0.95), 2.0)


func launch(launch_direction: Vector2) -> void:
	direction = launch_direction.normalized()
	if direction == Vector2.ZERO:
		direction = Vector2.RIGHT
	rotation = direction.angle()


func explode() -> void:
	if is_exploded:
		return
	is_exploded = true
	impact_collision.set_deferred("disabled", true)
	hitbox_collision.set_deferred("disabled", false)
	particles.emitting = true

	var tween := create_tween()
	tween.tween_method(set_explosion_progress, 0.0, 1.0, EXPLOSION_VISUAL_DURATION)
	tween.parallel().tween_callback(disable_hitbox).set_delay(EXPLOSION_ACTIVE_DURATION)
	tween.chain().tween_callback(queue_free)


func set_explosion_progress(value: float) -> void:
	explosion_progress = value
	queue_redraw()


func disable_hitbox() -> void:
	if is_instance_valid(hitbox_collision):
		hitbox_collision.disabled = true


func on_impact_body_entered(_body: Node2D) -> void:
	explode()
