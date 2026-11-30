extends CanvasLayer

const HOLD_DURATION: float = 2.2
const FADE_IN_DURATION: float = 0.2
const FADE_OUT_DURATION: float = 0.4

@onready var banner: PanelContainer = %Banner
@onready var label: Label = %AnnouncementLabel

var active_tween: Tween = null


func _ready() -> void:
	banner.visible = false
	banner.modulate = Color(1.0, 1.0, 1.0, 0.0)
	if GameEvents != null:
		GameEvents.wave_announcement.connect(show_announcement)


func show_announcement(text: String) -> void:
	if text.strip_edges() == "":
		return
	if active_tween != null and active_tween.is_valid():
		active_tween.kill()

	label.text = text
	banner.visible = true
	banner.modulate = Color(1.0, 1.0, 1.0, 0.0)

	active_tween = create_tween()
	active_tween.tween_property(banner, "modulate:a", 1.0, FADE_IN_DURATION).set_ease(Tween.EASE_OUT)
	active_tween.tween_interval(HOLD_DURATION)
	active_tween.tween_property(banner, "modulate:a", 0.0, FADE_OUT_DURATION).set_ease(Tween.EASE_IN)
	active_tween.tween_callback(_hide_banner)


func _hide_banner() -> void:
	banner.visible = false
