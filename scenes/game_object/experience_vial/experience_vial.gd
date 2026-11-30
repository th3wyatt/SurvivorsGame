extends Node2D

const CHAIN_WINDOW_MSEC: int = 350
const MIN_AUDIO_INTERVAL_MSEC: int = 25
const BASE_PITCH: float = 0.95
const PITCH_STEP: float = 0.04
const MAX_PITCH: float = 1.55

static var _chain_count: int = 0
static var _last_collect_msec: int = -10000
static var _last_audio_msec: int = -10000

@onready var collision_shape_2d = $Area2D/CollisionShape2D
@onready var sprite = $Sprite2D

var is_collecting: bool = false


static func reset_pitch_chain() -> void:
	_chain_count = 0
	_last_collect_msec = -10000
	_last_audio_msec = -10000


static func try_get_collect_pitch(now_msec: int = -1) -> float:
	var current_msec: int = now_msec if now_msec >= 0 else Time.get_ticks_msec()
	if current_msec - _last_audio_msec < MIN_AUDIO_INTERVAL_MSEC:
		return -1.0
	if current_msec - _last_collect_msec <= CHAIN_WINDOW_MSEC:
		_chain_count += 1
	else:
		_chain_count = 0
	_last_collect_msec = current_msec
	_last_audio_msec = current_msec
	return clampf(BASE_PITCH + (float(_chain_count) * PITCH_STEP), BASE_PITCH, MAX_PITCH)


# Called when the node enters the scene tree for the first time.
func _ready():
	add_to_group("experience_vial")
	$Area2D.area_entered.connect(on_area_entered)
	
func tween_collect(percent: float, start_position: Vector2):
	var player = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	
	global_position = start_position.lerp(player.global_position, percent)
	var direction_from_start = player.global_position - start_position
	
	var target_rotation = direction_from_start.angle() + deg_to_rad(90)
	rotation = lerp_angle(rotation, target_rotation, 1 - exp(-2 * get_process_delta_time()))


func collect():
	GameEvents.emit_experience_vial_collected(1)
	queue_free()


func disable_collision():
	collision_shape_2d.disabled = true


func _play_collect_audio() -> void:
	var target_pitch: float = try_get_collect_pitch()
	if target_pitch > 0.0:
		$RandomStreamPlayer2dComponent.play_random(target_pitch)


func start_collect(delay_sec: float = 0.0) -> void:
	if is_collecting:
		return
	is_collecting = true
	Callable(disable_collision).call_deferred()
	var tween = create_tween()
	if delay_sec > 0.0:
		tween.tween_interval(delay_sec)
		tween.tween_callback(_play_collect_audio)
	else:
		_play_collect_audio()
	tween.tween_method(
		tween_collect.bind(global_position), 
		0.0, 
		1.0, 
		.5
	).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	tween.parallel().tween_property(sprite, "scale", Vector2.ZERO, .05).set_delay(.45)
	tween.tween_callback(collect)


func on_area_entered(_other_area: Area2D):
	start_collect()



