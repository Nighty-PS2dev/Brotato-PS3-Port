tool
class_name SpinesOnHitEffect
extends ProjectileEffect


export (float) var chance = 0.33

export (Array, Resource) var projectile_effects


static func get_id() -> String:
	return "spines_on_hit"


func apply(player_index: int) -> void :
	RunData.get_player_effect(key_hash, player_index).push_back(self)


func unapply(player_index: int) -> void :
	RunData.get_player_effect(key_hash, player_index).erase(self)


func get_args(player_index: int) -> Array:
	var current_stats = WeaponService.init_ranged_stats(weapon_stats, player_index, true)
	var scaling_text = WeaponService.get_scaling_stats_icon_text(weapon_stats.scaling_stats)
	return [str(chance * 100), str(value), str(current_stats.damage), scaling_text]


func get_args_tool() -> Array:
	var scaling_text = get_scaling_stats_text_tool(weapon_stats.scaling_stats)
	return [str(chance * 100), str(value), str(weapon_stats.damage), scaling_text]


func serialize() -> Dictionary:
	var serialized = .serialize()

	serialized.chance = chance
	serialized.projectile_effects = []
	for effect in projectile_effects:
		serialized.projectile_effects.push_back(effect.serialize())

	return serialized


func deserialize_and_merge(serialized: Dictionary) -> void :
	.deserialize_and_merge(serialized)

	chance = serialized.chance

	projectile_effects = []
	for serialized_effect in serialized.get("projectile_effects", []):
		for effect in ItemService.effects:
			if effect.get_id() == serialized_effect.effect_id:
				var instance = effect.new()
				instance.deserialize_and_merge(serialized_effect)
				projectile_effects.push_back(instance)
				break
