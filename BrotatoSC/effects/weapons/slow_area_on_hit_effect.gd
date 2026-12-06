tool
class_name SlowAreaOnHitEffect
extends NullEffect

export (float) var duration: = 2.0
export (float) var radius: = 100.0


static func get_id() -> String:
	return "weapon_slow_area_on_hit"


func get_args(_player_index: int) -> Array:
	return [str(radius), str(value), str(duration)]


func get_args_tool() -> Array:
	return [str(radius), str(value), str(duration)]


func serialize() -> Dictionary:
	var serialized = .serialize()

	serialized.duration = duration
	serialized.radius = radius

	return serialized


func deserialize_and_merge(serialized: Dictionary) -> void :
	.deserialize_and_merge(serialized)

	duration = serialized.get("duration", 2.0)
	radius = serialized.get("radius", 100.0)
