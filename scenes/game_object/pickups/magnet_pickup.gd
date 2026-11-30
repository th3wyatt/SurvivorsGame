class_name MagnetPickup
extends Node2D

var floating_text_scene: PackedScene = preload("res://scenes/UI/floating_text.tscn")
var collected: bool = false
var bob_time: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	$Area2D.area_entered.connect(on_area_entered)


func _process(delta: float) -> void:
	bob_time += delta
	sprite.position.y = sin(bob_time * 4.0) * 2.0


const VIAL_STAGGER_SECONDS: float = 0.03
const MAX_STAGGER_SECONDS: float = 0.45


func collect_pickup() -> int:
	if collected:
		return 0
	collected = true
	var vials: Array[Node2D] = []
	for vial in get_tree().get_nodes_in_group("experience_vial"):
		if vial is Node2D and vial.has_method("start_collect") and !vial.is_collecting:
			vials.append(vial as Node2D)
	vials.sort_custom(func(a: Node2D, b: Node2D) -> bool:
		return a.global_position.distance_squared_to(global_position) < b.global_position.distance_squared_to(global_position)
	)
	var pulled_count: int = 0
	for vial in vials:
		var delay_sec: float = minf(float(pulled_count) * VIAL_STAGGER_SECONDS, MAX_STAGGER_SECONDS)
		vial.start_collect(delay_sec)
		pulled_count += 1

	var foreground := get_tree().get_first_node_in_group("foreground_layer")
	if foreground != null:
		var text := floating_text_scene.instantiate() as Node2D
		foreground.add_child(text)
		text.global_position = global_position + Vector2(0, -10)
		text.start("MAGNET!", false, Color(0.45, 0.90, 1.0, 1.0))

	queue_free()
	return pulled_count


func on_area_entered(_other_area: Area2D) -> void:
	collect_pickup()
