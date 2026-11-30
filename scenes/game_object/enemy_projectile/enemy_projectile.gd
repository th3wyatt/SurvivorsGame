class_name EnemyProjectile
extends Area2D

@export var speed: float = 120.0
@export var damage: float = 1.0
@export var lifetime: float = 4.0

var direction: Vector2 = Vector2.RIGHT
var elapsed_time: float = 0.0


func _ready() -> void:
	body_entered.connect(on_body_entered)
	queue_redraw()


func _physics_process(delta: float) -> void:
	elapsed_time += delta
	global_position += direction * speed * delta
	if elapsed_time >= lifetime:
		queue_free()


func _draw() -> void:
	draw_circle(Vector2.ZERO, 4.0, Color(0.85, 0.14, 0.42, 0.55))
	draw_circle(Vector2.ZERO, 2.8, Color(1.0, 0.30, 0.58, 1.0))
	draw_circle(Vector2(-0.5, -0.5), 1.3, Color(1.0, 0.88, 0.94, 1.0))


func launch(launch_direction: Vector2, projectile_speed: float = -1.0, projectile_damage: float = -1.0) -> void:
	direction = launch_direction.normalized()
	if direction == Vector2.ZERO:
		direction = Vector2.RIGHT
	if projectile_speed > 0.0:
		speed = projectile_speed
	if projectile_damage > 0.0:
		damage = projectile_damage
	rotation = direction.angle()


func on_hit_player() -> void:
	queue_free()


func on_body_entered(_body: Node2D) -> void:
	queue_free()
