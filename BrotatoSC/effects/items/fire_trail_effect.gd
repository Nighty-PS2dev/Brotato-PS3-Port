tool
class_name FireTrailEffect
extends Effect

export(Resource) var burning_data
export(Vector2) var puddle_scale := Vector2(0.8, 0.8)


static func get_id() -> String:
	return "fire_trail"


func apply(player_index: int) -> void:
	RunData.get_player_effect(key_hash, player_index).push_back(self)


func unapply(player_index: int) -> void:
	RunData.get_player_effect(key_hash, player_index).erase(self)


func get_args(player_index: int) -> Array:
	var scaled : BurningData = WeaponService.init_burning_data(burning_data, player_index)
	var scaling_text : String = WeaponService.get_scaling_stats_icon_text(burning_data.scaling_stats)
	return [str(scaled.damage), str(scaled.duration), scaling_text]


func get_args_tool() -> Array:
	var scaling_text = get_scaling_stats_text_tool(burning_data.scaling_stats)
	return [str(burning_data.damage), str(burning_data.duration), scaling_text]


func serialize() -> Dictionary:
	var serialized = .serialize()

	serialized.puddle_scale = [puddle_scale.x, puddle_scale.y]

	if burning_data != null:
		serialized.burning_data = burning_data.serialize()

	return serialized


func deserialize_and_merge(serialized: Dictionary) -> void:
	.deserialize_and_merge(serialized)

	if serialized.has("puddle_scale"):
		var size: Array = serialized.puddle_scale
		puddle_scale = Vector2(size[0], size[1])

	if serialized.has("burning_data"):
		var data = BurningData.new()
		data.deserialize_and_merge(serialized.burning_data)
		burning_data = data
