extends CanvasLayer

signal back_pressed

@onready var window_button: Button = %WindowButton
@onready var screen_shake_button: Button = %ScreenShakeButton
@onready var damage_numbers_button: Button = %DamageNumbersButton
@onready var sfx_slider = %SfxSlider
@onready var music_slider = %MusicSlider
@onready var back_button = %BackButton


func _ready():
	back_button.pressed.connect(on_back_pressed)
	window_button.pressed.connect(on_window_button_pressed)
	screen_shake_button.pressed.connect(on_screen_shake_pressed)
	damage_numbers_button.pressed.connect(on_damage_numbers_pressed)
	sfx_slider.value_changed.connect(on_audio_slider_changed.bind("sfx"))
	music_slider.value_changed.connect(on_audio_slider_changed.bind("music"))
	sfx_slider.drag_ended.connect(on_audio_slider_drag_ended)
	music_slider.drag_ended.connect(on_audio_slider_drag_ended)
	update_display()


func update_display():
	window_button.text = "Windowed"
	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_FULLSCREEN:
		window_button.text = "Fullscreen"
	sfx_slider.set_value_no_signal(get_bus_volume_precent("sfx"))
	music_slider.set_value_no_signal(get_bus_volume_precent("music"))
	if RunConfig != null:
		screen_shake_button.text = "On" if RunConfig.screen_shake_enabled else "Off"
		damage_numbers_button.text = "On" if RunConfig.damage_numbers_enabled else "Off"


func get_bus_volume_precent(bus_name: String) -> float:
	if RunConfig != null:
		return RunConfig.get_bus_percent(bus_name)
	var bus_index = AudioServer.get_bus_index(bus_name)
	if bus_index < 0 or AudioServer.is_bus_mute(bus_index):
		return 0.0
	return clampf(db_to_linear(AudioServer.get_bus_volume_db(bus_index)), 0.0, 1.0)


func set_bus_volume_precent(bus_name: String, percent: float) -> void:
	if RunConfig != null:
		RunConfig.set_bus_percent(bus_name, percent)
		return
	var bus_index = AudioServer.get_bus_index(bus_name)
	if bus_index < 0:
		return
	var clamped: float = clampf(percent, 0.0, 1.0)
	if clamped <= 0.0001:
		AudioServer.set_bus_mute(bus_index, true)
		AudioServer.set_bus_volume_db(bus_index, -80.0)
	else:
		AudioServer.set_bus_mute(bus_index, false)
		AudioServer.set_bus_volume_db(bus_index, linear_to_db(clamped))


func on_window_button_pressed():
	var mode = DisplayServer.window_get_mode()
	if mode != DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	update_display()


func on_screen_shake_pressed() -> void:
	if RunConfig == null:
		return
	RunConfig.screen_shake_enabled = !RunConfig.screen_shake_enabled
	RunConfig.save_settings()
	update_display()


func on_damage_numbers_pressed() -> void:
	if RunConfig == null:
		return
	RunConfig.damage_numbers_enabled = !RunConfig.damage_numbers_enabled
	RunConfig.save_settings()
	update_display()


func on_audio_slider_changed(value: float, bus_name: String) -> void:
	set_bus_volume_precent(bus_name, value)


func on_audio_slider_drag_ended(value_changed: bool) -> void:
	if value_changed and RunConfig != null:
		RunConfig.save_settings()


func on_back_pressed():
	if RunConfig != null:
		RunConfig.save_settings()
	ScreenTransition.transition()
	await ScreenTransition.transition_halfway
	back_pressed.emit()
