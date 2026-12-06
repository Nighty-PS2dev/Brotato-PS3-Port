tool
class_name FirePuddleOnHitEffect
extends NullEffect

export (Resource) var burning_data
export (Vector2) var puddle_scale: = Vector2(1.4, 1.4)
export (float) var puddle_lifetime: = 3.0


static func get_id() -> String:
	return "weapon_fire_puddle_on_hit"


func get_args(player_index: int) -> Array:
	var scaled: BurningData = WeaponService.init_burning_data(burning_data, player_index)
	var scaling_text: String = WeaponService.get_scaling_stats_icon_text(burning_data.scaling_stats)
	return [str(scaled.duration), str(scaled.damage), scaling_text, str(puddle_lifetime)]


func get_args_tool() -> Array:
	var scaling_text = get_scaling_stats_text_tool(burning_data.scaling_stats)
	return [str(burning_data.duration), str(burning_data.damage), scaling_text, str(puddle_lifetime)]


func _add_custom_args() -> void :
	var duration_as_neutral: = CustomArg.new()
	duration_as_neutral.arg_sign = Sign.NEUTRAL
	custom_args.append(duration_as_neutral)


func _remove_custom_args() -> void :
	custom_args.pop_back()


func serialize() -> Dictionary:
	var serialized = .serialize()

	serialized.puddle_scale = [puddle_scale.x, puddle_scale.y]
	serialized.puddle_lifetime = puddle_lifetime

	if burning_data != null:
		serialized.burning_data = burning_data.serialize()

	return serialized


func deserialize_and_merge(serialized: Dictionary) -> void :
	.deserialize_and_merge(serialized)

	if serialized.has("puddle_scale"):
		var size: Array = serialized.puddle_scale
		puddle_scale = Vector2(size[0], size[1])

	puddle_lifetime = serialized.get("puddle_lifetime", 3.0)

	if serialized.has("burning_data"):
		var data = BurningData.new()
		data.deserialize_and_merge(serialized.burning_data)
		burning_data = data
