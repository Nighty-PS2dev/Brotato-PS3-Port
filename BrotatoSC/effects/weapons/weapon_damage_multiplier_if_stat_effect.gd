tool
class_name WeaponDamageMultiplierIfStatEffect
extends NullEffect

export (String) var stat_name: = "knockback"
export (float) var damage_multiplier: = 2.0


static func get_id() -> String:
	return "weapon_damage_multiplier_if_stat"


func is_active(player_index: int) -> bool:
	return RunData.get_player_effect(Keys.generate_hash(stat_name), player_index) >= value


func get_args(_player_index: int) -> Array:
	return [tr(stat_name.to_upper()), str(value)]


func get_args_tool() -> Array:
	return [stat_name.to_upper(), str(value)]


func serialize() -> Dictionary:
	var serialized = .serialize()

	serialized.stat_name = stat_name
	serialized.damage_multiplier = damage_multiplier

	return serialized


func deserialize_and_merge(serialized: Dictionary) -> void :
	.deserialize_and_merge(serialized)

	stat_name = serialized.get("stat_name", "knockback")
	damage_multiplier = serialized.get("damage_multiplier", 2.0)
