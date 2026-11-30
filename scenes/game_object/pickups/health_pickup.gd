class_name HealthPickup
extends Node2D

@export var heal_amount: float = 3.0

var floating_text_scene: PackedScene = preload("res://scenes/UI/floating_text.tscn")
var collected: bool = false
var bob_time: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	$Area2D.area_entered.connect(on_area_entered)


func _process(delta: float) -> void:
	bob_time += delta
	sprite.position.y = sin(bob_time * 4.0) * 2.0


func collect_pickup() -> bool:
	if collected:
		return false
	collected = true

	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		var hc := player.get_node_or_null("HealthComponent") as HealthComponent
		if hc != null:
			hc.heal(heal_amount)

	var foreground := get_tree().get_first_node_in_group("foreground_layer")
	if foreground != null:
		var text := floating_text_scene.instantiate() as Node2D
		foreground.add_child(text)
		text.global_position = global_position + Vector2(0, -10)
		text.start("+%d HP" % int(round(heal_amount)), false, Color(0.35, 0.96, 0.45, 1.0))

	queue_free()
	return true


func on_area_entered(_other_area: Area2D) -> void:
	collect_pickup()
