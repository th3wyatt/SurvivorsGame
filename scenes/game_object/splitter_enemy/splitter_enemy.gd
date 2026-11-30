class_name SplitterEnemy
extends CharacterBody2D

@export var mini_enemy_scene: PackedScene
@export var split_count: int = 2
@export var split_spawn_offset: float = 10.0

@onready var visuals: Node2D = $Visuals
@onready var velocity_component = $VelocityComponent
@onready var health_component: HealthComponent = $HealthComponent

var has_split: bool = false


func _ready() -> void:
	add_to_group("enemy")
	$HurtBoxComponent.hit.connect(on_hit)
	health_component.died.connect(on_died)


func _physics_process(_delta: float) -> void:
	velocity_component.accelerate_to_player()
	velocity_component.move(self)

	var move_sign: float = sign(velocity.x)
	if move_sign != 0.0:
		visuals.scale = Vector2(move_sign, 1.0)


func on_hit() -> void:
	$HitAudioPlayerComponent.play_random()


func on_died() -> void:
	if has_split or mini_enemy_scene == null:
		return
	has_split = true

	var entities_layer := get_tree().get_first_node_in_group("entities_layer")
	if entities_layer == null:
		return

	var base_angle: float = randf_range(0.0, TAU)
	for i in split_count:
		var angle: float = base_angle + ((float(i) / float(max(split_count, 1))) * TAU)
		var mini := mini_enemy_scene.instantiate() as Node2D
		entities_layer.add_child(mini)
		mini.global_position = global_position + (Vector2.RIGHT.rotated(angle) * split_spawn_offset)
