tool
class_name DelayedExplodingEffect
extends ExplodingEffect

export (float) var fuse_duration: = 0.75


static func get_id() -> String:
	return "weapon_delayed_exploding"


func get_args(player_index: int) -> Array:
	return [str(fuse_duration), str(get_explosion_size_percent(player_index))]


func get_args_tool() -> Array:
	return [str(fuse_duration), str(int(round(scale * 100.0)))]


func get_explosion_size_percent(player_index: int) -> int:
	if player_index < 0:
		return int(round(scale * 100.0))

	var size_bonus: float = Utils.get_stat(Keys.explosion_size_hash, player_index) / 100.0

	return int(round(max(0.1, scale * (1.0 + size_bonus)) * 100.0))


func serialize() -> Dictionary:
	var serialized = .serialize()

	serialized.fuse_duration = fuse_duration

	return serialized


func deserialize_and_merge(serialized: Dictionary) -> void :
	.deserialize_and_merge(serialized)

	fuse_duration = serialized.get("fuse_duration", 0.75)
