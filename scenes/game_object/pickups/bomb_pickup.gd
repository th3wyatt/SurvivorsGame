class_name BombPickup
extends Node2D

@export var blast_radius: float = 360.0
@export var blast_damage: float = 35.0
@export var freeze_duration: float = 4.0

var floating_text_scene: PackedScene = preload("res://scenes/UI/floating_text.tscn")
var collected: bool = false
var bob_time: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	$Area2D.area_entered.connect(on_area_entered)


func _process(delta: float) -> void:
	bob_time += delta
	sprite.position.y = sin(bob_time * 4.5) * 2.0


func collect_pickup() -> int:
	if collected:
		return 0
	collected = true

	var affected: int = 0
	var radius_sq: float = blast_radius * blast_radius
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if !(enemy is Node2D) or !is_instance_valid(enemy):
			continue
		if (enemy as Node2D).global_position.distance_squared_to(global_position) > radius_sq:
			continue
		var hc := enemy.get_node_or_null("HealthComponent") as HealthComponent
		if hc != null:
			hc.damage(blast_damage)
			if GameEvents != null:
				GameEvents.emit_damage_dealt("frost_nova", blast_damage, false)
		var status := enemy.get_node_or_null("StatusEffectComponent") as StatusEffectComponent
		if status != null:
			status.apply_status(&"freeze", freeze_duration)
		affected += 1

	var foreground := get_tree().get_first_node_in_group("foreground_layer")
	if foreground != null:
		_spawn_nova_vfx(foreground)
		var text := floating_text_scene.instantiate() as Node2D
		foreground.add_child(text)
		text.global_position = global_position + Vector2(0, -10)
		text.start("FROST NOVA!", false, Color(0.55, 0.92, 1.0, 1.0))
	if GameEvents != null:
		GameEvents.emit_screen_shake_requested(0.55)

	queue_free()
	return affected


func _spawn_nova_vfx(foreground: Node) -> void:
	var ring := Polygon2D.new()
	var points: PackedVector2Array = PackedVector2Array()
	var segments: int = 24
	for i in segments:
		var angle: float = (float(i) / float(segments)) * TAU
		points.append(Vector2.RIGHT.rotated(angle) * blast_radius)
	ring.polygon = points
	ring.color = Color(0.55, 0.92, 1.0, 0.35)
	foreground.add_child(ring)
	ring.global_position = global_position
	ring.scale = Vector2(0.05, 0.05)

	var tween := ring.create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector2.ONE, 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(ring, "modulate:a", 0.0, 0.45).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(ring.queue_free)


func on_area_entered(_other_area: Area2D) -> void:
	collect_pickup()
