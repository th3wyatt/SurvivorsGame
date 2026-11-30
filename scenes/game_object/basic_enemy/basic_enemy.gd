extends CharacterBody2D

const LUNGE_RANGE: float = 48.0
const LUNGE_SPEED_MULTIPLIER: float = 1.35
const LUNGE_DURATION: float = 0.25
const LUNGE_COOLDOWN: float = 2.0

@onready var visuals: Node2D = $Visuals
@onready var velocity_component = $VelocityComponent

var base_max_speed: int = 40
var lunge_timer: float = 0.0
var cooldown_timer: float = 0.0


func _ready() -> void:
	add_to_group("enemy")
	base_max_speed = velocity_component.max_speed
	$HurtBoxComponent.hit.connect(on_hit)


func _physics_process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if lunge_timer > 0.0:
		lunge_timer -= delta
		if lunge_timer <= 0.0:
			velocity_component.max_speed = base_max_speed
	else:
		if cooldown_timer > 0.0:
			cooldown_timer -= delta
		elif player != null and global_position.distance_to(player.global_position) <= LUNGE_RANGE:
			lunge_timer = LUNGE_DURATION
			cooldown_timer = LUNGE_COOLDOWN
			velocity_component.max_speed = int(round(float(base_max_speed) * LUNGE_SPEED_MULTIPLIER))

	velocity_component.accelerate_to_player()
	velocity_component.move(self)

	var move_sign: float = sign(velocity.x)
	if move_sign != 0.0:
		visuals.scale = Vector2(-move_sign, 1.0)


func on_hit() -> void:
	$HitAudioPlayerComponent.play_random()
