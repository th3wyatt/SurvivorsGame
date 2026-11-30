extends CharacterBody2D

@export var arena_time_manager: Node

@onready var damager_interval_timer = $DamageIntervalTimer
@onready var health_component = $HealthComponent
@onready var player_stats_component: PlayerStatsComponent = $PlayerStatsComponent
@onready var health_bar = $HealthBar
@onready var abilities = $Abilities
@onready var animation_player = $AnimationPlayer
@onready var visuals = $Visuals
@onready var velocity_component = $VelocityComponent
@onready var pickup_collision_shape: CollisionShape2D = $PickupArea2D/CollisionShape2D

var number_colliding_bodies = 0
var base_speed = 0
var base_pickup_radius: float = 32.0

func _ready():
	if arena_time_manager != null:
		arena_time_manager.arena_difficulty_increased.connect(on_arena_difficulty_increased)
	base_speed = velocity_component.max_speed
	if pickup_collision_shape.shape is CircleShape2D:
		pickup_collision_shape.shape = pickup_collision_shape.shape.duplicate()
		base_pickup_radius = (pickup_collision_shape.shape as CircleShape2D).radius
	player_stats_component.stats_changed.connect(update_pickup_radius)
	$CollisionArea2D.body_entered.connect(on_body_entered)
	$CollisionArea2D.body_exited.connect(on_body_exited)
	$CollisionArea2D.area_entered.connect(on_collision_area_entered)
	damager_interval_timer.timeout.connect(on_damage_interval_timer_timeout)
	health_component.health_decreased.connect(on_health_decreased)
	health_component.health_changed.connect(on_health_changed)
	GameEvents.ability_upgrade_added.connect(on_ability_upgrade_added)
	update_pickup_radius()
	update_health_display()

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	var movement_vector = get_movement_vector()
	var direction = movement_vector.normalized()
	velocity_component.accelerate_in_direction(direction)
	velocity_component.move(self)
	
	if movement_vector.x != 0 || movement_vector.y !=0:
		animation_player.play("walk")
	else:
		animation_player.play("RESET")
		
	var move_sign = sign(movement_vector.x)
	if move_sign != 0:
		visuals.scale = Vector2(move_sign, 1)

func get_movement_vector():
	var x_movement = Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
	var y_movement = Input.get_action_strength("move_down") - Input.get_action_strength("move_up")
	return Vector2(x_movement, y_movement)


func check_deal_damage():
	if number_colliding_bodies == 0 || !damager_interval_timer.is_stopped():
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
	var projectile := other_area as EnemyProjectile
	if damager_interval_timer.is_stopped():
		var damage_amount: float = player_stats_component.calculate_damage_taken(projectile.damage)
		health_component.damage(damage_amount)
		damager_interval_timer.start()
	projectile.on_hit_player()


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
