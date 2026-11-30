class_name DestructibleCrate
extends Node2D

const VIAL_CLUSTER_COUNT: int = 3

@export var health_pickup_scene: PackedScene
@export var magnet_pickup_scene: PackedScene
@export var bomb_pickup_scene: PackedScene
@export var vial_scene: PackedScene
@export var treasure_chest_scene: PackedScene

@onready var health_component: HealthComponent = $HealthComponent

var drop_table: WeightedTable = WeightedTable.new()
var has_dropped: bool = false


func _ready() -> void:
	add_to_group("destructible")
	_build_drop_table()
	$HurtBoxComponent.hit.connect(on_hit)
	health_component.died.connect(on_died)


func _build_drop_table() -> void:
	drop_table = WeightedTable.new()
	if vial_scene != null:
		drop_table.add_item(&"vial_cluster", 35)
	if health_pickup_scene != null:
		drop_table.add_item(&"health", 30)
	if magnet_pickup_scene != null:
		drop_table.add_item(&"magnet", 15)
	if bomb_pickup_scene != null:
		drop_table.add_item(&"bomb", 12)
	if treasure_chest_scene != null:
		drop_table.add_item(&"chest", 8)


func on_hit() -> void:
	$HitAudioPlayerComponent.play_random()


func on_died() -> void:
	spawn_drop()


func spawn_drop(forced_drop: StringName = &"") -> Array[Node2D]:
	var spawned: Array[Node2D] = []
	if has_dropped:
		return spawned
	has_dropped = true

	var entities_layer := get_tree().get_first_node_in_group("entities_layer")
	if entities_layer == null:
		return spawned

	var choice: StringName = forced_drop
	if choice == &"":
		var picked = drop_table.pick_item()
		if picked == null:
			return spawned
		choice = picked as StringName

	match choice:
		&"vial_cluster":
			if vial_scene != null:
				for i in VIAL_CLUSTER_COUNT:
					var vial := vial_scene.instantiate() as Node2D
					entities_layer.add_child(vial)
					var angle: float = (float(i) / float(VIAL_CLUSTER_COUNT)) * TAU + randf_range(-0.3, 0.3)
					vial.global_position = global_position + (Vector2.RIGHT.rotated(angle) * randf_range(4.0, 10.0))
					spawned.append(vial)
		&"health":
			_spawn_single(health_pickup_scene, entities_layer, spawned)
		&"magnet":
			_spawn_single(magnet_pickup_scene, entities_layer, spawned)
		&"bomb":
			_spawn_single(bomb_pickup_scene, entities_layer, spawned)
		&"chest":
			_spawn_single(treasure_chest_scene, entities_layer, spawned)

	return spawned


func _spawn_single(scene: PackedScene, entities_layer: Node, spawned: Array[Node2D]) -> void:
	if scene == null:
		return
	var inst := scene.instantiate() as Node2D
	entities_layer.add_child(inst)
	inst.global_position = global_position
	spawned.append(inst)
