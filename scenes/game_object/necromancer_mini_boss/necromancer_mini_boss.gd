class_name NecromancerMiniBoss
extends CharacterBody2D

enum State {
	CHASE,
	TELEGRAPH_VOLLEY,
	TELEGRAPH_SUMMON,
}

const BOSS_NAME: String = "NECROMANCER LORD"
const ACTION_COOLDOWN: float = 3.2
const TELEGRAPH_DURATION: float = 0.55
const VOLLEY_COUNT: int = 8
const SUMMON_COUNT: int = 3
const SUMMON_RADIUS: float = 28.0
const MAX_ENEMIES_FOR_SUMMON: int = 90

@export var is_final_boss: bool = false
@export var projectile_scene: PackedScene
@export var summon_enemy_scene: PackedScene
@export var treasure_chest_scene: PackedScene

@onready var visuals: Node2D = $Visuals
@onready var sprite: Sprite2D = $Visuals/Sprite2D
@onready var velocity_component = $VelocityComponent
@onready var health_component: HealthComponent = $HealthComponent

var state: State = State.CHASE
var action_timer: float = 2.0
var telegraph_timer: float = 0.0
var next_is_summon: bool = false


func _ready() -> void:
	add_to_group("enemy")
	add_to_group("boss")
	add_to_group("mini_boss")
	$HurtBoxComponent.hit.connect(on_hit)
	health_component.died.connect(on_died)
	if GameEvents != null:
		GameEvents.emit_boss_spawned(BOSS_NAME, health_component)


func _physics_process(delta: float) -> void:
	match state:
		State.CHASE:
			velocity_component.accelerate_to_player()
			velocity_component.move(self)
			_face(velocity.x)
			action_timer -= delta
			if action_timer <= 0.0:
				state = State.TELEGRAPH_SUMMON if next_is_summon else State.TELEGRAPH_VOLLEY
				next_is_summon = !next_is_summon
				telegraph_timer = TELEGRAPH_DURATION
		State.TELEGRAPH_VOLLEY:
			velocity_component.decelerate()
			velocity_component.move(self)
			telegraph_timer -= delta
			var pulse: float = 0.5 + (0.5 * sin(telegraph_timer * 26.0))
			sprite.modulate = Color(1.0, 0.5 + 0.5 * pulse, 1.0, 1.0)
			if telegraph_timer <= 0.0:
				sprite.modulate = Color.WHITE
				fire_radial_volley()
				state = State.CHASE
				action_timer = ACTION_COOLDOWN
		State.TELEGRAPH_SUMMON:
			velocity_component.decelerate()
			velocity_component.move(self)
			telegraph_timer -= delta
			var pulse: float = 0.5 + (0.5 * sin(telegraph_timer * 26.0))
			sprite.modulate = Color(0.5 + 0.5 * pulse, 1.0, 0.9, 1.0)
			if telegraph_timer <= 0.0:
				sprite.modulate = Color.WHITE
				summon_minions()
				state = State.CHASE
				action_timer = ACTION_COOLDOWN


func fire_radial_volley(count: int = VOLLEY_COUNT) -> Array[EnemyProjectile]:
	var fired: Array[EnemyProjectile] = []
	if projectile_scene == null:
		return fired
	var foreground_layer := get_tree().get_first_node_in_group("foreground_layer") as Node2D
	if foreground_layer == null:
		return fired

	var angle_offset: float = randf_range(0.0, TAU)
	for i in count:
		var angle: float = angle_offset + ((float(i) / float(max(count, 1))) * TAU)
		var projectile := projectile_scene.instantiate() as EnemyProjectile
		foreground_layer.add_child(projectile)
		projectile.global_position = global_position + Vector2(0, -10)
		projectile.launch(Vector2.RIGHT.rotated(angle), 100.0, 1.0)
		fired.append(projectile)
	return fired


func summon_minions(count: int = SUMMON_COUNT) -> Array[Node2D]:
	var summoned: Array[Node2D] = []
	if summon_enemy_scene == null:
		return summoned
	var entities_layer := get_tree().get_first_node_in_group("entities_layer")
	if entities_layer == null:
		return summoned
	var active_count: int = get_tree().get_nodes_in_group("enemy").size()
	var spawn_count: int = mini(count, maxi(MAX_ENEMIES_FOR_SUMMON - active_count, 0))
	if spawn_count <= 0:
		return summoned

	var base_angle: float = randf_range(0.0, TAU)
	for i in spawn_count:
		var angle: float = base_angle + ((float(i) / float(max(spawn_count, 1))) * TAU)
		var minion := summon_enemy_scene.instantiate() as Node2D
		entities_layer.add_child(minion)
		minion.global_position = global_position + (Vector2.RIGHT.rotated(angle) * SUMMON_RADIUS)
		summoned.append(minion)
	return summoned


func _face(x_vel: float) -> void:
	var move_sign: float = sign(x_vel)
	if move_sign != 0.0:
		visuals.scale = Vector2(move_sign, 1.0)


func on_hit() -> void:
	$HitAudioPlayerComponent.play_random()


func on_died() -> void:
	_drop_treasure_chest()
	if GameEvents != null:
		GameEvents.emit_boss_died(self)
		GameEvents.emit_wave_announcement("MINI-BOSS DEFEATED!")


func _drop_treasure_chest() -> void:
	if treasure_chest_scene == null:
		return
	var entities_layer := get_tree().get_first_node_in_group("entities_layer")
	if entities_layer == null:
		return
	var chest := treasure_chest_scene.instantiate() as Node2D
	entities_layer.add_child(chest)
	chest.global_position = global_position
