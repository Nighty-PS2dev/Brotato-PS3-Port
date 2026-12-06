tool
class_name DeflectProjectilesEffect
extends NullEffect

export (Resource) var weapon_stats


static func get_id() -> String:
	return "weapon_deflect_projectiles"


func get_args(player_index: int) -> Array:
	var current_stats = WeaponService.init_ranged_stats(weapon_stats, player_index, true)
	var scaling_text = WeaponService.get_scaling_stats_icon_text(weapon_stats.scaling_stats)
	return [str(current_stats.damage), scaling_text]


func get_args_tool() -> Array:
	var scaling_keys: = []
	for scaling_stat in weapon_stats.scaling_stats:
		var stat = scaling_stat[0]
		if stat is int:
			stat = Keys.hash_to_string.get(stat, str(stat))
		scaling_keys.push_back(str(stat).to_upper())

	return [str(weapon_stats.damage), PoolStringArray(scaling_keys).join(" ")]


func serialize() -> Dictionary:
	var serialized = .serialize()

	if weapon_stats != null:
		serialized.weapon_stats = weapon_stats.serialize()

	return serialized


func deserialize_and_merge(serialized: Dictionary) -> void :
	.deserialize_and_merge(serialized)

	if serialized.has("weapon_stats"):
		var data = RangedWeaponStats.new()
		data.deserialize_and_merge(serialized.weapon_stats)
		weapon_stats = data
