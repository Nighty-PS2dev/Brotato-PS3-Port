class_name WeaponData
extends ItemParentData

enum Type { MELEE, RANGED }

export(String) var weapon_id = ""
onready var weapon_id_hash = Keys.empty_hash
export(Type) var type := Type.MELEE
export(Array, Resource) var sets
export(PackedScene) var scene = null
export(Resource) var stats = null
export(Resource) var upgrades_into

var previous_upgrade : WeaponData

var meca_power := 0
var meca_rank := 0
var dmg_dealt_last_wave := 0
var tracked_value := 0
var tracked_value_added_this_wave := 0

var stats_compare_to = null

var _init_stats_args_data := WeaponServiceInitStatsArgs.new()


func _generate_hashes() -> void:
	._generate_hashes()
	weapon_id_hash = Keys.generate_hash(weapon_id)


func get_category() -> int:
	return Category.WEAPON



func get_weapon_id_hash():
	if weapon_id_hash == null:
		weapon_id_hash = Keys.generate_hash(weapon_id)
	return weapon_id_hash

func duplicate(subresources := false) -> Resource:
	var duplication = .duplicate(subresources)
	duplication.weapon_id_hash = weapon_id_hash
	duplication.meca_power = meca_power
	duplication.meca_rank = meca_rank
	return duplication

func get_weapon_stats_text(player_index: int, hide_if_non_unlock_in_codex : bool = false) -> String:
	if _is_locked_in_codex() and hide_if_non_unlock_in_codex : return ""
	var current_stats = get_current_stats(player_index)
	_set_displayed_damage_range(current_stats, player_index)

	if stats_compare_to != null:
		var compared_stats = stats_compare_to.get_current_stats(player_index)
		var text: String = current_stats.get_text(compared_stats, player_index, effects)
		var scaling_text: String = WeaponService.get_scaling_stats_icon_text(current_stats.scaling_stats)
		var compared_scaling_text: String = WeaponService.get_scaling_stats_icon_text(current_stats.scaling_stats, compared_stats.scaling_stats)
		return text.replace(scaling_text, compared_scaling_text)

	return current_stats.get_text(stats, player_index, effects)


func get_current_stats(player_index: int) -> WeaponStats:
	_init_stats_args_data.sets = sets
	_init_stats_args_data.effects = effects

	if type == Type.MELEE:
		return WeaponService.init_melee_stats(stats, player_index, _init_stats_args_data)

	return WeaponService.init_ranged_stats(stats, player_index, false, _init_stats_args_data)


func _set_displayed_damage_range(current_stats: WeaponStats, player_index: int) -> void:
	if type != Type.RANGED:
		return

	for effect in effects:
		if effect is CarbonBowStatEffect and effect.hides_damage_scaling:
			current_stats.displayed_damage_range = effect.get_damage_range(stats, player_index, _init_stats_args_data)
			return


func get_effects_text(player_index: int, with_tracking_text: bool = true) -> String:
	var text = .get_effects_text(player_index)

	if with_tracking_text and tracking_text != "":
		text += _get_tracking_text(player_index)

	return text

func _get_tracking_text(player_index: int) -> String:
	return "\n[color=#" + Utils.SECONDARY_FONT_COLOR.to_html() + "]" + Text.text(tracking_text.to_upper(), [str(tracked_value)]) + "[/color]"

func on_tracked_value_updated(value := 1) -> void:
	tracked_value += value
	tracked_value_added_this_wave += value

func on_tracked_value_set(value := 1) -> void:
	tracked_value = value
	tracked_value_added_this_wave = value


func get_name_text() -> String:
	var tier_number = ItemService.get_tier_number(tier)
	return tr(name) + (" " + tier_number if tier_number != "" else "")


func _is_locked_in_codex() -> bool:
	return ._is_locked_in_codex()


func _is_silhouette_in_codex() -> bool:
	var bought : int = _get_bought_times()
	if bought >= 1 : return false

	var prev_weapon : WeaponData = self
	while is_instance_valid(prev_weapon.previous_upgrade) :
		bought += prev_weapon.previous_upgrade._get_bought_times()
		prev_weapon = prev_weapon.previous_upgrade
	if bought >= 1 : return false

	var next_weapon : WeaponData = self
	while is_instance_valid(next_weapon.upgrades_into) :
		bought += next_weapon.upgrades_into._get_bought_times()
		next_weapon = next_weapon.upgrades_into
	if bought >= 1 : return false

	return true


func serialize() -> Dictionary:

	var serialized = .serialize()

	serialized.weapon_id = weapon_id
	serialized.type = str(type)
	serialized.stats = stats.serialize()
	serialized.meca_power = str(meca_power)
	serialized.meca_rank = str(meca_rank)
	serialized.dmg_dealt_last_wave = str(dmg_dealt_last_wave)
	serialized.tracked_value = str(tracked_value)
	serialized.tracked_value_added_this_wave = str(tracked_value_added_this_wave)

	var serialized_sets = []

	for set in sets:
		serialized_sets.push_back(set.serialize())

	serialized.sets = serialized_sets

	return serialized


func deserialize_and_merge(serialized: Dictionary) -> void:
	.deserialize_and_merge(serialized)

	weapon_id = serialized.weapon_id
	weapon_id_hash = Keys.generate_hash(weapon_id)
	type = serialized.type as int
	meca_power = serialized.meca_power as int if "meca_power" in serialized else 0
	meca_rank = serialized.meca_rank as int if "meca_rank" in serialized else 0
	dmg_dealt_last_wave = serialized.dmg_dealt_last_wave as int
	tracked_value = serialized.tracked_value as int
	tracked_value_added_this_wave = serialized.tracked_value_added_this_wave as int if "tracked_value_added_this_wave" in serialized else 0

	var deserialized_sets = []

	for serialized_set in serialized.sets:
		var set = ItemService.get_element_safe(ItemService.sets, serialized_set.my_id)
		if set != null:
			set = set.duplicate()
			set.deserialize_and_merge(serialized_set)
			deserialized_sets.push_back(set)

	sets = deserialized_sets

	stats = serialized.stats
	var deserialized_stats = WeaponStats.new()

	if serialized.stats.type == "ranged":
		deserialized_stats = RangedWeaponStats.new()
	elif serialized.stats.type == "melee":
		deserialized_stats = MeleeWeaponStats.new()

	deserialized_stats.deserialize_and_merge(serialized.stats)
	stats = deserialized_stats
