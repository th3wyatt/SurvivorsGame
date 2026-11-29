extends CanvasLayer

@onready var container: Control = %Container
@onready var boss_name_label: Label = %BossNameLabel
@onready var health_progress_bar: ProgressBar = %HealthProgressBar

var tracked_health: HealthComponent = null


func _ready() -> void:
	container.visible = false
	if GameEvents != null:
		GameEvents.boss_spawned.connect(on_boss_spawned)
		GameEvents.boss_died.connect(on_boss_died)


func on_boss_spawned(boss_name: String, health_component: HealthComponent) -> void:
	_disconnect_tracked_health()
	tracked_health = health_component
	boss_name_label.text = boss_name
	container.visible = true
	if tracked_health != null:
		tracked_health.health_changed.connect(on_health_changed)
		on_health_changed()


func on_health_changed() -> void:
	if tracked_health == null or !is_instance_valid(tracked_health):
		return
	health_progress_bar.value = tracked_health.get_health_percent()


func on_boss_died(_boss: Node2D) -> void:
	_disconnect_tracked_health()
	health_progress_bar.value = 0.0
	container.visible = false


func _disconnect_tracked_health() -> void:
	if tracked_health != null and is_instance_valid(tracked_health):
		if tracked_health.health_changed.is_connected(on_health_changed):
			tracked_health.health_changed.disconnect(on_health_changed)
	tracked_health = null
