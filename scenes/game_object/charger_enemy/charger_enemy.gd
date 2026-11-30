class_name ChargerEnemy
extends CharacterBody2D

enum State {
	STALK,
	TELEGRAPH,
	DASH,
	RECOVER,
}

const TRIGGER_RANGE: float = 125.0
const TELEGRAPH_DURATION: float = 0.6
const DASH_SPEED: float = 185.0
const DASH_DURATION: float = 0.55
const RECOVER_DURATION: float = 0.85
const TELEGRAPH_LENGTH: float = 105.0

@onready var visuals: Node2D = $Visuals
@onready var sprite: Sprite2D = $Visuals/Sprite2D
@onready var velocity_component = $VelocityComponent
@onready var health_component: HealthComponent = $HealthComponent
@onready var telegraph_line: Line2D = $TelegraphLine

var state: State = State.STALK
var state_timer: float = 0.0
var dash_direction: Vector2 = Vector2.RIGHT


func _ready() -> void:
	add_to_group("enemy")
	telegraph_line.visible = false
	$HurtBoxComponent.hit.connect(on_hit)


func _physics_process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null and state == State.STALK:
		velocity_component.decelerate()
		velocity_component.move(self)
		return

	match state:
		State.STALK:
			var to_player: Vector2 = player.global_position - global_position
			if to_player.length() <= TRIGGER_RANGE:
				begin_telegraph(to_player.normalized())
			else:
				velocity_component.accelerate_to_player()
				velocity_component.move(self)
				_face(velocity.x)
		State.TELEGRAPH:
			velocity_component.decelerate()
			velocity_component.move(self)
			state_timer -= delta
			var flash: float = 0.5 + (0.5 * sin(state_timer * 28.0))
			sprite.modulate = Color(1.0, 0.35 + 0.4 * flash, 0.35 + 0.4 * flash, 1.0)
			if state_timer <= 0.0:
				sprite.modulate = Color.WHITE
				telegraph_line.visible = false
				state = State.DASH
				state_timer = DASH_DURATION
		State.DASH:
			state_timer -= delta
			velocity = dash_direction * DASH_SPEED
			move_and_slide()
			_face(dash_direction.x)
			if state_timer <= 0.0 or is_on_wall():
				state = State.RECOVER
				state_timer = RECOVER_DURATION
		State.RECOVER:
			velocity_component.decelerate()
			velocity_component.move(self)
			state_timer -= delta
			if state_timer <= 0.0:
				state = State.STALK


func begin_telegraph(dir: Vector2) -> void:
	dash_direction = dir.normalized()
	if dash_direction == Vector2.ZERO:
		dash_direction = Vector2.RIGHT
	state = State.TELEGRAPH
	state_timer = TELEGRAPH_DURATION
	telegraph_line.visible = true
	telegraph_line.points = PackedVector2Array([Vector2(0, -5), Vector2(0, -5) + (dash_direction * TELEGRAPH_LENGTH)])
	_face(dash_direction.x)


func _face(x_vel: float) -> void:
	var move_sign: float = sign(x_vel)
	if move_sign != 0.0:
		visuals.scale = Vector2(move_sign, 1.0)


func on_hit() -> void:
	$HitAudioPlayerComponent.play_random()
