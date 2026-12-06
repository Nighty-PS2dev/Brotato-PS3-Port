tool
class_name ProjectileEffect
extends Effect

export(Resource) var weapon_stats
export(bool) var auto_target_enemy = false
export(int) var cooldown = -1


static func get_id() -> String:
	return "projectile"


func apply(player_index: int) -> void:
	var effect: Array = RunData.get_player_effect(key_hash, player_index)
	if effect.empty():
		effect.append_array([value, weapon_stats.duplicate(), auto_target_enemy, cooldown])
	else:
		var existing_proj_count = effect[0]
		var total_proj_count = existing_proj_count + value
		effect[0] = total_proj_count
		effect[1].scaling_stats = _merge_scaling_stats(existing_proj_count, effect[1].scaling_stats)


func unapply(player_index: int) -> void:
	var effect: Array = RunData.get_player_effect(key_hash, player_index)
	assert(not effect.empty(), "Can't unapply non existing effect")

	var existing_proj_count = effect[0]
	var total_proj_count = existing_proj_count - value
	effect[0] = total_proj_count
	effect[1].scaling_stats = _merge_scaling_stats(existing_proj_count, effect[1].scaling_stats, true)


func _merge_scaling_stats(existing_proj_count: int, existing_scaling: Array, subtract := false) -> Array:

	var duplicated_scaling = existing_scaling.duplicate(true)
	var new_proj_count = existing_proj_count - value if subtract else existing_proj_count + value
	for scaling_stat in weapon_stats.scaling_stats:
		var found = false
		for existing_scaling_stat in duplicated_scaling:
			if scaling_stat[0] == existing_scaling_stat[0]:
				found = true
				if existing_proj_count <= 0 or new_proj_count <= 0:
					existing_scaling_stat[1] = scaling_stat[1]
				elif subtract:
					existing_scaling_stat[1] = (existing_scaling_stat[1] * existing_proj_count - scaling_stat[1] * value) / new_proj_count
				else:
					existing_scaling_stat[1] = (existing_scaling_stat[1] * existing_proj_count + scaling_stat[1] * value) / new_proj_count
				break

		if not found:
			duplicated_scaling.append(scaling_stat)

	return duplicated_scaling


func get_args(player_index: int) -> Array:
	var current_stats = WeaponService.init_ranged_stats(weapon_stats, player_index, true)
	var scaling_text = WeaponService.get_scaling_stats_icon_text(weapon_stats.scaling_stats)
	return [str(value), str(current_stats.damage), str(current_stats.bounce + 1), scaling_text, str(cooldown)]

func get_args_tool() -> Array:
	var scaling_text = get_scaling_stats_text_tool(weapon_stats.scaling_stats)
	return [str(value), str(weapon_stats.damage), str(weapon_stats.bounce + 1), scaling_text, str(cooldown)]

func serialize() -> Dictionary:
	var serialized = .serialize()

	if weapon_stats != null:
		serialized.weapon_stats = weapon_stats.serialize()

	serialized.auto_target_enemy = auto_target_enemy
	serialized.cooldown = cooldown

	return serialized


func deserialize_and_merge(serialized: Dictionary) -> void:
	.deserialize_and_merge(serialized)

	if serialized.has("weapon_stats"):
		var data = RangedWeaponStats.new()
		data.deserialize_and_merge(serialized.weapon_stats)
		weapon_stats = data

	auto_target_enemy = serialized.auto_target_enemy
	cooldown = serialized.cooldown
