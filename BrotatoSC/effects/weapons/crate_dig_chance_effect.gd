tool
class_name CrateDigChanceEffect
extends NullEffect


static func get_id() -> String:
	return "weapon_crate_dig_chance"


func get_dig_chance() -> float:
	return value / 10000.0


func get_args(_player_index: int) -> Array:
	return [str(value / 100.0)]


func get_args_tool() -> Array:
	return [str(value / 100.0)]
