extends CharacterBody2D

const DASH_SPEED_MULTIPLIER: float = 2.8
const BASE_DASH_COOLDOWN: float = 2.0
const GHOST_SPAWN_INTERVAL: float = 0.04
const REVIVE_INVULN_DURATION: float = 1.5
const REVIVE_KNOCKBACK_RADIUS: float = 180.0
const REVIVE_KNOCKBACK_FORCE: float = 320.0
const META_MAX_HEALTH_PER_RANK: float = 2.0
const META_MOVE_SPEED_PER_RANK: float = 0.05

var floating_text_scene: PackedScene = preload("res://scenes/UI/floating_text.tscn")

@export var arena_time_manager: Node

@onready var damager_interval_timer = $DamageIntervalTimer
@onready var dash_duration_timer: Timer = $DashDurationTimer
@onready var dash_cooldown_timer: Timer = $DashCooldownTimer
@onready var health_component = $HealthComponent
@onready var player_stats_component: PlayerStatsComponent = $PlayerStatsComponent
@onready var health_bar = $HealthBar
@onready var abilities = $Abilities
@onready var animation_player = $AnimationPlayer
@onready var visuals = $Visuals
@onready var sprite: Sprite2D = $Visuals/Sprite2D
@onready var velocity_component = $VelocityComponent
@onready var pickup_collision_shape: CollisionShape2D = $PickupArea2D/CollisionShape2D

var number_colliding_bodies = 0
var base_speed = 0
var base_pickup_radius: float = 32.0
var is_dashing: bool = false
var dash_direction: Vector2 = Vector2.RIGHT
var last_facing_direction: Vector2 = Vector2.RIGHT
var ghost_spawn_timer: float = 0.0
var revive_invuln_timer: float = 0.0

func _ready():
	if arena_time_manager != null:
		arena_time_manager.arena_difficulty_increased.connect(on_arena_difficulty_increased)
	base_speed = velocity_component.max_speed
	if RunConfig != null and RunConfig.selected_character != null:
		apply_character_definition(RunConfig.selected_character)
	_apply_meta_upgrades()
	if pickup_collision_shape.shape is CircleShape2D:
		pickup_collision_shape.shape = pickup_collision_shape.shape.duplicate()
		base_pickup_radius = (pickup_collision_shape.shape as CircleShape2D).radius
	player_stats_component.stats_changed.connect(update_pickup_radius)
	$CollisionArea2D.body_entered.connect(on_body_entered)
	$CollisionArea2D.body_exited.connect(on_body_exited)
	$CollisionArea2D.area_entered.connect(on_collision_area_entered)
	damager_interval_timer.timeout.connect(on_damage_interval_timer_timeout)
	dash_duration_timer.timeout.connect(on_dash_duration_timeout)
	health_component.health_decreased.connect(on_health_decreased)
	health_component.health_changed.connect(on_health_changed)
	health_component.revived.connect(on_revived)
	GameEvents.ability_upgrade_added.connect(on_ability_upgrade_added)
	update_pickup_radius()
	update_health_display()


func apply_character_definition(character: CharacterDefinition) -> void:
	if character == null:
		return
	if character.sprite_texture != null:
		sprite.texture = character.sprite_texture
	health_component.max_health = character.max_health
	health_component.current_health = character.max_health
	base_speed = character.base_speed
	velocity_component.max_speed = base_speed
	player_stats_component.apply_meta_upgrades(character.damage_bonus)

	if character.starting_ability != null and character.starting_ability.ability_controller_scene != null:
		for child in abilities.get_children():
			abilities.remove_child(child)
			child.queue_free()
		abilities.add_child(character.starting_ability.ability_controller_scene.instantiate())


func _apply_meta_upgrades() -> void:
	if MetaProgression == null:
		return
	var meta_max_health: int = MetaProgression.get_upgrade_count("max_health")
	if meta_max_health > 0:
		health_component.increase_max_health(float(meta_max_health) * META_MAX_HEALTH_PER_RANK, true)
	var meta_move_speed: int = MetaProgression.get_upgrade_count("move_speed")
	if meta_move_speed > 0:
		base_speed = base_speed * (1.0 + (float(meta_move_speed) * META_MOVE_SPEED_PER_RANK))
		velocity_component.max_speed = base_speed
	health_component.revivals_remaining = MetaProgression.get_upgrade_count("revival")


func is_invulnerable() -> bool:
	return is_dashing or revive_invuln_timer > 0.0

func _physics_process(delta: float):
	if revive_invuln_timer > 0.0:
		revive_invuln_timer = max(revive_invuln_timer - delta, 0.0)
		if revive_invuln_timer <= 0.0 and !is_dashing:
			visuals.modulate = Color.WHITE
	var movement_vector: Vector2 = get_movement_vector()
	var direction: Vector2 = movement_vector.normalized()
	if direction != Vector2.ZERO:
		last_facing_direction = direction

	if Input.is_action_just_pressed("dash"):
		try_dash(direction)

	if is_dashing:
		velocity = dash_direction * float(velocity_component.max_speed) * DASH_SPEED_MULTIPLIER
		move_and_slide()
		ghost_spawn_timer -= delta
		if ghost_spawn_timer <= 0.0:
			ghost_spawn_timer = GHOST_SPAWN_INTERVAL
			_spawn_dash_ghost()
		var dash_sign: float = sign(dash_direction.x)
		if dash_sign != 0.0:
			visuals.scale = Vector2(dash_sign, 1.0)
		return

	velocity_component.accelerate_in_direction(direction)
	velocity_component.move(self)
	
	if movement_vector.x != 0 || movement_vector.y !=0:
		animation_player.play("walk")
	else:
		animation_player.play("RESET")
		
	var move_sign = sign(movement_vector.x)
	if move_sign != 0:
		visuals.scale = Vector2(move_sign, 1)


func try_dash(input_direction: Vector2 = Vector2.ZERO) -> bool:
	if is_dashing or !dash_cooldown_timer.is_stopped():
		return false
	dash_direction = input_direction.normalized() if input_direction != Vector2.ZERO else last_facing_direction
	if dash_direction == Vector2.ZERO:
		dash_direction = Vector2.RIGHT

	is_dashing = true
	ghost_spawn_timer = 0.0
	var cooldown_duration: float = player_stats_component.get_adjusted_wait_time(BASE_DASH_COOLDOWN)
	dash_cooldown_timer.wait_time = cooldown_duration
	dash_duration_timer.start()
	dash_cooldown_timer.start()
	visuals.modulate = Color(0.78, 0.96, 1.0, 0.72)
	_spawn_dash_ghost()
	if GameEvents != null:
		GameEvents.emit_player_dashed(cooldown_duration)
	return true


func _spawn_dash_ghost() -> void:
	var entities_layer = get_tree().get_first_node_in_group("entities_layer")
	if entities_layer == null or sprite == null:
		return
	var ghost := Sprite2D.new()
	ghost.texture = sprite.texture
	ghost.offset = sprite.offset
	ghost.scale = visuals.scale
	ghost.global_position = global_position
	ghost.modulate = Color(0.55, 0.88, 1.0, 0.55)
	entities_layer.add_child(ghost)
	var tween := ghost.create_tween()
	tween.tween_property(ghost, "modulate:a", 0.0, 0.18).set_ease(Tween.EASE_OUT)
	tween.tween_callback(ghost.queue_free)


func on_dash_duration_timeout() -> void:
	is_dashing = false
	visuals.modulate = Color.WHITE
	velocity_component.velocity = velocity * 0.35
	check_deal_damage()

func get_movement_vector():
	var x_movement = Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
	var y_movement = Input.get_action_strength("move_down") - Input.get_action_strength("move_up")
	return Vector2(x_movement, y_movement)


func check_deal_damage():
	if is_invulnerable() or number_colliding_bodies == 0 || !damager_interval_timer.is_stopped():
		return
	var damage_amount: float = player_stats_component.calculate_damage_taken(1.0)
	health_component.damage(damage_amount)
	damager_interval_timer.start()


func update_pickup_radius() -> void:
	if pickup_collision_shape.shape is CircleShape2D:
		(pickup_collision_shape.shape as CircleShape2D).radius = base_pickup_radius * player_stats_component.pickup_radius_multiplier
	

func update_health_display():
	health_bar.value = health_component.get_health_percent()


func on_body_entered(other_body: Node2D):
	number_colliding_bodies += 1
	check_deal_damage()


func on_body_exited(other_body: Node2D):
	number_colliding_bodies -= 1


func on_collision_area_entered(other_area: Area2D) -> void:
	if not other_area is EnemyProjectile:
		return
	if is_invulnerable():
		return
	var projectile := other_area as EnemyProjectile
	if damager_interval_timer.is_stopped():
		var damage_amount: float = player_stats_component.calculate_damage_taken(projectile.damage)
		health_component.damage(damage_amount)
		damager_interval_timer.start()
	projectile.on_hit_player()


func on_revived() -> void:
	revive_invuln_timer = REVIVE_INVULN_DURATION
	visuals.modulate = Color(1.0, 0.92, 0.45, 0.85)
	if GameEvents != null:
		GameEvents.emit_screen_shake_requested(0.6)
		GameEvents.request_hitstop(0.045)
	var radius_sq: float = REVIVE_KNOCKBACK_RADIUS * REVIVE_KNOCKBACK_RADIUS
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if !(enemy is Node2D) or !is_instance_valid(enemy):
			continue
		var enemy_node := enemy as Node2D
		if enemy_node.global_position.distance_squared_to(global_position) > radius_sq:
			continue
		var vel_comp := enemy_node.get_node_or_null("VelocityComponent")
		if vel_comp != null and vel_comp.has_method("apply_knockback"):
			var dir: Vector2 = (enemy_node.global_position - global_position).normalized()
			if dir == Vector2.ZERO:
				dir = Vector2.RIGHT
			vel_comp.apply_knockback(dir, REVIVE_KNOCKBACK_FORCE)

	var foreground := get_tree().get_first_node_in_group("foreground_layer")
	if foreground != null:
		_spawn_revive_vfx(foreground)
		var text := floating_text_scene.instantiate() as Node2D
		foreground.add_child(text)
		text.global_position = global_position + Vector2(0, -14)
		text.start("REVIVED!", true, Color(1.0, 0.9, 0.35, 1.0))


func _spawn_revive_vfx(foreground: Node) -> void:
	var ring := Polygon2D.new()
	var points := PackedVector2Array()
	var segments: int = 24
	for i in segments:
		var angle: float = (float(i) / float(segments)) * TAU
		points.append(Vector2.RIGHT.rotated(angle) * REVIVE_KNOCKBACK_RADIUS)
	ring.polygon = points
	ring.color = Color(1.0, 0.88, 0.35, 0.4)
	foreground.add_child(ring)
	ring.global_position = global_position
	ring.scale = Vector2(0.08, 0.08)
	var tween := ring.create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector2.ONE, 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(ring, "modulate:a", 0.0, 0.45).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(ring.queue_free)


func spawn_level_up_burst() -> void:
	var foreground := get_tree().get_first_node_in_group("foreground_layer")
	if foreground == null:
		return

	var ring := Polygon2D.new()
	ring.name = "LevelUpBurstRing"
	ring.process_mode = Node.PROCESS_MODE_ALWAYS
	var points := PackedVector2Array()
	var segments: int = 24
	for i in segments:
		var angle: float = (float(i) / float(segments)) * TAU
		points.append(Vector2.RIGHT.rotated(angle) * 60.0)
	ring.polygon = points
	ring.color = Color(1.0, 0.9, 0.35, 0.6)
	foreground.add_child(ring)
	ring.global_position = global_position
	ring.scale = Vector2(0.15, 0.15)
	var tween := ring.create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector2.ONE, 0.38).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(ring, "modulate:a", 0.0, 0.42).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(ring.queue_free)

	var particles := CPUParticles2D.new()
	particles.name = "LevelUpBurstParticles"
	particles.process_mode = Node.PROCESS_MODE_ALWAYS
	particles.one_shot = true
	particles.explosiveness = 0.92
	particles.amount = 16
	particles.lifetime = 0.45
	particles.direction = Vector2.UP
	particles.spread = 180.0
	particles.gravity = Vector2(0.0, 35.0)
	particles.initial_velocity_min = 45.0
	particles.initial_velocity_max = 95.0
	particles.scale_amount_min = 1.5
	particles.scale_amount_max = 3.0
	particles.color = Color(1.0, 0.92, 0.42, 1.0)
	foreground.add_child(particles)
	particles.global_position = global_position
	particles.finished.connect(particles.queue_free)
	particles.emitting = true


func on_damage_interval_timer_timeout():
	check_deal_damage()


func on_health_decreased():
	GameEvents.emit_player_damaged()
	$HitRandomStreamPlayerComponent.play_random()
	

func on_health_changed():
	update_health_display()
	


func on_ability_upgrade_added(ability_upgrade: AbilityUpgrade, current_upgrades: Dictionary):
	if ability_upgrade is AbilityEvolution:
		var evolution := ability_upgrade as AbilityEvolution
		if evolution.replaces_controller_name != "":
			var old_controller := abilities.get_node_or_null(evolution.replaces_controller_name)
			if old_controller != null:
				old_controller.queue_free()
		var evolved_controller := evolution.ability_controller_scene.instantiate()
		abilities.add_child(evolved_controller)
		if evolved_controller.has_method("sync_upgrades"):
			evolved_controller.sync_upgrades(current_upgrades)
	elif ability_upgrade is Ability:
		var ability = ability_upgrade as Ability
		abilities.add_child(ability.ability_controller_scene.instantiate())
	elif ability_upgrade.id == "player_speed":
		velocity_component.max_speed = base_speed + (base_speed * current_upgrades["player_speed"]["quantity"] * .1)
	elif ability_upgrade.id == "max_health":
		health_component.increase_max_health(2.0, true)
		

func on_arena_difficulty_increased(difficulty: int):
	var health_regeneration_quantity = MetaProgression.get_upgrade_count("health_regeneration")
	if health_regeneration_quantity > 0:
		var is_thirty_second_interval = (difficulty % 6) == 0
		if is_thirty_second_interval:
			health_component.heal(health_regeneration_quantity)
