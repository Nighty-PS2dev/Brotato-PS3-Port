tool
class_name SlowTimeWhenBelowHpEffect
extends Effect

export(float) var duration_secs := 5.0
export(int) var hp_threshold := 40


static func get_id() -> String:
	return "slow_time_when_below_hp"


func apply(player_index: int) -> void:
	if key_hash == Keys.empty_hash: return

	RunData.get_player_effects(player_index)[key_hash].push_back(to_array())


func unapply(player_index: int) -> void:
	if key_hash == Keys.empty_hash: return

	RunData.get_player_effects(player_index)[key_hash].erase(to_array())


func to_array() -> Array:
	return [value, duration_secs, hp_threshold]


func get_args(_player_index: int) -> Array:
	return [str(value), str(duration_secs), str(hp_threshold)]


func get_args_tool() -> Array:
	return [str(value), str(duration_secs), str(hp_threshold)]


func serialize() -> Dictionary:
	var serialized = .serialize()
	serialized.duration_secs = duration_secs
	serialized.hp_threshold = hp_threshold
	return serialized


func deserialize_and_merge(serialized: Dictionary) -> void:
	.deserialize_and_merge(serialized)
	duration_secs = serialized.duration_secs as float
	hp_threshold = serialized.hp_threshold as int
