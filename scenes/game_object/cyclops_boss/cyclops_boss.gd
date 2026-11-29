class_name CyclopsBoss
extends CharacterBody2D

const BOSS_NAME: String = "CYCLOPS"
const JUMP_DURATION: float = 0.85

@onready var visuals: Node2D = $Visuals
@onready var velocity_component = $VelocityComponent
@onready var anim_player: AnimationPlayer = $AnimationPlayer
@onready var health_component: HealthComponent = $HealthComponent
@onready var land_particles: CPUParticles2D = $Visuals/CPUParticles2D
@onready var jump_timer: Timer = $Timer
@onready var body_collision: CollisionShape2D = $CollisionShape2D

@export var has_jumped: bool = false
@export var finished_entrance: bool = false

var is_jumping_state: bool = false
var is_landing_state: bool = false
var jump_start_pos: Vector2 = Vector2.ZERO
var jump_target_pos: Vector2 = Vector2.ZERO
var elapsed_time: float = 0.0
var jump_initialized: bool = false


func _ready() -> void:
	add_to_group("enemy")
	add_to_group("boss")
	$HurtBoxComponent.hit.connect(on_hit)
	health_component.died.connect(on_died)
	jump_timer.timeout.connect(on_jump_timer_timeout)
	anim_player.animation_finished.connect(on_animation_finished)
	anim_player.play("Entrance")
	if GameEvents != null:
		GameEvents.emit_boss_spawned(BOSS_NAME, health_component)


func _physics_process(delta: float) -> void:
	if !finished_entrance:
		return

	if has_jumped:
		if !jump_initialized:
			_begin_airborne_leap()
		elapsed_time += delta
		var progress: float = clamp(elapsed_time / JUMP_DURATION, 0.0, 1.0)
		velocity_component.jump_to_target(jump_start_pos, jump_target_pos, progress)
		velocity_component.transform_move(self)
		_face_direction(jump_target_pos.x - jump_start_pos.x)
		if progress >= 1.0:
			has_jumped = false
			jump_initialized = false
			is_jumping_state = false
			on_land()
		return

	if is_jumping_state or is_landing_state:
		return

	velocity_component.accelerate_to_player()
	velocity_component.move(self)
	_face_direction(velocity.x)
	if !anim_player.is_playing() or anim_player.current_animation != "walk":
		anim_player.play("walk")


func _begin_airborne_leap() -> void:
	jump_initialized = true
	elapsed_time = 0.0
	jump_start_pos = global_position
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		jump_target_pos = global_position
		return
	jump_target_pos = _clamp_target_to_arena(global_position, player.global_position)


func _clamp_target_to_arena(origin: Vector2, desired_target: Vector2) -> Vector2:
	var world := get_world_2d()
	if world == null:
		return desired_target
	var query := PhysicsRayQueryParameters2D.create(origin, desired_target, 1)
	var result: Dictionary = world.direct_space_state.intersect_ray(query)
	if !result.is_empty():
		var hit_pos: Vector2 = result["position"]
		var back_dir: Vector2 = (origin - desired_target).normalized()
		return hit_pos + (back_dir * 16.0)
	return desired_target


func _face_direction(x_delta: float) -> void:
	var move_sign: float = sign(x_delta)
	if move_sign != 0.0:
		visuals.scale = Vector2(-move_sign, 1.0)


func on_jump_timer_timeout() -> void:
	if !finished_entrance or is_jumping_state or is_landing_state:
		return
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	is_jumping_state = true
	jump_initialized = false
	anim_player.play("Jump")


func on_land() -> void:
	is_landing_state = true
	anim_player.play("Landing")


func on_animation_finished(anim_name: StringName) -> void:
	if anim_name == &"Entrance":
		finished_entrance = true
		jump_timer.start()
	elif anim_name == &"Landing":
		is_landing_state = false
		body_collision.disabled = false
		jump_timer.start()


func on_hit() -> void:
	$HitAudioPlayerComponent.play_random()


func on_died() -> void:
	if GameEvents != null:
		GameEvents.emit_boss_died(self)
