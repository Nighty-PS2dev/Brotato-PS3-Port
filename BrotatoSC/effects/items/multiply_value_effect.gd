tool
class_name MultiplyValueEffect
extends Effect

export(String) var tracking_text := ""
var tracking_key: int = Keys.empty_hash

static func get_id() -> String:
	return "multiply_value"


func _generate_hashes() -> void:
	._generate_hashes()
	tracking_key = Keys.generate_hash(tracking_text) if tracking_text != "" else Keys.empty_hash


func apply(player_index: int) -> void:
	var effects = RunData.get_player_effects(player_index)
	var value_before = effects[key_hash]
	effects[key_hash] *= value

	if tracking_key != Keys.empty_hash:
		RunData.add_tracked_value(player_index, tracking_key, abs(effects[key_hash] - value_before))

func unapply(player_index: int) -> void:
	var effects = RunData.get_player_effects(player_index)
	effects[key_hash] /= value

func get_args(_player_index: int) -> Array:
	return [tr(key.to_upper()), str(value)]


func get_args_tool() -> Array:
	return [key.to_upper(), str(value)]


func serialize() -> Dictionary:
	var serialized = .serialize()

	serialized.tracking_text = tracking_text

	return serialized


func deserialize_and_merge(serialized: Dictionary) -> void:
	.deserialize_and_merge(serialized)

	tracking_text = serialized.get("tracking_text", "")
	tracking_key = Keys.generate_hash(tracking_text) if tracking_text != "" else Keys.empty_hash
