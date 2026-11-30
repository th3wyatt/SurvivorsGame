extends CharacterBody2D

enum State {
	HOP_CHASE,
	CAST_TELEGRAPH,
	COOLDOWN,
}

const CAST_RANGE: float = 145.0
const TELEGRAPH_DURATION: float = 0.45
const CAST_COOLDOWN: float = 2.8

@export var projectile_scene: PackedScene

@onready var velocity_component = $VelocityComponent
@onready var visuals: Node2D = $Visuals
@onready var sprite: Sprite2D = $Visuals/Sprite2D

var is_moving: bool = false
var state: State = State.HOP_CHASE
var state_timer: float = 0.0
var cast_direction: Vector2 = Vector2.RIGHT


func _ready() -> void:
	add_to_group("enemy")
	$HurtBoxComponent.hit.connect(on_hit)


func _physics_process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		velocity_component.decelerate()
		velocity_component.move(self)
		return

	var to_player: Vector2 = player.global_position - global_position
	var distance: float = to_player.length()

	match state:
		State.HOP_CHASE:
			if distance <= CAST_RANGE and projectile_scene != null:
				begin_cast_telegraph(to_player.normalized())
			else:
				_move_hop()
		State.CAST_TELEGRAPH:
			velocity_component.decelerate()
			velocity_component.move(self)
			cast_direction = to_player.normalized()
			state_timer -= delta
			var pulse: float = 0.5 + (0.5 * sin(state_timer * 24.0))
			sprite.modulate = Color(1.0, 0.72 + 0.28 * pulse, 0.35 + 0.45 * pulse, 1.0)
			if state_timer <= 0.0:
				sprite.modulate = Color.WHITE
				fire_projectile(cast_direction)
				state = State.COOLDOWN
				state_timer = CAST_COOLDOWN
		State.COOLDOWN:
			state_timer -= delta
			_move_hop()
			if state_timer <= 0.0:
				state = State.HOP_CHASE

	var move_sign: float = sign(to_player.x)
	if move_sign != 0.0:
		visuals.scale = Vector2(move_sign, 1.0)


func _move_hop() -> void:
	if is_moving:
		velocity_component.accelerate_to_player()
	else:
		velocity_component.decelerate()
	velocity_component.move(self)


func begin_cast_telegraph(dir: Vector2) -> void:
	cast_direction = dir.normalized() if dir != Vector2.ZERO else Vector2.RIGHT
	state = State.CAST_TELEGRAPH
	state_timer = TELEGRAPH_DURATION


func fire_projectile(launch_dir: Vector2) -> EnemyProjectile:
	if projectile_scene == null:
		return null
	var foreground_layer := get_tree().get_first_node_in_group("foreground_layer") as Node2D
	if foreground_layer == null:
		return null

	var projectile := projectile_scene.instantiate() as EnemyProjectile
	foreground_layer.add_child(projectile)
	projectile.global_position = global_position + Vector2(0, -8)
	projectile.launch(launch_dir, 105.0, 1.0)
	return projectile


func on_hit() -> void:
	$HitAudioPlayerComponent.play_random()


func set_is_moving(moving: bool) -> void:
	is_moving = moving
