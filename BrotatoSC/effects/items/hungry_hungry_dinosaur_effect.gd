tool
class_name HungryHungryDinosaurEffect
extends PetEffect

export (Resource) var weapon_stats
export (int) var bonus_damage_per_fruit = 1

var fruits_eaten: = 0
var damage_dealt: = 0

static func get_id() -> String:
	return "hungry_hungry_dinosaur"

func apply(player_index: int) -> void :
	if scene == null:
		return

	var own_copy = get_script().new()
	own_copy.deserialize_and_merge(serialize())
	own_copy.fruits_eaten = 0
	own_copy.damage_dealt = 0
	RunData.get_player_effect(Keys.stat_pets_hash, player_index).push_back(own_copy)

func get_args(player_index: int) -> Array:
	var args: = WeaponServiceInitStatsArgs.new()
	var current_weapon_stats = WeaponService.init_melee_pet_stats(weapon_stats, player_index, args)
	var scaling_stats_text = WeaponService.get_scaling_stats_icon_text(current_weapon_stats.scaling_stats)

	return [str(current_weapon_stats.damage), 
	scaling_stats_text, 
	str(bonus_damage_per_fruit)]

func get_args_tool() -> Array:
	var scaling_text = get_scaling_stats_text_tool(weapon_stats.scaling_stats)

	return [str(weapon_stats.damage), 
	scaling_text, 
	str(bonus_damage_per_fruit)]

func serialize() -> Dictionary:
	var serialized = .serialize()

	serialized.weapon_stats = weapon_stats.serialize()
	serialized.fruits_eaten = fruits_eaten
	serialized.damage_dealt = damage_dealt

	return serialized

func deserialize_and_merge(serialized: Dictionary) -> void :
	.deserialize_and_merge(serialized)

	var stats = MeleeWeaponStats.new()
	stats.deserialize_and_merge(serialized.weapon_stats)
	weapon_stats = stats

	fruits_eaten = serialized.get("fruits_eaten", 0) as int
	damage_dealt = serialized.get("damage_dealt", 0) as int
