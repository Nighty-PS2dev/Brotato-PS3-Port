class_name DLC2Data
extends DLCData

export (float, 0.0, 1.0, 0.01) var base_item_meca_chance: = 0.03
export (float, 0.0, 1.0, 0.01) var max_meca_item_chance = 0.01
export (float) var meca_item_chance_scale: = 100.0

export (int, 0, 100) var item_base_percent_modifier: = 10.0
export (int, 0, 100) var item_random_percent_modifier: = 5.0
export (int, 0, 100) var item_percent_modifier_increase_each_wave: = 1.0

export (int) var dismantle_base_price: = 11

export (float, 0.0, 0.05, 0.0005) var evolution_fruit_base_chance: = 0.02
export (Resource) var meca_fruit
export (Resource) var mutant_fruit
export (Resource) var mutation_fruit
export (Resource) var meca_parts_consumable
export (Resource) var tumor
export (float, 0.0, 0.2, 0.001) var mutation_fruit_chance: = 0.02
export (float, 0.0, 0.2, 0.001) var meca_parts_chance: = 0.02
export (int, 1, 200) var mutation_fruit_pity_scale: = 20
export (float, 0.0, 0.2, 0.001) var mutation_fruit_chance_decrease: = 0.01
export (int, 1, 100) var mutation_fruit_chance_decrease_every_x_waves: = 10
export (float, 0.0, 0.2, 0.001) var mutation_fruit_min_chance: = 0.01
export (int, 0, 20) var mutation_fruit_min_items: = 3
export (float, 0.0, 5.0, 0.05) var evolution_drop_diminishing: = 0.5

const NIGHTMARE_MIN_DIFFICULTY: = 5
const MAX_JELLYSHIELD_COUNT: = 3
const MAX_USEFUL_CHANCE: = 100
const MECA_STAT_MAX_RANK: = 8
const TUMOR_MUTATION_COUNT_TEXT_KEY: = "EFFECT_TUMOR_MUTATION_COUNT"
const STORAGE_METHOD_REPLACE: = 2
const MUTATION_SCALE_BASE: = 0.1
const MUTATION_SCALE_MAX_EVOLUTION: = 130.0
const MUTATION_SCALE_EXPONENT: = 0.5
const MUTATION_ENTITY_MIN_SCALE: = 0.7
const DAMAGE_PER_EVOLUTION_COUNT: = 0.03
const CRIT_DAMAGE_PER_EVOLUTION_COUNT: = 0.02
const DEFAULT_PROJECTILE_DMG_REDUCTION: = 0.5
var mutation_copy_blacklist: Array = [
	Keys.duplicate_item_hash, 
	Keys.item_hourglass_hash, 
	Keys.items_price_hash, 
	Keys.weapons_price_hash, 
	Keys.reroll_price_hash, 
	Keys.consumable_heal_over_time_hash, 
	Keys.increase_tier_on_reroll_hash, 
	Keys.extra_enemies_next_wave_hash, 
	Keys.stats_next_wave_hash, 
	Keys.hp_cap_hash, 
	Keys.dodge_cap_hash, 
	Keys.mutation_fruit_chance_hash, 
	Keys.item_lifeform_scanner_hash, 
	Keys.starting_item_hash, 
	Keys.starting_weapon_hash, 
	Keys.cursed_starting_item_hash, 
	Keys.cursed_starting_weapon_hash, 
	Keys.next_level_xp_needed_hash, 
	Keys.minimum_weapons_in_shop_hash, 
	Keys.dmg_when_heal_hash, 
	Keys.guaranteed_shop_items_hash, 
	Keys.weapon_slot_upgrades_hash, 
	Keys.stronger_loot_aliens_on_kill_hash, 
	Keys.stronger_elites_on_kill_hash, 
	Keys.item_steals_hash, 
	Keys.specific_items_price_hash, 
	Keys.fire_explosion_hash, 
	Keys.time_shift_on_hit_hash, 
	Keys.mutant_only_hash, 
	Keys.effect_mutate_end_of_wave_hash, 
	Keys.effect_no_weapon_in_shop_hash, 
	Keys.upgrade_random_weapon_hash, 
	Keys.extra_starting_weapon_choices_hash, 
	Keys.effect_mixing_up_wave_hash, 
	Keys.burn_weapon_hash, 
	Keys.weapon_set_bonus_hash, 
	Keys.effect_crate_give_weapon_hash
]

var mutation_boolean_keys: Array = [
	Keys.all_weapons_count_for_sets_hash, 
	Keys.burning_stacks_hash, 
	Keys.destroy_weapons_hash, 
	Keys.die_in_one_hit_hash, 
	Keys.disable_item_locking_hash, 
	Keys.dual_evolution_hash, 
	Keys.fog_of_war_permanent_hash, 
	Keys.group_structures_hash, 
	Keys.has_plastic_boots_hash, 
	Keys.hp_shop_hash, 
	Keys.knockback_aura_hash, 
	Keys.lock_current_weapons_hash, 
	Keys.materials_as_health_hash, 
	Keys.meca_only_hash, 
	Keys.mutant_only_hash, 
	Keys.more_horde_hash, 
	Keys.negative_knockback_hash, 
	Keys.no_cure_between_wave_hash, 
	Keys.no_fruit_attracted_end_of_wave_hash, 
	Keys.no_level_upgrades_hash, 
	Keys.no_duplicate_weapons_hash, 
	Keys.no_heal_hash, 
	Keys.no_melee_weapons_hash, 
	Keys.no_ranged_weapons_hash, 
	Keys.one_shot_trees_hash, 
	Keys.reload_when_pickup_gold_hash, 
	Keys.stat_beast_master_effect_hash, 
	Keys.stat_boosted_wanted_item_tag_hash, 
	Keys.stat_double_lifesteal_bonus_hash, 
	Keys.stat_has_lootworm_hash, 
	Keys.structures_can_crit_hash, 
	Keys.upgraded_baits_hash, 
	Keys.used_item_locking_hash
]

var mutation_saturating_chance_keys: Array = [
	Keys.chance_double_gold_hash, 
	Keys.curse_locked_items_hash, 
	Keys.enemy_fruit_drops_hash, 
	Keys.gold_on_crit_kill_hash, 
	Keys.heal_on_crit_kill_hash, 
	Keys.heal_on_kill_hash, 
	Keys.heal_on_mutant_kill_hash, 
	Keys.heal_when_pickup_gold_hash, 
	Keys.instant_gold_attracting_hash, 
	Keys.instant_meca_fruit_attracting_hash, 
	Keys.instant_mutant_fruit_attracting_hash, 
	Keys.mutate_into_better_tier_chance_hash, 
	Keys.mutate_item_on_equip_chance_hash
]

var mutation_saturating_chance_custom_keys: Array = [
	Keys.extra_item_in_crate_hash
]

var mutation_copy_blacklist_scenes: Array = [
	"res://entities/units/pet/dino_egg/dino_egg.tscn"
]

var mutation_remove_blacklist: Array = [
	Keys.stats_next_wave_hash, 
	Keys.hp_start_next_wave_hash, 
	Keys.extra_enemies_next_wave_hash, 
	Keys.max_melee_weapons_hash, 
	Keys.max_ranged_weapons_hash, 
	Keys.max_weapon_tier_hash, 
	Keys.weapon_slot_hash, 
	Keys.min_weapon_tier_hash, 
	Keys.extra_elite_next_wave_chance_hash
]

var mutation_remove_blacklist_by_item: Dictionary = {
	Keys.item_estys_couch_hash: [Keys.stat_speed_hash]
}

var mutation_marker_text_keys: Dictionary = {
	Keys.fossil_count_hash: "EFFECT_MUTATION_COUNTS_AS_FOSSIL"
}

var mutation_marker_plural_text_keys: Dictionary = {
	Keys.fossil_count_hash: "EFFECT_MUTATION_COUNTS_AS_FOSSILS"
}

var mutation_min_scale: Dictionary = {
	Keys.hp_regen_bonus_hash: 0.7, 
	Keys.gain_stat_for_equipped_item_with_stat_hash: 0.7, 
	Keys.gain_stat_for_killed_enemies_while_burning_hash: 0.7, 
	Keys.gain_stat_for_killed_enemies_in_zone_hash: 0.7, 
	Keys.consumable_stats_while_max_hash: 0.7, 
	Keys.convert_bonus_gold_hash: 0.7, 
	Keys.mutate_into_better_tier_chance_hash: 0.7, 
	Keys.mutate_item_on_equip_chance_hash: 0.7, 
	Keys.projectiles_on_death_hash: 0.7, 
	Keys.dig_sites_every_x_waves_hash: 0.7
}

var mutation_unscaled_keys: Array = [
	Keys.gain_stat_for_killed_enemies_while_burning_hash, 
	Keys.gain_stat_for_killed_enemies_in_zone_hash, 
	Keys.convert_bonus_gold_hash
]

var mutation_scaled_value2_keys: Array = [
	Keys.stats_on_fruit_hash, 
	Keys.gain_stats_on_reroll_hash
]

var mutation_cumulative_explosion_keys: Array = [
	Keys.explode_on_consumable_hash, 
	Keys.explode_on_death_hash, 
	Keys.explode_on_evolved_death_hash
]

var mutation_scaled_explosion_damage_keys: Array = [
	Keys.explode_on_hit_hash
]

var mutation_mergeable_replace_keys: Array = [
	Keys.gain_random_primary_stats_on_go_to_next_wave_hash
]

var _upgrade_value_cache: = {}

enum MecaStatCategory{DEFENSE, SUPPORT, DAMAGE, BUILD_DAMAGE}

var meca_stat_categories: Dictionary = {
	MecaStatCategory.DEFENSE: [
		Keys.stat_max_hp_hash, 
		Keys.stat_armor_hash, 
		Keys.stat_dodge_hash, 
		Keys.stat_hp_regeneration_hash, 
		Keys.stat_lifesteal_hash
	], 
	MecaStatCategory.SUPPORT: [
		Keys.stat_speed_hash, 
		Keys.stat_range_hash, 
		Keys.stat_luck_hash, 
		Keys.stat_harvesting_hash
	], 
	MecaStatCategory.DAMAGE: [
		Keys.stat_percent_damage_hash, 
		Keys.stat_attack_speed_hash, 
		Keys.stat_crit_chance_hash
	], 
	MecaStatCategory.BUILD_DAMAGE: [
		Keys.stat_melee_damage_hash, 
		Keys.stat_ranged_damage_hash, 
		Keys.stat_engineering_hash, 
		Keys.stat_elemental_damage_hash
	]
}


func get_dismantle_price(wave: int, player_index: int, with_price_effect: bool = true) -> int:
	var price: int = ItemService.get_value(wave, dismantle_base_price, player_index, true, true)
	var price_effect: float = RunData.get_player_effect(Keys.dismantle_price_hash, player_index) if with_price_effect else 0.0
	var price_factor: float = max(0.0, 1.0 + price_effect / 100.0)
	var recycling_gains: float = RunData.get_player_effect(Keys.recycling_gains_hash, player_index)
	var recycling_factor: float = max(0.0, 1.0 - recycling_gains / 100.0)

	return max(1, round(price * price_factor * recycling_factor)) as int


func get_meca_power(weapon: WeaponData) -> int:
	if weapon.meca_power > 0:
		return weapon.meca_power

	return ItemService.get_meca_parts(weapon)


func apply_meca_power(weapon: WeaponData, power: int) -> void :
	weapon.meca_power = power

	var base_weapon: WeaponData = ItemService.get_base_weapon(weapon.my_id_hash)
	var base_stats: WeaponStats = base_weapon.stats if base_weapon != null else weapon.stats

	weapon.stats = _boost_evolved_weapon_stats(base_stats, power)

	var base_effects: Array = base_weapon.effects if base_weapon != null else weapon.effects
	var new_effects: = []

	for i in weapon.effects.size():
		var effect = weapon.effects[i]
		var base_effect = effect

		if i < base_effects.size() and base_effects[i].get_script() == effect.get_script():
			base_effect = base_effects[i]

		new_effects.append(_boost_evolved_structure_effect(effect, base_effect, power))

	weapon.effects = new_effects


func get_meca_upgrade_cost(weapon: WeaponData) -> int:
	return weapon.meca_rank + 1


func get_dismantle_meca_parts(_item_data: ItemParentData) -> int:
	return 1


func get_weapon_meca_parts_value(weapon: WeaponData) -> int:
	return ItemService.get_meca_parts(weapon)


func set_meca_parts(item_data: ItemParentData, parts: int) -> void :
	for effect in item_data.effects:
		if effect.key_hash == Keys.empty_hash and effect.text_key == ItemService.MECA_PARTS_TEXT_KEY:
			effect.value = parts
			return


func refund_weapon_meca_parts(weapon: WeaponData, player_index: int) -> void :
	RunData.add_meca_parts(get_weapon_meca_parts_value(weapon), player_index)


func _build_upgrade_value_cache() -> void :
	for upgrade in ItemService.upgrades:
		if upgrade == null:
			continue

		if not _upgrade_value_cache.has(upgrade.tier):
			_upgrade_value_cache[upgrade.tier] = {}

		for effect in upgrade.effects:
			_upgrade_value_cache[upgrade.tier][effect.key_hash] = effect.value


func get_meca_stat_value(stat_hash: int, cost: int) -> float:
	if _upgrade_value_cache.empty():
		_build_upgrade_value_cache()

	var last_tier: = Tier.LEGENDARY
	var rank: int = clamp(cost, 1, MECA_STAT_MAX_RANK) as int
	var tier_position: float = float(rank - 1) * last_tier / (MECA_STAT_MAX_RANK - 1)
	var lower_tier: int = int(floor(tier_position))
	var upper_tier: int = min(lower_tier + 1, last_tier) as int
	var lower_value: = _get_upgrade_stat_value(stat_hash, lower_tier)
	var upper_value: = _get_upgrade_stat_value(stat_hash, upper_tier)

	return round(lerp(lower_value, upper_value, tier_position - lower_tier))


func _get_upgrade_stat_value(stat_hash: int, tier: int) -> float:
	for wanted_tier in [tier, 0]:
		var by_stat: Dictionary = _upgrade_value_cache.get(wanted_tier, {})

		if by_stat.has(stat_hash):
			return by_stat[stat_hash]

	return 0.0


func get_mutation_fruit_base_chance() -> float:
	var waves_after_last: int = RunData.current_wave - RunData.nb_of_waves

	if waves_after_last <= 0:
		return mutation_fruit_chance

	var decrease_steps: int = waves_after_last / mutation_fruit_chance_decrease_every_x_waves

	return max(min(mutation_fruit_min_chance, mutation_fruit_chance), mutation_fruit_chance - mutation_fruit_chance_decrease * decrease_steps)


func get_mutation_fruit_to_drop() -> ConsumableData:
	if mutation_fruit == null or not _has_enough_items_for_mutation_fruit():
		return null

	var chance_bonus: float = RunData.sum_all_player_effects(Keys.mutation_fruit_chance_hash) / 100.0
	var pity: float = 1.0 + float(RunData.mutation_fruit_misses) / mutation_fruit_pity_scale
	var chance: float = min(1.0, get_mutation_fruit_base_chance() * DebugService.evolution_consumables_drop_mult * pity * (1.0 + chance_bonus)) / _get_drop_diminishing(RunData.mutation_fruits_dropped_this_wave)

	if not Utils.get_chance_success(chance):
		RunData.mutation_fruit_misses += 1
		return null

	RunData.mutation_fruit_misses = 0
	RunData.mutation_fruits_dropped_this_wave += 1

	return mutation_fruit.duplicate() as ConsumableData


func get_meca_parts_to_drop() -> ConsumableData:
	if meca_parts_consumable == null:
		return null

	var pity: float = 1.0 + float(RunData.meca_parts_drop_misses) / mutation_fruit_pity_scale
	var chance: float = min(1.0, meca_parts_chance * DebugService.evolution_consumables_drop_mult * pity) / _get_drop_diminishing(RunData.meca_parts_dropped_this_wave)

	if not Utils.get_chance_success(chance):
		RunData.meca_parts_drop_misses += 1
		return null

	RunData.meca_parts_drop_misses = 0
	RunData.meca_parts_dropped_this_wave += 1

	return meca_parts_consumable.duplicate() as ConsumableData


func _get_drop_diminishing(dropped_this_wave: int) -> float:
	return 1.0 + evolution_drop_diminishing * dropped_this_wave


func _has_enough_items_for_mutation_fruit() -> bool:
	for player_index in RunData.get_player_count():
		var count: = 0

		for item in RunData.players_data[player_index].get_list_of_items_that_can_get_mutated():
			if not item is CharacterData:
				count += 1

		if count >= mutation_fruit_min_items:
			return true

	return false


func get_evolution_fruit_to_drop(player_index: int) -> ConsumableData:
	if player_index < 0 or player_index == RunData.DUMMY_PLAYER_INDEX:
		return null
	if not Utils.get_chance_success(evolution_fruit_base_chance * DebugService.evolution_consumables_drop_mult):
		return null

	var evolution: float = RunData.get_player_effect(Keys.stat_evolution_hash, player_index)
	var fruit: Resource = null

	var meca_banned: bool = meca_fruit != null and RunData.is_consumable_banned(meca_fruit, player_index)
	var mutant_banned: bool = mutant_fruit != null and RunData.is_consumable_banned(mutant_fruit, player_index)

	if meca_banned and mutant_banned:
		return null

	if meca_banned:
		fruit = mutant_fruit
	elif mutant_banned:
		fruit = meca_fruit
	elif RunData.is_meca_only(player_index):
		fruit = meca_fruit
	elif RunData.is_mutant_only(player_index):
		fruit = mutant_fruit
	elif RunData.is_dual_evolution(player_index):
		fruit = Utils.get_rand_element([meca_fruit, mutant_fruit])
	elif evolution > ItemService.EVOLUTION_CAMP_LOCK_THRESHOLD:
		fruit = meca_fruit
	elif evolution < - ItemService.EVOLUTION_CAMP_LOCK_THRESHOLD:
		fruit = mutant_fruit
	else:
		fruit = Utils.get_rand_element([meca_fruit, mutant_fruit])

	if fruit == null:
		return null

	return fruit.duplicate() as ConsumableData


func update_item_effects(item_data: ItemParentData, player_index: int) -> ItemParentData:
	if not item_data is WeaponData:
		return item_data

	var meca_chance = max(0, RunData.get_player_effect(Keys.stat_evolution_hash, player_index)) as int
	var drop_chance: float = Utils.get_evolution_factor(max(base_item_meca_chance * 100.0, meca_chance), max_meca_item_chance * 100.0, meca_item_chance_scale) / 100.0

	return meca_item(item_data, player_index) if Utils.get_chance_success(min(1.0, drop_chance)) else item_data

func meca_item(item_data: ItemParentData, player_index: int, do_not_add_effect: bool = false) -> ItemParentData:
	var is_remecanization: bool = item_data.is_meca
	var new_effects: = []
	var new_item_data = item_data.duplicate()

	var meca_rank: int = item_data.meca_rank if item_data is WeaponData else 0
	var cost: int = meca_rank + 1
	var meca_parts_increased: = false

	for effect in item_data.effects:
		var new_effect = effect.duplicate()

		if is_remecanization:
			if new_effect.key_hash == Keys.empty_hash and new_effect.text_key == ItemService.MECA_PARTS_TEXT_KEY:
				new_effect.value += cost
				meca_parts_increased = true

		new_effects.append(new_effect)

	if not is_remecanization:
		var meca_effect = Effect.new()
		meca_effect.key = "stat_evolution"
		meca_effect.key_hash = Keys.stat_evolution_hash
		meca_effect.value = 1.0
		new_effects.append(meca_effect)

	if not meca_parts_increased:
		var meca_parts_effect = Effect.new()
		meca_parts_effect.key = ""
		meca_parts_effect.key_hash = Keys.empty_hash
		meca_parts_effect.value = cost
		meca_parts_effect.text_key = ItemService.MECA_PARTS_TEXT_KEY
		new_effects.append(meca_parts_effect)

	if not do_not_add_effect:
		var stats = get_random_2_meca_stats(player_index, item_data)

		var effect_option_0 = EffectOption.new()
		effect_option_0.key = Keys.hash_to_string[stats[0]]
		effect_option_0.key_hash = stats[0]
		effect_option_0.value = get_meca_stat_value(stats[0], cost)
		new_effects.append(effect_option_0)

		var effect_option_1 = EffectOption.new()
		effect_option_1.key = Keys.hash_to_string[stats[1]]
		effect_option_1.key_hash = stats[1]
		effect_option_1.value = get_meca_stat_value(stats[1], cost)
		new_effects.append(effect_option_1)

	new_item_data.effects = new_effects
	new_item_data.is_meca = true

	if new_item_data is WeaponData:
		new_item_data.meca_rank = meca_rank + 1
		apply_meca_power(new_item_data, get_meca_power(item_data) + cost)

	return new_item_data

func _read_counter(effects: Array, text_key: String) -> int:
	for effect in effects:
		if effect.key_hash == Keys.empty_hash and effect.text_key == text_key:
			return int(effect.value)

	return 0


func get_random_2_meca_stats(player_index: int, item_data: ItemParentData = null) -> Array:
	var stats_by_category: = _get_allowed_meca_stats(player_index)
	var categories: Array = stats_by_category.keys()
	categories.shuffle()

	var result: = []

	for i in min(2, categories.size()):
		result.append(_pick_stat_in_category(categories[i], stats_by_category[categories[i]], player_index, item_data))

	if result.size() < 2:
		var remaining_stats: = []

		for category in categories:
			for stat_hash in stats_by_category[category]:
				if not result.has(stat_hash):
					remaining_stats.append(stat_hash)

		if not remaining_stats.empty():
			result.append(Utils.get_rand_element(remaining_stats))

	return result


func _get_allowed_meca_stats(player_index: int) -> Dictionary:
	var banned_stats: = []
	var character = RunData.get_player_character(player_index) if player_index >= 0 else null

	if character != null:
		for stat in character.banned_meca_stats:
			banned_stats.append(Keys.generate_hash(stat))

	if player_index >= 0:
		if Utils.get_stat(Keys.stat_dodge_hash, player_index) >= RunData.get_player_effect(Keys.dodge_cap_hash, player_index):
			banned_stats.append(Keys.stat_dodge_hash)

		if Utils.get_stat(Keys.stat_crit_chance_hash, player_index) >= min(RunData.get_player_effect(Keys.crit_chance_cap_hash, player_index), MAX_USEFUL_CHANCE):
			banned_stats.append(Keys.stat_crit_chance_hash)

	var allowed: = {}
	var nb_allowed_stats: = 0

	for category in meca_stat_categories:
		var stats: = []

		for stat_hash in meca_stat_categories[category]:
			if not banned_stats.has(stat_hash):
				stats.append(stat_hash)

		if not stats.empty():
			allowed[category] = stats
			nb_allowed_stats += stats.size()

	if nb_allowed_stats < 2:
		return meca_stat_categories.duplicate()

	return allowed


func _pick_stat_in_category(category: int, stats: Array, player_index: int, item_data: ItemParentData = null) -> int:
	if category != MecaStatCategory.BUILD_DAMAGE:
		return Utils.get_rand_element(stats)

	var best_value: float = - INF
	var best_stats: = []

	for stat_hash in stats:
		var value: float = Utils.get_stat(stat_hash, player_index)

		if value > best_value:
			best_value = value
			best_stats = [stat_hash]
		elif value == best_value:
			best_stats.append(stat_hash)

	if best_stats.size() > 1 and item_data is WeaponData:
		best_stats = _get_highest_scaling_stats(item_data, best_stats)

	return Utils.get_rand_element(best_stats)


func _get_highest_scaling_stats(weapon: WeaponData, stats: Array) -> Array:
	var best_scaling: = 0.0
	var best_stats: = []

	for stat_hash in stats:
		var scaling: = _get_weapon_scaling_value(weapon, stat_hash)

		if scaling > best_scaling:
			best_scaling = scaling
			best_stats = [stat_hash]
		elif scaling == best_scaling and scaling > 0.0:
			best_stats.append(stat_hash)

	return best_stats if not best_stats.empty() else stats


func _get_weapon_scaling_value(weapon: WeaponData, stat_hash: int) -> float:
	for scaling_stat in weapon.stats.scaling_stats:
		if scaling_stat[0] == stat_hash:
			return float(scaling_stat[1])

	return 0.0


var last_copied_effect: Effect = null


func mutant_item(item_data: ItemParentData, player_index: int) -> ItemParentData:
	last_copied_effect = null

	var removable_indexes: = _get_removable_negative_effect_indexes(item_data)
	var copy_candidates: = _get_copy_candidates(item_data, player_index)

	var can_remove: bool = not removable_indexes.empty()
	var can_copy: bool = not copy_candidates.empty()

	if can_remove and ( not can_copy or randf() < 0.5):
		var new_item_data = item_data.duplicate()
		var new_effects: = []

		for effect in item_data.effects:
			new_effects.append(effect.duplicate())

		var removed_index: int = Utils.get_rand_element(removable_indexes)
		new_item_data.mutation_removed_effects.append(new_effects[removed_index])
		new_effects.remove(removed_index)
		new_item_data.effects = new_effects
		new_item_data.is_mutant = true

		return new_item_data

	if can_copy:
		last_copied_effect = _copy_effect_from_candidates(copy_candidates, player_index)

	return null


func copy_effect_for_tumor(item_data: ItemParentData, player_index: int) -> Effect:
	var copy_candidates: = []

	for effect in item_data.effects:
		if can_effect_be_copied_by_mutation(effect, player_index):
			copy_candidates.append(effect)

	if copy_candidates.empty():
		return null

	return _copy_effect_from_candidates(copy_candidates, player_index)


func _copy_effect_from_candidates(copy_candidates: Array, player_index: int) -> Effect:
	var source_effect: Effect = Utils.get_rand_element(copy_candidates)
	var copied_effect = source_effect.duplicate()
	copied_effect.added_by_mutation = true
	copied_effect.mutation_source_hash = Keys.generate_hash(to_json(source_effect.serialize()))
	_scale_copied_effect(copied_effect, player_index)

	if mutation_marker_text_keys.has(copied_effect.key_hash):
		copied_effect.text_key = mutation_marker_text_keys[copied_effect.key_hash]

	return copied_effect


func add_mutation_to_tumor_effects(tumor_effects: Array) -> void :
	var counter_found: = false

	for effect in tumor_effects:
		if effect.key_hash == Keys.empty_hash and effect.text_key == TUMOR_MUTATION_COUNT_TEXT_KEY:
			effect.value += 1
			counter_found = true
			break

	if not counter_found:
		var counter_effect = Effect.new()
		counter_effect.key = ""
		counter_effect.key_hash = Keys.empty_hash
		counter_effect.text_key = TUMOR_MUTATION_COUNT_TEXT_KEY
		counter_effect.effect_sign = Sign.NEUTRAL
		counter_effect.value = 1
		tumor_effects.push_front(counter_effect)

	var evolution_effect = Effect.new()
	evolution_effect.key = "stat_evolution"
	evolution_effect.key_hash = Keys.stat_evolution_hash
	evolution_effect.value = - 1
	add_effect_to_tumor_effects(tumor_effects, evolution_effect)

func get_mutation_scale(player_index: int) -> float:
	if player_index < 0:
		return 1.0

	var evolution: float = abs(RunData.get_player_effect(Keys.stat_evolution_hash, player_index))
	var progress: float = min(evolution / MUTATION_SCALE_MAX_EVOLUTION, 1.0)

	return MUTATION_SCALE_BASE + (1.0 - MUTATION_SCALE_BASE) * pow(progress, MUTATION_SCALE_EXPONENT)


func _scale_copied_effect(effect: Effect, player_index: int) -> void :
	if mutation_unscaled_keys.has(effect.key_hash) or mutation_unscaled_keys.has(effect.custom_key_hash):
		return

	var scale: float = get_mutation_scale(player_index)

	if effect is BurnChanceEffect and effect.burning_data != null:
		effect.burning_data = effect.burning_data.duplicate()
		effect.burning_data.damage = int(ceil(effect.burning_data.damage * scale))
		return

	if effect.value == 0:
		return

	var scaled: int = int(ceil(abs(effect.value) * scale))
	effect.value = int(sign(effect.value)) * scaled

	if effect is ChanceStatDamageEffect:
		effect.chance = int(ceil(effect.chance * scale))
	elif effect is DoubleValueEffect and (mutation_scaled_value2_keys.has(effect.key_hash) or mutation_scaled_value2_keys.has(effect.custom_key_hash)):
		effect.value2 = int(ceil(effect.value2 * scale))
	elif effect is ItemExplodingEffect:
		effect.chance = max(1.0, ceil(stepify(effect.chance * scale * 100.0, 0.001))) / 100.0

		if mutation_scaled_explosion_damage_keys.has(effect.key_hash) and effect.stats != null:
			effect.stats = effect.stats.duplicate()
			effect.stats.damage = int(ceil(effect.stats.damage * scale))
	elif effect is FireTrailEffect and effect.burning_data != null:
		effect.burning_data = effect.burning_data.duplicate()
		effect.burning_data.damage = int(ceil(effect.burning_data.damage * scale))

		if effect is FirePuddleOnBurningDeathEffect:
			effect.chance = int(ceil(effect.chance * scale))


func can_effect_be_copied_by_mutation(effect: Effect, player_index: int = - 1) -> bool:
	if effect is BuilderTurretEffect or effect is BuilderTurretUpgradeEffect or effect is MultiplyValueEffect or effect is ConvertStatEffect:
		return false

	if effect.get_script() == NullEffect:
		return false

	var spawns_entity: bool = effect is StructureEffect or effect is PetEffect

	if spawns_entity and get_mutation_scale(player_index) < MUTATION_ENTITY_MIN_SCALE:
		return false

	if effect.key_hash == Keys.empty_hash and not spawns_entity:
		return false

	if spawns_entity and effect.scene != null and mutation_copy_blacklist_scenes.has(effect.scene.resource_path):
		return false

	if effect.text_key == "[EMPTY]" and not mutation_marker_text_keys.has(effect.key_hash):
		return false

	if effect.get_sign(effect.effect_sign, effect.value) != Sign.POSITIVE:
		return false

	if mutation_boolean_keys.has(effect.key_hash):
		return false

	if effect.key_hash == Keys.stat_fog_visibility_hash and RunData.current_difficulty <= NIGHTMARE_MIN_DIFFICULTY and not RunData.get_players_effect_bool(Keys.fog_of_war_permanent_hash):
		return false

	if effect.key_hash == Keys.instant_gold_attracting_hash and effect.value >= 100:
		return false

	if effect.key_hash == Keys.weapon_slot_hash and effect.storage_method == STORAGE_METHOD_REPLACE:
		return false

	if _is_saturated_explosion_chance(effect, player_index):
		return false

	if effect.key_hash == Keys.stat_jellyshield_count_hash and _has_max_jellyshields(player_index):
		return false

	if effect.key_hash == Keys.remove_speed_hash and _is_remove_speed_capped(player_index):
		return false

	if effect.key_hash == Keys.enemy_speed_hash and _is_enemy_speed_capped(player_index):
		return false

	if _is_projectile_damage_bonus_capped(effect, player_index):
		return false

	if effect is BurnChanceEffect and _is_global_burning_saturated(player_index):
		if effect.burning_data == null or effect.burning_data.damage == 0:
			return false

	if _is_chance_already_maxed(effect, player_index):
		return false

	if _is_consumable_stat_while_max_capped(effect, player_index):
		return false

	var min_scale: float = mutation_min_scale.get(effect.custom_key_hash, mutation_min_scale.get(effect.key_hash, 0.0))

	if min_scale > 0.0 and get_mutation_scale(player_index) < min_scale:
		return false

	return not (mutation_copy_blacklist.has(effect.key_hash) or mutation_copy_blacklist.has(effect.custom_key_hash))


func _is_saturated_explosion_chance(effect: Effect, player_index: int = - 1) -> bool:
	if not effect is ExplodingEffect:
		return false

	var exploding: ExplodingEffect = effect

	if exploding.chance >= 1.0:
		return true

	if player_index < 0 or not mutation_cumulative_explosion_keys.has(effect.key_hash):
		return false

	var total_chance: = 0.0

	for explosion in RunData.get_player_effect(effect.key_hash, player_index):
		total_chance += explosion.chance

	return total_chance >= 1.0


func _is_chance_already_maxed(effect: Effect, player_index: int) -> bool:
	if player_index < 0:
		return false

	if mutation_saturating_chance_custom_keys.has(effect.custom_key_hash):
		for entry in RunData.get_player_effect(effect.custom_key_hash, player_index):
			if entry[0] == effect.key_hash:
				return entry[1] >= MAX_USEFUL_CHANCE

		return false

	if not mutation_saturating_chance_keys.has(effect.key_hash):
		return false

	var current = RunData.get_player_effect(effect.key_hash, player_index)

	if current is Array:
		for entry in current:
			if entry[0] == effect.key_hash:
				return entry[1] >= MAX_USEFUL_CHANCE

		return false

	return current >= MAX_USEFUL_CHANCE


func _is_global_burning_saturated(player_index: int) -> bool:
	if player_index < 0:
		return false

	return RunData.get_player_effect(Keys.burn_chance_hash, player_index).chance >= 1.0


func _is_projectile_damage_bonus_capped(effect: Effect, player_index: int) -> bool:
	if player_index < 0:
		return false

	var is_bounce: = false

	if effect.key_hash == Keys.bounce_damage_hash:
		is_bounce = true
	elif effect.key_hash != Keys.piercing_damage_hash:
		return false

	var max_reduction: = - 1.0

	for weapon in RunData.get_player_weapons_ref(player_index):
		if not weapon.stats is RangedWeaponStats:
			continue

		if is_bounce:
			if weapon.stats.can_bounce:
				max_reduction = max(max_reduction, weapon.stats.bounce_dmg_reduction)
		else:
			max_reduction = max(max_reduction, weapon.stats.piercing_dmg_reduction)

	if max_reduction < 0.0:
		max_reduction = DEFAULT_PROJECTILE_DMG_REDUCTION

	return Utils.get_stat(effect.key_hash, player_index) / 100.0 >= max_reduction


func _is_remove_speed_capped(player_index: int) -> bool:
	if player_index < 0:
		return false

	var data: Dictionary = RunData.init_remove_speed_data(player_index)

	return data.max_value > 0 and data.value >= data.max_value


func _is_enemy_speed_capped(player_index: int) -> bool:
	if player_index < 0:
		return false

	return Utils.get_stat(Keys.enemy_speed_hash, player_index) <= Unit.MIN_ENEMY_SPEED


func _is_consumable_stat_while_max_capped(effect: Effect, player_index: int) -> bool:
	if player_index < 0 or effect.custom_key_hash != Keys.consumable_stats_while_max_hash or not effect is DoubleValueEffect:
		return false

	for item in RunData.get_player_items(player_index):
		if not is_tumor(item):
			continue

		for tumor_effect in item.effects:
			if (tumor_effect is DoubleValueEffect
				and tumor_effect.custom_key_hash == Keys.consumable_stats_while_max_hash
				and tumor_effect.key_hash == effect.key_hash
				and tumor_effect.value2 == effect.value2
				and tumor_effect.value >= tumor_effect.value2):
				return true

	return false


func _has_max_jellyshields(player_index: int) -> bool:
	if player_index < 0:
		return false

	return RunData.get_player_effect(Keys.stat_jellyshield_count_hash, player_index) >= MAX_JELLYSHIELD_COUNT


func _get_removable_negative_effect_indexes(item_data: ItemParentData) -> Array:
	var indexes: = []

	if item_data is CharacterData:
		return indexes

	var protected_keys: Array = mutation_remove_blacklist_by_item.get(item_data.my_id_hash, [])

	for i in item_data.effects.size():
		var effect: Effect = item_data.effects[i]

		if effect.key_hash == Keys.empty_hash or effect.key_hash == Keys.stat_evolution_hash:
			continue

		if protected_keys.has(effect.key_hash):
			continue

		if mutation_remove_blacklist.has(effect.key_hash) or mutation_remove_blacklist.has(effect.custom_key_hash):
			continue

		if mutation_boolean_keys.has(effect.key_hash):
			continue

		if effect.text_key == "[EMPTY]" and not mutation_marker_text_keys.has(effect.key_hash):
			continue

		if effect.get_sign(effect.effect_sign, effect.value) != Sign.NEGATIVE:
			continue

		indexes.append(i)

	return indexes


func _get_copy_candidates(mutated_item: ItemParentData, player_index: int) -> Array:
	var candidates: = []
	var sources: Array = RunData.get_player_items(player_index)

	if not sources.has(mutated_item):
		sources.append(mutated_item)

	for item in sources:
		if is_tumor(item):
			continue

		for effect in item.effects:
			if can_effect_be_copied_by_mutation(effect, player_index):
				candidates.append(effect)

	return candidates


func is_tumor(item: ItemParentData) -> bool:
	return tumor != null and item != null and item.my_id == tumor.my_id


func add_effect_to_tumor_effects(tumor_effects: Array, effect: Effect) -> void :
	for existing in tumor_effects:
		if _can_merge_tumor_effects(existing, effect):
			if effect is GainStatForKilledEnemiesWhileBurning:
				existing.value3 += effect.value3
				return

			if effect is EffectWithSubEffects:
				_merge_tumor_sub_effects(existing, effect)
				return

			if effect is ItemExplodingEffect:
				_merge_tumor_explosions(existing, effect)
				return

			if effect is BurnChanceEffect and effect.burning_data != null:
				_merge_tumor_burning(existing, effect)
				return

			existing.value += effect.value

			if effect is ChanceStatDamageEffect:
				existing.chance += effect.chance
			elif effect is DoubleValueEffect and _has_scaled_value2(effect):
				existing.value2 += effect.value2

			if mutation_marker_plural_text_keys.has(existing.key_hash) and existing.value >= 2:
				existing.text_key = mutation_marker_plural_text_keys[existing.key_hash]

			return

	tumor_effects.append(effect)


func _merge_tumor_burning(existing: Effect, effect: Effect) -> void :
	if existing.burning_data == null:
		existing.burning_data = effect.burning_data.duplicate()
		return

	existing.burning_data = existing.burning_data.duplicate()
	existing.burning_data.merge(effect.burning_data)


func _can_merge_tumor_effects(a: Effect, b: Effect) -> bool:
	if a.get_script() != b.get_script():
		return false

	if b is StructureEffect or b is PetEffect or b is FireTrailEffect:
		return false

	if b.storage_method == Effect.StorageMethod.REPLACE and not mutation_mergeable_replace_keys.has(b.key_hash):
		return false

	if a.mutation_source_hash != Keys.empty_hash and a.mutation_source_hash == b.mutation_source_hash:
		return true

	var ignored: = ["value", "base_value", "mutation_source_hash"]

	if b is GainStatForKilledEnemiesWhileBurning:
		ignored = ["value3", "base_value", "mutation_source_hash"]
	elif b is EffectWithSubEffects:
		ignored = ["base_value", "mutation_source_hash"]

	if mutation_marker_text_keys.has(b.key_hash):
		ignored.append("text_key")

	if b is ChanceStatDamageEffect or b is ItemExplodingEffect:
		ignored.append("chance")
	elif b is DoubleValueEffect and _has_scaled_value2(b):
		ignored.append("value2")

	var serialized_a: Dictionary = a.serialize()
	var serialized_b: Dictionary = b.serialize()

	for key in ignored:
		serialized_a.erase(key)
		serialized_b.erase(key)

	_normalize_serialized_custom_args(serialized_a, a)
	_normalize_serialized_custom_args(serialized_b, b)

	if b is EffectWithSubEffects:
		for serialized in [serialized_a, serialized_b]:
			for serialized_sub_effect in serialized.sub_effects:
				serialized_sub_effect.erase("value")
				serialized_sub_effect.erase("base_value")
				_normalize_serialized_custom_args(serialized_sub_effect)
	elif b is ItemExplodingEffect:
		if a.stats == null or b.stats == null or a.stats.damage <= 0:
			return false

		serialized_a.stats.erase("damage")
		serialized_b.stats.erase("damage")

	return to_json(serialized_a) == to_json(serialized_b)


func _normalize_serialized_custom_args(serialized: Dictionary, effect: Effect = null) -> void :
	if not serialized.has("custom_args"):
		return

	var all_custom_args: Array = serialized.custom_args.duplicate()

	if effect != null:
		var probe: Effect = effect.duplicate()
		probe.custom_args = []
		probe._add_custom_args()
		for custom_arg in probe.custom_args:
			all_custom_args.append(custom_arg.serialize())

	var unique_custom_args: = []
	var seen: = {}

	for custom_arg in all_custom_args:
		var custom_arg_json: = to_json(custom_arg)
		if not seen.has(custom_arg_json):
			seen[custom_arg_json] = true
			unique_custom_args.append(custom_arg)

	serialized.custom_args = unique_custom_args


func _merge_tumor_sub_effects(existing: EffectWithSubEffects, effect: EffectWithSubEffects) -> void :
	var merged_sub_effects: = []

	for i in existing.sub_effects.size():
		var sub_effect = existing.sub_effects[i].duplicate()
		sub_effect.value += effect.sub_effects[i].value
		merged_sub_effects.append(sub_effect)

	existing.sub_effects = merged_sub_effects


func _merge_tumor_explosions(existing: ItemExplodingEffect, effect: ItemExplodingEffect) -> void :
	if existing.stats.damage <= 0 or effect.stats.damage <= 0:
		existing.chance = min(1.0, existing.chance + effect.chance)
		return

	var expected_damage: float = existing.chance * existing.stats.damage + effect.chance * effect.stats.damage

	existing.stats = existing.stats.duplicate()
	existing.chance = clamp(stepify(expected_damage / existing.stats.damage, 0.01), 0.01, 1.0)
	existing.stats.damage = int(round(expected_damage / existing.chance))


func _has_scaled_value2(effect: Effect) -> bool:
	return mutation_scaled_value2_keys.has(effect.key_hash) or mutation_scaled_value2_keys.has(effect.custom_key_hash)


func _get_item_effect_modifier(turn_randomization_off: bool = false) -> float:
	var random_modifier: = 0
	if not turn_randomization_off:
		random_modifier = Utils.randi_range( - item_random_percent_modifier, item_random_percent_modifier)

	var wave_basis = 0
	if not turn_randomization_off:
		wave_basis = RunData.current_wave

	var percent_modifier: = item_base_percent_modifier + item_percent_modifier_increase_each_wave * min(20, (wave_basis - 1)) + random_modifier
	return percent_modifier / 100.0

static func change_effect_option_to_modular_effect(item_data: ItemParentData, selected_effect: int) -> ItemParentData:
	var effect_option_0 = null
	var effect_option_1 = null

	for effect in item_data.effects:
		if effect is EffectOption:
			if effect_option_0 == null:
				effect_option_0 = effect
			else:
				effect_option_1 = effect

	var effect_to_duplicate = effect_option_0 if selected_effect == 0 else effect_option_1
	var existing: ModularEffect = null

	for effect in item_data.effects:
		if effect is ModularEffect and effect.key_hash == effect_to_duplicate.key_hash:
			existing = effect
			break

	if existing != null:
		existing.value += effect_to_duplicate.value
	else:
		var new_effect = ModularEffect.new()
		new_effect.key = effect_to_duplicate.key
		new_effect.key_hash = effect_to_duplicate.key_hash
		new_effect.value = effect_to_duplicate.value
		item_data.effects.append(new_effect)

	item_data.effects.erase(effect_option_0)
	item_data.effects.erase(effect_option_1)

	return item_data

func _boost_evolved_structure_effect(effect: Effect, base_effect: Effect, power: int) -> Effect:
	if effect is SpawnStructureEveryKilledEnemiesEffect:
		if effect.structure_effect == null or base_effect.structure_effect == null:
			return effect

		var new_spawn_effect = effect.duplicate()
		new_spawn_effect.structure_effect = _boost_evolved_structure_effect(effect.structure_effect, base_effect.structure_effect, power)
		return new_spawn_effect

	if not effect is StructureEffect or base_effect.stats == null:
		return effect

	var modifier: float = DAMAGE_PER_EVOLUTION_COUNT * power
	var new_effect = effect.duplicate()

	if base_effect.spawn_cooldown > 0:
		new_effect.spawn_cooldown = WeaponService.apply_attack_speed_mod_to_cooldown(base_effect.spawn_cooldown, modifier)
		new_effect.stats = _boost_evolved_weapon_stats(base_effect.stats, power)
	elif not base_effect.stats.scaling_stats.empty():
		new_effect.stats = _boost_evolved_weapon_stats(base_effect.stats, power)
	elif base_effect.effects.empty():
		var stats = base_effect.stats.duplicate()
		stats.cooldown = WeaponService.apply_attack_speed_mod_to_cooldown(base_effect.stats.cooldown, modifier)
		new_effect.stats = stats
	elif base_effect.effects[0] is BurningEffect:
		var new_burning_effect = base_effect.effects[0].duplicate()
		var new_burning_data = base_effect.effects[0].burning_data.duplicate()
		new_burning_data.scaling_stats = _boost_scaling_stats(new_burning_data.scaling_stats, modifier)
		new_burning_effect.burning_data = new_burning_data

		var new_sub_effects = new_effect.effects.duplicate()
		new_sub_effects[0] = new_burning_effect
		new_effect.effects = new_sub_effects
	else:
		return effect

	return new_effect


func _boost_evolved_weapon_stats(base_stats: WeaponStats, count: int) -> WeaponStats:
	var new_stats = base_stats.duplicate()

	if count <= 0:
		return new_stats

	var damage_modifier: float = DAMAGE_PER_EVOLUTION_COUNT * count
	var crit_modifier: float = CRIT_DAMAGE_PER_EVOLUTION_COUNT * count

	new_stats.damage = int(ceil(base_stats.damage * (1.0 + damage_modifier)))
	new_stats.scaling_stats = _boost_scaling_stats(base_stats.scaling_stats, damage_modifier)
	new_stats.crit_damage = stepify(base_stats.crit_damage * (1.0 + crit_modifier), 0.1)

	if base_stats.lifesteal > 0:
		new_stats.lifesteal = stepify(base_stats.lifesteal * (1.0 + damage_modifier), 0.01)

	return new_stats


func _boost_scaling_stats(scaling_stats: Array, modifier: float) -> Array:
	var new_scaling_stats = scaling_stats.duplicate(true)

	for scaling_stat in new_scaling_stats:
		scaling_stat[1] *= (1.0 + modifier)

	return new_scaling_stats

