class_name CyclopsBoss
extends CharacterBody2D

const BOSS_NAME: String = "CYCLOPS"
const JUMP_DURATION: float = 0.85
const ENRAGE_THRESHOLD: float = 0.5
const BASE_VOLLEY_COUNT: int = 8
const ENRAGED_VOLLEY_COUNT: int = 12
const ENRAGE_SPEED: int = 68
const ENRAGE_JUMP_WAIT_TIME: float = 2.4

@export var is_final_boss: bool = true
@export var projectile_scene: PackedScene
@export var summon_enemy_scene: PackedScene

@onready var visuals: Node2D = $Visuals
@onready var sprite: Sprite2D = $Visuals/Sprite2D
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
var is_enraged: bool = false
var jump_start_pos: Vector2 = Vector2.ZERO
var jump_target_pos: Vector2 = Vector2.ZERO
var elapsed_time: float = 0.0
var jump_initialized: bool = false


func _ready() -> void:
	add_to_group("enemy")
	add_to_group("boss")
	$HurtBoxComponent.hit.connect(on_hit)
	health_component.health_changed.connect(on_health_changed)
	health_component.died.connect(on_died)
	jump_timer.timeout.connect(on_jump_timer_timeout)
	anim_player.animation_finished.connect(on_animation_finished)
	anim_player.play("Entrance")
	if GameEvents != null:
		GameEvents.emit_boss_spawned(BOSS_NAME, health_component)
		GameEvents.emit_screen_shake_requested(0.4)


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
	if GameEvents != null:
		GameEvents.emit_screen_shake_requested(0.45)


func on_animation_finished(anim_name: StringName) -> void:
	if anim_name == &"Entrance":
		finished_entrance = true
		jump_timer.start()
	elif anim_name == &"Landing":
		is_landing_state = false
		body_collision.disabled = false
		jump_timer.start()


func fire_shockwave_volley() -> Array[EnemyProjectile]:
	var fired: Array[EnemyProjectile] = []
	if projectile_scene == null:
		return fired
	var foreground_layer := get_tree().get_first_node_in_group("foreground_layer") as Node2D
	if foreground_layer == null:
		return fired

	var count: int = ENRAGED_VOLLEY_COUNT if is_enraged else BASE_VOLLEY_COUNT
	var speed: float = 135.0 if is_enraged else 110.0
	var base_angle: float = randf_range(0.0, TAU)
	for i in count:
		var angle: float = base_angle + ((float(i) / float(max(count, 1))) * TAU)
		var projectile := projectile_scene.instantiate() as EnemyProjectile
		foreground_layer.add_child(projectile)
		projectile.global_position = global_position + Vector2(0, -10)
		projectile.launch(Vector2.RIGHT.rotated(angle), speed, 1.0)
		fired.append(projectile)
	return fired


func enter_enrage_phase() -> void:
	if is_enraged:
		return
	is_enraged = true
	sprite.modulate = Color(1.0, 0.55, 0.45, 1.0)
	velocity_component.max_speed = ENRAGE_SPEED
	jump_timer.wait_time = ENRAGE_JUMP_WAIT_TIME
	if GameEvents != null:
		GameEvents.emit_wave_announcement("THE CYCLOPS ENRAGES!")
		GameEvents.emit_screen_shake_requested(0.55)
	fire_shockwave_volley()
	_summon_enrage_minions()


func _summon_enrage_minions() -> void:
	if summon_enemy_scene == null:
		return
	var entities_layer := get_tree().get_first_node_in_group("entities_layer")
	if entities_layer == null:
		return
	for i in 2:
		var offset := Vector2.RIGHT.rotated(randf_range(0.0, TAU)) * 36.0
		var minion := summon_enemy_scene.instantiate() as Node2D
		entities_layer.add_child(minion)
		minion.global_position = global_position + offset


func on_health_changed() -> void:
	if !is_enraged and health_component.current_health > 0.0 and health_component.get_health_percent() <= ENRAGE_THRESHOLD:
		enter_enrage_phase()


func on_hit() -> void:
	$HitAudioPlayerComponent.play_random()


func on_died() -> void:
	if GameEvents != null:
		GameEvents.emit_screen_shake_requested(0.6)
		GameEvents.request_hitstop(0.05)
		GameEvents.emit_boss_died(self)
