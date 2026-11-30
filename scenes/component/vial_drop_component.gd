extends Node

@export_range(0, 1) var drop_percent: float = .5
@export var health_component: HealthComponent
@export var vial_scene:PackedScene

func _ready():
	health_component.died.connect(on_died)


const META_XP_MULT_PER_RANK: float = 0.08
const MAX_META_XP_RANKS: int = 5
const MAX_NORMAL_DROP_CHANCE: float = 0.95


func get_adjusted_drop_percent() -> float:
	var adjusted_drop_percent: float = drop_percent
	var experience_gain_upgrade_count: int = mini(int(MetaProgression.get_upgrade_count("experience_gain")), MAX_META_XP_RANKS)
	if experience_gain_upgrade_count > 0:
		adjusted_drop_percent *= (1.0 + (META_XP_MULT_PER_RANK * float(experience_gain_upgrade_count)))
	if drop_percent < 1.0:
		adjusted_drop_percent = minf(adjusted_drop_percent, MAX_NORMAL_DROP_CHANCE)
	return adjusted_drop_percent


func on_died():
	var adjusted_drop_percent: float = get_adjusted_drop_percent()
	
	if vial_scene == null:
		return
	
	if not owner is Node2D:
		return

	var guaranteed_drops: int = int(floor(adjusted_drop_percent))
	var remainder_chance: float = adjusted_drop_percent - float(guaranteed_drops)
	var total_drops: int = guaranteed_drops + (1 if randf() <= remainder_chance else 0)
	if total_drops <= 0:
		return
		
	var spawn_position: Vector2 = (owner as Node2D).global_position
	var entities_layer = get_tree().get_first_node_in_group("entities_layer")
	if entities_layer == null:
		return

	for i in total_drops:
		var vial_instance = vial_scene.instantiate() as Node2D
		entities_layer.add_child(vial_instance)
		var scatter_offset: Vector2 = Vector2.ZERO if total_drops == 1 else Vector2.RIGHT.rotated(randf_range(0.0, TAU)) * randf_range(2.0, 10.0)
		vial_instance.global_position = spawn_position + scatter_offset
