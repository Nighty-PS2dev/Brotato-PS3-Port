tool
class_name CarbonBowStatEffect
extends NullEffect

export (String) var stat_name: = ""
export (float) var duration: = 0.0
export (Resource) var burning_data = null
export (Resource) var structure_effect = null
export (Texture) var scaling_icon = null
export (bool) var hides_damage_scaling: = false

const SCALING_STAT_NAMES: = ["stat_melee_damage", "stat_ranged_damage", "stat_elemental_damage", "stat_engineering"]


static func get_id() -> String:
	return "weapon_carbon_bow_stat"


func get_icon(player_index: int) -> Texture:
	if stat_name != "":
		return ItemService.get_stat_small_icon(Keys.generate_hash(stat_name))

	if scaling_icon != null:
		return scaling_icon

	return .get_icon(player_index)


func get_args(player_index: int) -> Array:
	if burning_data != null:
		var current_burning_data: BurningData = WeaponService.init_burning_data(burning_data, player_index)
		var scaling_stats: String = WeaponService.get_scaling_stats_icon_text(burning_data.scaling_stats)
		return [str(current_burning_data.duration), str(current_burning_data.damage), scaling_stats]

	if structure_effect != null and structure_effect.stats != null:
		var init_stats_args: = WeaponServiceInitStatsArgs.new()
		init_stats_args.effects = structure_effect.effects
		var structure_stats = WeaponService.init_structure_stats(structure_effect.stats, player_index, init_stats_args)
		return [str(value), str(structure_stats.damage), WeaponService.get_scaling_stats_icon_text(structure_effect.stats.scaling_stats)]

	return [str(value), str(duration)]


func get_damage_range(weapon_stats: Resource, player_index: int, args: WeaponServiceInitStatsArgs) -> Array:
	var stat_names: = []

	for stat_name in SCALING_STAT_NAMES:
		if Utils.get_stat(Keys.generate_hash(stat_name), player_index) > 0:
			stat_names.push_back(stat_name)

	if stat_names.empty():
		stat_names = SCALING_STAT_NAMES

	var coefficient: float = weapon_stats.scaling_stats[0][1] if not weapon_stats.scaling_stats.empty() else 1.0
	var damages: = []

	for stat_name in stat_names:
		var variant_stats = weapon_stats.duplicate()
		variant_stats.scaling_stats = [[stat_name, coefficient]]
		damages.push_back(WeaponService.init_ranged_stats(variant_stats, player_index, false, args).damage)

	return [damages.min(), damages.max()]


func get_args_tool() -> Array:
	if burning_data != null:
		return [str(burning_data.duration), str(burning_data.damage), get_scaling_stats_text_tool(burning_data.scaling_stats)]

	if structure_effect != null and structure_effect.stats != null:
		return [str(value), str(structure_effect.stats.damage), get_scaling_stats_text_tool(structure_effect.stats.scaling_stats)]

	return [str(value), str(duration)]


func _add_custom_args() -> void :
	if burning_data == null:
		return

	var duration_as_neutral: = CustomArg.new()
	duration_as_neutral.arg_sign = Sign.NEUTRAL
	custom_args.append(duration_as_neutral)


func _remove_custom_args() -> void :
	if burning_data != null:
		custom_args.pop_back()


func get_damage_scaling_icon_text(p_scaling_stats: Array) -> String:
	if scaling_icon == null:
		return WeaponService.get_scaling_stats_icon_text(p_scaling_stats)

	var w = 15 * ProgressData.settings.font_size
	var scaling: float = p_scaling_stats[0][1] if not p_scaling_stats.empty() else 1.0
	var scaling_text = "[color=white]+%s%%[/color]" % str(round(scaling * 100.0))
	return "%s[img=%sx%s]%s[/img]" % [scaling_text, w, w, scaling_icon.resource_path]


func serialize() -> Dictionary:
	var serialized = .serialize()

	serialized.stat_name = stat_name
	serialized.duration = duration
	serialized.hides_damage_scaling = hides_damage_scaling

	if burning_data != null:
		serialized.burning_data = burning_data.serialize()

	if structure_effect != null:
		serialized.structure_effect = structure_effect.serialize()

	if scaling_icon != null:
		serialized.scaling_icon = scaling_icon.resource_path

	return serialized


func deserialize_and_merge(serialized: Dictionary) -> void :
	.deserialize_and_merge(serialized)

	stat_name = serialized.get("stat_name", "")
	duration = serialized.get("duration", 0.0)
	hides_damage_scaling = serialized.get("hides_damage_scaling", false)

	if serialized.has("burning_data"):
		var data = BurningData.new()
		data.deserialize_and_merge(serialized.burning_data)
		burning_data = data

	var serialized_structure = serialized.get("structure_effect")

	if serialized_structure is Dictionary:
		for effect in ItemService.effects:
			if effect.get_id() == serialized_structure.effect_id:
				structure_effect = effect.new()
				structure_effect.deserialize_and_merge(serialized_structure)
				break

	if serialized.has("scaling_icon"):
		scaling_icon = load(serialized.scaling_icon)
