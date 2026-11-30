class_name RangedEnemy
extends CharacterBody2D

enum State {
	CHASE,
	TELEGRAPH,
	COOLDOWN,
}

const PREFERRED_RANGE: float = 135.0
const RETREAT_RANGE: float = 70.0
const TELEGRAPH_DURATION: float = 0.5
const FIRE_COOLDOWN: float = 2.4

@export var projectile_scene: PackedScene

@onready var visuals: Node2D = $Visuals
@onready var sprite: Sprite2D = $Visuals/Sprite2D
@onready var velocity_component = $VelocityComponent
@onready var health_component: HealthComponent = $HealthComponent

var state: State = State.CHASE
var state_timer: float = 0.0
var aim_direction: Vector2 = Vector2.RIGHT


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
		State.CHASE:
			if distance <= PREFERRED_RANGE:
				state = State.TELEGRAPH
				state_timer = TELEGRAPH_DURATION
				aim_direction = to_player.normalized()
			else:
				velocity_component.accelerate_to_player()
				velocity_component.move(self)
		State.TELEGRAPH:
			velocity_component.decelerate()
			velocity_component.move(self)
			aim_direction = to_player.normalized()
			state_timer -= delta
			var pulse: float = 0.5 + (0.5 * sin(state_timer * 26.0))
			sprite.modulate = Color(1.0, 0.55 + 0.45 * pulse, 0.85 + 0.15 * pulse, 1.0)
			if state_timer <= 0.0:
				sprite.modulate = Color.WHITE
				fire_projectile(aim_direction)
				state = State.COOLDOWN
				state_timer = FIRE_COOLDOWN
		State.COOLDOWN:
			state_timer -= delta
			if distance < RETREAT_RANGE:
				velocity_component.accelerate_in_direction(-to_player.normalized())
			elif distance > PREFERRED_RANGE * 1.15:
				velocity_component.accelerate_to_player()
			else:
				velocity_component.decelerate()
			velocity_component.move(self)
			if state_timer <= 0.0:
				state = State.CHASE

	var face_sign: float = sign(to_player.x)
	if face_sign != 0.0:
		visuals.scale = Vector2(face_sign, 1.0)


func fire_projectile(launch_dir: Vector2) -> EnemyProjectile:
	if projectile_scene == null:
		return null
	var foreground_layer := get_tree().get_first_node_in_group("foreground_layer") as Node2D
	if foreground_layer == null:
		return null

	var projectile := projectile_scene.instantiate() as EnemyProjectile
	foreground_layer.add_child(projectile)
	projectile.global_position = global_position + Vector2(0, -6)
	projectile.launch(launch_dir, 115.0, 1.0)
	return projectile


func on_hit() -> void:
	$HitAudioPlayerComponent.play_random()
