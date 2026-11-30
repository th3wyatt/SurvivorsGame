class_name StatusEffectComponent
extends Node2D

const BURN_TICK_INTERVAL: float = 0.5

@export var health_component: HealthComponent
@export var velocity_component: Node
@export var sprite: Sprite2D

@onready var burn_particles: CPUParticles2D = $BurnParticles
@onready var frost_particles: CPUParticles2D = $FrostParticles

var floating_text_scene: PackedScene = preload("res://scenes/UI/floating_text.tscn")

var burn_timer: float = 0.0
var burn_damage_per_tick: float = 0.0
var burn_tick_accumulator: float = 0.0
var burn_source_id: String = "burn"

var slow_timer: float = 0.0
var slow_speed_multiplier: float = 1.0

var freeze_timer: float = 0.0


func _ready() -> void:
	_refresh_modifiers()


func _physics_process(delta: float) -> void:
	var changed: bool = false

	if freeze_timer > 0.0:
		freeze_timer = max(freeze_timer - delta, 0.0)
		if freeze_timer <= 0.0:
			changed = true

	if slow_timer > 0.0:
		slow_timer = max(slow_timer - delta, 0.0)
		if slow_timer <= 0.0:
			slow_speed_multiplier = 1.0
			changed = true

	if burn_timer > 0.0:
		burn_timer = max(burn_timer - delta, 0.0)
		burn_tick_accumulator += delta
		while burn_tick_accumulator >= BURN_TICK_INTERVAL:
			burn_tick_accumulator -= BURN_TICK_INTERVAL
			if health_component != null and burn_damage_per_tick > 0.0:
				health_component.damage(burn_damage_per_tick)
				if GameEvents != null and (owner == null or owner.is_in_group("enemy")):
					GameEvents.emit_damage_dealt(burn_source_id, burn_damage_per_tick, false)
				_spawn_burn_floating_text(burn_damage_per_tick)
		if burn_timer <= 0.0:
			burn_damage_per_tick = 0.0
			burn_tick_accumulator = 0.0
			burn_source_id = "burn"
			changed = true

	if changed:
		_refresh_modifiers()


func apply_status(effect_type: StringName, duration: float, potency: float = 0.0, source_id: String = "") -> void:
	if duration <= 0.0:
		return
	match effect_type:
		&"burn":
			burn_timer = max(burn_timer, duration)
			burn_damage_per_tick = max(burn_damage_per_tick, potency if potency > 0.0 else 2.0)
			if source_id != "" and source_id != "unknown":
				burn_source_id = source_id
		&"slow":
			slow_timer = max(slow_timer, duration)
			var target_mult: float = clamp(potency if potency > 0.0 else 0.55, 0.1, 0.95)
			slow_speed_multiplier = min(slow_speed_multiplier, target_mult)
		&"freeze":
			freeze_timer = max(freeze_timer, duration)
	_refresh_modifiers()


func is_burning() -> bool:
	return burn_timer > 0.0


func is_slowed() -> bool:
	return slow_timer > 0.0


func is_frozen() -> bool:
	return freeze_timer > 0.0


func _spawn_burn_floating_text(amount: float) -> void:
	if !is_inside_tree():
		return
	if RunConfig != null and !RunConfig.damage_numbers_enabled:
		return
	var foreground_layer := get_tree().get_first_node_in_group("foreground_layer")
	if foreground_layer == null:
		return
	var floating_text := floating_text_scene.instantiate() as Node2D
	foreground_layer.add_child(floating_text)
	floating_text.global_position = global_position + Vector2(randf_range(-5.0, 5.0), -14.0)
	var format_string: String = "%0.0f" if round(amount) == amount else "%0.1f"
	floating_text.start(format_string % amount, false, Color(1.0, 0.50, 0.16, 1.0))


func _refresh_modifiers() -> void:
	if velocity_component != null and "speed_multiplier" in velocity_component:
		if freeze_timer > 0.0:
			velocity_component.speed_multiplier = 0.0
		elif slow_timer > 0.0:
			velocity_component.speed_multiplier = slow_speed_multiplier
		else:
			velocity_component.speed_multiplier = 1.0

	if sprite != null:
		if freeze_timer > 0.0:
			sprite.modulate = Color(0.45, 0.82, 1.0, 1.0)
		elif slow_timer > 0.0:
			sprite.modulate = Color(0.68, 0.90, 1.0, 1.0)
		elif burn_timer > 0.0:
			sprite.modulate = Color(1.0, 0.62, 0.35, 1.0)
		else:
			sprite.modulate = Color.WHITE

	if burn_particles != null:
		burn_particles.emitting = burn_timer > 0.0

	if frost_particles != null:
		frost_particles.emitting = freeze_timer > 0.0 or slow_timer > 0.0
		frost_particles.color = Color(0.55, 0.92, 1.0, 0.95) if freeze_timer > 0.0 else Color(0.72, 0.95, 1.0, 0.8)
