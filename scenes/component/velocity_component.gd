extends Node

@export var max_speed: int = 40
@export var acceleration: float = 5

var velocity = Vector2.ZERO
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
	var desired_velocity = direction * max_speed
	velocity = velocity.lerp(
		desired_velocity, 
		1 - exp(-acceleration * get_process_delta_time())
	)


func decelerate():
	accelerate_in_direction(Vector2.ZERO)


func jump_to_target(start_pos: Vector2, dest_pos: Vector2, t: float) -> void:
	var eased: float = 1.0 - pow(1.0 - clamp(t, 0.0, 1.0), 5.0)
	target_position = start_pos.lerp(dest_pos, eased)


func transform_move(character: CharacterBody2D) -> void:
	character.global_position = target_position
	character.velocity = Vector2.ZERO
	character.move_and_slide()
	target_position = character.global_position


func move(character_body: CharacterBody2D):
	character_body.velocity = velocity
	character_body.move_and_slide()
	velocity = character_body.velocity
