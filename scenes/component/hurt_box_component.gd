extends Area2D
class_name HurtBoxComponent

signal hit

@export var health_component: HealthComponent
@export var velocity_component: Node
@export var status_effect_component: StatusEffectComponent

var floating_text_scene = preload("res://scenes/UI/floating_text.tscn") as PackedScene

func _ready():
	area_entered.connect(on_area_entered)
	

func on_area_entered(other_area: Area2D):
	if not other_area is HitboxComponent:
		return
	apply_hitbox(other_area as HitboxComponent)


func apply_hitbox(hitbox_component: HitboxComponent) -> void:
	if health_component == null:
		return
	
	health_component.damage(hitbox_component.damage)
	if GameEvents != null and hitbox_component.damage > 0.0 and (owner == null or owner.is_in_group("enemy")):
		GameEvents.emit_damage_dealt(hitbox_component.source_id, hitbox_component.damage, hitbox_component.is_crit)

	var vel_comp: Node = velocity_component
	if vel_comp == null and owner != null:
		vel_comp = owner.get_node_or_null("VelocityComponent")
	if vel_comp != null and hitbox_component.knockback_force > 0.0 and vel_comp.has_method("apply_knockback"):
		var origin: Vector2 = hitbox_component.knockback_origin if hitbox_component.has_knockback_origin else hitbox_component.global_position
		var kb_dir: Vector2 = (global_position - origin).normalized()
		if kb_dir == Vector2.ZERO:
			kb_dir = Vector2.RIGHT
		vel_comp.apply_knockback(kb_dir, hitbox_component.knockback_force)

	var status_comp: StatusEffectComponent = status_effect_component
	if status_comp == null and owner != null:
		status_comp = owner.get_node_or_null("StatusEffectComponent") as StatusEffectComponent
	if status_comp != null and hitbox_component.status_effect_type != &"":
		status_comp.apply_status(
			hitbox_component.status_effect_type,
			hitbox_component.status_duration,
			hitbox_component.status_potency,
			hitbox_component.source_id
		)
	
	var show_damage_numbers: bool = RunConfig == null or RunConfig.damage_numbers_enabled
	var foreground_layer = get_tree().get_first_node_in_group("foreground_layer")
	if show_damage_numbers and foreground_layer != null:
		var floating_text = floating_text_scene.instantiate() as Node2D
		foreground_layer.add_child(floating_text)
		floating_text.global_position = global_position + (Vector2.UP * 16)
		
		var format_string = "%0.1f"
		if round(hitbox_component.damage) == hitbox_component.damage:
			format_string = "%0.0f"
		floating_text.start(format_string % hitbox_component.damage, hitbox_component.is_crit)
	
	hit.emit()
