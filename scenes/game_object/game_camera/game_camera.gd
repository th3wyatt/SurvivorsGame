extends Camera2D

const MAX_OFFSET: Vector2 = Vector2(8.0, 8.0)
const TRAUMA_DECAY: float = 2.5
const NOISE_SPEED: float = 32.0

var target_position: Vector2 = Vector2.ZERO
var trauma: float = 0.0
var _noise_time: float = 0.0
var _noise: FastNoiseLite = FastNoiseLite.new()


func _ready() -> void:
	make_current()
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_noise.frequency = 0.85
	_noise.seed = randi()
	if GameEvents != null:
		GameEvents.player_damaged.connect(on_player_damaged)
		GameEvents.screen_shake_requested.connect(add_trauma)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		clear_trauma()


func _process(delta: float) -> void:
	acquire_target()
	global_position = global_position.lerp(target_position, 1.0 - exp(-delta * 20.0))
	update_shake(delta)


func add_trauma(amount: float) -> void:
	if amount <= 0.0:
		return
	trauma = clampf(trauma + amount, 0.0, 1.0)


func clear_trauma() -> void:
	trauma = 0.0
	offset = Vector2.ZERO


func update_shake(delta: float) -> void:
	if trauma > 0.0:
		trauma = maxf(trauma - (TRAUMA_DECAY * delta), 0.0)
	if trauma <= 0.0 or (RunConfig != null and !RunConfig.screen_shake_enabled):
		offset = Vector2.ZERO
		return
	_noise_time += delta * NOISE_SPEED
	var shake: float = trauma * trauma
	offset = Vector2(
		_noise.get_noise_2d(0.0, _noise_time) * MAX_OFFSET.x * shake,
		_noise.get_noise_2d(100.0, _noise_time) * MAX_OFFSET.y * shake
	).round()


func on_player_damaged() -> void:
	add_trauma(0.45)


func acquire_target() -> void:
	var player_nodes = get_tree().get_nodes_in_group("player")
	if player_nodes.size() > 0:
		var player = player_nodes[0] as Node2D
		target_position = player.global_position
