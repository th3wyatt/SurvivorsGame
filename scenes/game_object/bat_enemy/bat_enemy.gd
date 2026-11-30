extends CharacterBody2D

enum State {
	FLY,
	SWOOP_TELEGRAPH,
	SWOOP,
	COOLDOWN,
}

const SWOOP_TRIGGER_RANGE: float = 115.0
const TELEGRAPH_DURATION: float = 0.4
const SWOOP_SPEED: float = 175.0
const SWOOP_DURATION: float = 0.45
const SWOOP_COOLDOWN: float = 3.0
const TELEGRAPH_LENGTH: float = 95.0

@onready var velocity_component = $VelocityComponent
@onready var visuals: Node2D = $Visuals
@onready var sprite: Sprite2D = $Visuals/Sprite2D
@onready var telegraph_line: Line2D = $TelegraphLine

var state: State = State.FLY
var state_timer: float = 0.0
var swoop_direction: Vector2 = Vector2.RIGHT


func _ready() -> void:
	add_to_group("enemy")
	telegraph_line.visible = false
	$HurtBoxComponent.hit.connect(on_hit)


func _physics_process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null and state == State.FLY:
		velocity_component.decelerate()
		velocity_component.move(self)
		return

	match state:
		State.FLY:
			var to_player: Vector2 = player.global_position - global_position
			if to_player.length() <= SWOOP_TRIGGER_RANGE:
				begin_swoop_telegraph(to_player.normalized())
			else:
				velocity_component.accelerate_to_player()
				velocity_component.move(self)
				_face(velocity.x)
		State.SWOOP_TELEGRAPH:
			velocity_component.decelerate()
			velocity_component.move(self)
			state_timer -= delta
			var flash: float = 0.5 + (0.5 * sin(state_timer * 30.0))
			sprite.modulate = Color(1.0, 0.5 + 0.4 * flash, 0.35 + 0.4 * flash, 1.0)
			if state_timer <= 0.0:
				sprite.modulate = Color.WHITE
				telegraph_line.visible = false
				state = State.SWOOP
				state_timer = SWOOP_DURATION
		State.SWOOP:
			state_timer -= delta
			velocity = swoop_direction * SWOOP_SPEED
			move_and_slide()
			_face(swoop_direction.x)
			if state_timer <= 0.0 or is_on_wall():
				velocity_component.velocity = velocity * 0.4
				state = State.COOLDOWN
				state_timer = SWOOP_COOLDOWN
		State.COOLDOWN:
			state_timer -= delta
			velocity_component.accelerate_to_player()
			velocity_component.move(self)
			_face(velocity.x)
			if state_timer <= 0.0:
				state = State.FLY


func begin_swoop_telegraph(dir: Vector2) -> void:
	swoop_direction = dir.normalized() if dir != Vector2.ZERO else Vector2.RIGHT
	state = State.SWOOP_TELEGRAPH
	state_timer = TELEGRAPH_DURATION
	telegraph_line.visible = true
	telegraph_line.points = PackedVector2Array([Vector2(0, -7), Vector2(0, -7) + (swoop_direction * TELEGRAPH_LENGTH)])
	_face(swoop_direction.x)


func _face(x_vel: float) -> void:
	var move_sign: float = sign(x_vel)
	if move_sign != 0.0:
		visuals.scale = Vector2(move_sign, 1.0)


func on_hit() -> void:
	$HitAudioPlayerComponent.play_random()
