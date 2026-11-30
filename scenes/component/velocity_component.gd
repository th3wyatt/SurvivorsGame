extends Node

const KNOCKBACK_DECAY: float = 12.0

@export var max_speed: int = 40
@export var acceleration: float = 5
@export_range(0.0, 1.0) var knockback_resistance: float = 0.0

var velocity = Vector2.ZERO
var knockback_velocity: Vector2 = Vector2.ZERO
var speed_multiplier: float = 1.0
var target_position: Vector2 = Vector2.ZERO


func accelerate_to_player():
	var owner_node2d = owner as Node2D
	if owner_node2d == null:
		return
		
	var player = get_tree().get_first_node_in_group("player")
	if player == null:
		return
		
	var direction = (player.global_position - owner_node2d.global_position).normalized()
	accelerate_in_direction(direction)


func accelerate_in_direction(direction: Vector2):
	var desired_velocity = direction * float(max_speed) * speed_multiplier
	velocity = velocity.lerp(
		desired_velocity, 
		1 - exp(-acceleration * get_process_delta_time())
	)


func decelerate():
	accelerate_in_direction(Vector2.ZERO)


func apply_knockback(direction: Vector2, force: float) -> void:
	var resistance: float = clamp(knockback_resistance, 0.0, 1.0)
	var effective_force: float = force * (1.0 - resistance)
	if effective_force <= 0.0 or direction == Vector2.ZERO:
		return
	knockback_velocity += direction.normalized() * effective_force


func jump_to_target(start_pos: Vector2, dest_pos: Vector2, t: float) -> void:
	var eased: float = 1.0 - pow(1.0 - clamp(t, 0.0, 1.0), 5.0)
	target_position = start_pos.lerp(dest_pos, eased)


func transform_move(character: CharacterBody2D) -> void:
	character.global_position = target_position
	character.velocity = Vector2.ZERO
	character.move_and_slide()
	target_position = character.global_position


func move(character_body: CharacterBody2D):
	var dt: float = get_physics_process_delta_time()
	character_body.velocity = (velocity * speed_multiplier) + knockback_velocity
	character_body.move_and_slide()
	if knockback_velocity.length_squared() > 0.0:
		knockback_velocity = knockback_velocity.lerp(Vector2.ZERO, 1.0 - exp(-KNOCKBACK_DECAY * dt))
		if knockback_velocity.length_squared() < 1.0:
			knockback_velocity = Vector2.ZERO
	if speed_multiplier > 0.0:
		velocity = (character_body.velocity - knockback_velocity) / speed_multiplier
	else:
		velocity = Vector2.ZERO
