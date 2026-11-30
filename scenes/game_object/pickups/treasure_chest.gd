class_name TreasureChest
extends Node2D

var collected: bool = false
var bob_time: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	$Area2D.area_entered.connect(on_area_entered)


func _process(delta: float) -> void:
	bob_time += delta
	sprite.position.y = sin(bob_time * 3.5) * 1.5


func collect_pickup() -> bool:
	if collected:
		return false
	collected = true
	if GameEvents != null:
		GameEvents.emit_treasure_chest_collected()
	queue_free()
	return true


func on_area_entered(_other_area: Area2D) -> void:
	collect_pickup()
