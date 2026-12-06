tool
class_name SpawnStructureEveryKilledEnemiesEffect
extends NullEffect

export (Resource) var structure_effect = null

var _init_stats_args: = WeaponServiceInitStatsArgs.new()


static func get_id() -> String:
	return "weapon_spawn_structure_every_killed_enemies"


func get_args(player_index: int) -> Array:
	if structure_effect == null:
		return ["0", "", str(value)]

	_init_stats_args.effects = structure_effect.effects
	var init_stats = WeaponService.init_structure_stats(structure_effect.stats, player_index, _init_stats_args)

	return [str(init_stats.damage), WeaponService.get_scaling_stats_icon_text(init_stats.scaling_stats), str(value)] + _get_structure_percent_damage_args()


func get_args_tool() -> Array:
	if structure_effect == null:
		return ["0", "", str(value)]

	var scaling_text = get_scaling_stats_text_tool(structure_effect.stats.scaling_stats)

	return [str(structure_effect.stats.damage), scaling_text, str(value)] + _get_structure_percent_damage_args()


func _get_structure_percent_damage_args() -> Array:
	if structure_effect is TurretEffect:
		return structure_effect.get_percent_damage_args()

	return []


func serialize() -> Dictionary:
	var serialized = .serialize()

	serialized.structure_effect = structure_effect.serialize() if structure_effect else null

	return serialized


func deserialize_and_merge(serialized: Dictionary) -> void :
	.deserialize_and_merge(serialized)

	var serialized_structure = serialized.get("structure_effect")

	if serialized_structure is String:
		structure_effect = load(serialized_structure)
	elif serialized_structure is Dictionary:
		for effect in ItemService.effects:
			if effect.get_id() == serialized_structure.effect_id:
				structure_effect = effect.new()
				structure_effect.deserialize_and_merge(serialized_structure)
				break
