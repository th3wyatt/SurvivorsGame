class_name LightningAbility
extends Node2D

const FADE_DURATION: float = 0.25
const JAG_SEGMENTS: int = 4
const JAG_AMPLITUDE: float = 8.0

@onready var hitbox_component: HitboxComponent = $HitBoxComponent
@onready var outer_line: Line2D = $OuterLine2D
@onready var inner_line: Line2D = $InnerLine2D


func strike_targets(origin: Vector2, targets: Array[Node2D]) -> void:
	var bolt_points := PackedVector2Array()
	var prev_world: Vector2 = origin
	bolt_points.append(to_local(prev_world))

	for target in targets:
		if !is_instance_valid(target):
			continue
		var target_pos: Vector2 = target.global_position
		var segment_dir: Vector2 = target_pos - prev_world
		var perp: Vector2 = Vector2(-segment_dir.y, segment_dir.x).normalized()

		for s in range(1, JAG_SEGMENTS):
			var t: float = float(s) / float(JAG_SEGMENTS)
			var offset: Vector2 = perp * randf_range(-JAG_AMPLITUDE, JAG_AMPLITUDE)
			bolt_points.append(to_local(prev_world.lerp(target_pos, t) + offset))

		bolt_points.append(to_local(target_pos))
		prev_world = target_pos

		var hurt_box := target.get_node_or_null("HurtBoxComponent") as HurtBoxComponent
		if hurt_box != null:
			hurt_box.apply_hitbox(hitbox_component)
		else:
			var health := target.get_node_or_null("HealthComponent") as HealthComponent
			if health != null:
				health.damage(hitbox_component.damage)

	outer_line.points = bolt_points
	inner_line.points = bolt_points

	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, FADE_DURATION).set_ease(Tween.EASE_IN)
	tween.tween_callback(queue_free)
