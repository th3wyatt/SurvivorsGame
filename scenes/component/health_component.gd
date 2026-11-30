extends Node
class_name HealthComponent

signal died
signal revived
signal health_changed
signal health_decreased

@export var max_health: float = 10
var current_health
var revivals_remaining: int = 0


func _ready():
	current_health = max_health


func damage(damage_amount: float):
	current_health = clamp(current_health - damage_amount, 0, max_health)
	health_changed.emit()
	if damage_amount > 0:
		health_decreased.emit()
	Callable(check_death).call_deferred()


func heal(heal_amount: float):
	damage(-heal_amount)


func increase_max_health(amount: float, heal_same_amount: bool = true) -> void:
	if amount <= 0.0:
		return
	max_health += amount
	if heal_same_amount:
		current_health = clamp(current_health + amount, 0.0, max_health)
	health_changed.emit()


func get_health_percent():
	if max_health <= 0:
		return 0
	return min(current_health / max_health, 1)


func check_death():
	if current_health == 0:
		if revivals_remaining > 0:
			revivals_remaining -= 1
			current_health = max(ceil(max_health * 0.5), 1.0)
			health_changed.emit()
			revived.emit()
			return
		died.emit()
		owner.queue_free()
