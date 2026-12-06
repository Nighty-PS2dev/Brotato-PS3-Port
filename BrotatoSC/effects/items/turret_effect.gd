tool
class_name TurretEffect
extends StructureEffect

export (float) var shooting_animation_speed = 1.0
export (bool) var is_burning = false
export (bool) var is_spawning = false
var _init_stats_args_turret: = WeaponServiceInitStatsArgs.new()


static func get_id() -> String:
	return "turret"


func get_args(player_index: int) -> Array:
	if is_spawning:
		var spawn_cd = WeaponService.apply_structure_attack_speed_effects(stats.cooldown, player_index)
		return [str(stepify(spawn_cd / 60.0, 0.1))]

	_init_stats_args_turret.effects = effects
	var init_stats = WeaponService.init_structure_stats(stats, player_index, _init_stats_args_turret)

	if is_burning:
		var scaling_stats_text = WeaponService.get_scaling_stats_icon_text(init_stats.burning_data.scaling_stats)
		return [str(init_stats.burning_data.duration), str(init_stats.burning_data.damage), scaling_stats_text, tr(key.to_upper())]
	else:
		var scaling_stats_text = WeaponService.get_scaling_stats_icon_text(init_stats.scaling_stats)
		return [str(init_stats.damage), scaling_stats_text, str(init_stats.nb_projectiles), str(init_stats.bounce), tr(key.to_upper())] + get_percent_damage_args()

func get_args_tool() -> Array:
	if is_spawning:
		return [str(stepify(stats.cooldown / 60.0, 0.1))]

	var scaling_text = ""
	if is_burning:
		scaling_text = get_scaling_stats_text_tool(effects[0].burning_data.scaling_stats)
		return [str(effects[0].burning_data.duration), str(effects[0].burning_data.damage), scaling_text, tr(key.to_upper())]
	else:
		scaling_text = get_scaling_stats_text_tool(stats.scaling_stats)
		return [str(stats.damage), scaling_text, str(stats.nb_projectiles), str(stats.bounce), tr(key.to_upper())] + get_percent_damage_args()


func get_percent_damage_args() -> Array:
	for effect in effects:
		if effect is PercentDamageEffect:
			return [str(effect.value), str(effect.duration_secs), str(effect.max_stacks * effect.value)]

	return []

func serialize() -> Dictionary:
	var serialized = .serialize()

	serialized.shooting_animation_speed = shooting_animation_speed
	serialized.is_burning = is_burning
	serialized.is_spawning = is_spawning

	return serialized


func deserialize_and_merge(serialized: Dictionary) -> void :
	.deserialize_and_merge(serialized)

	shooting_animation_speed = serialized.shooting_animation_speed
	is_burning = serialized.is_burning
	is_spawning = serialized.is_spawning if "is_spawning" in serialized else false


func _add_custom_args() -> void :
	if is_burning:
		var duration_as_neutral: = CustomArg.new()
		duration_as_neutral.arg_sign = Sign.NEUTRAL
		custom_args.append(duration_as_neutral)

func _remove_custom_args() -> void :
	if is_burning:
		custom_args.pop_back()
