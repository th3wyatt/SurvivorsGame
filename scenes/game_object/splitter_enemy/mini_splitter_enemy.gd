class_name MiniSplitterEnemy
extends CharacterBody2D

@onready var visuals: Node2D = $Visuals
@onready var velocity_component = $VelocityComponent
@onready var health_component: HealthComponent = $HealthComponent


func _ready() -> void:
	add_to_group("enemy")
	$HurtBoxComponent.hit.connect(on_hit)


func _physics_process(_delta: float) -> void:
	velocity_component.accelerate_to_player()
	velocity_component.move(self)

	var move_sign: float = sign(velocity.x)
	if move_sign != 0.0:
		visuals.scale = Vector2(move_sign, 1.0)


func on_hit() -> void:
	$HitAudioPlayerComponent.play_random()
