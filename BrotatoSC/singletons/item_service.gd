extends Node

signal backgrounds_updated


const TIER_DANGER_5_COLOR = Color(208.0 / 255, 193.0 / 255, 66.0 / 255, 1)
const TIER_DANGER_4_COLOR = Color(255.0 / 255, 119.0 / 255, 59.0 / 255, 1)
const TIER_DANGER_0_COLOR = Color(230.0 / 255, 230.0 / 255, 230.0 / 255, 1)

const TIER_DANGER_5_COLOR_DARK = Color(26.0 / 255, 24.0 / 255, 8.0 / 255, 1)
const TIER_DANGER_4_COLOR_DARK = Color(36.0 / 255, 17.0 / 255, 8.0 / 255, 1)
const TIER_DANGER_0_COLOR_DARK = Color(0.0 / 255, 0.0 / 255, 0.0 / 255, 1)

const TIER_LEGENDARY_COLOR = Color(255.0 / 255, 59.0 / 255, 59.0 / 255, 1)
const TIER_RARE_COLOR = Color(173.0 / 255, 90.0 / 255, 255.0 / 255, 1)
const TIER_UNCOMMON_COLOR = Color(90.0 / 255, 190.0 / 255, 255.0 / 255, 1)

const TIER_LEGENDARY_COLOR_DARK = Color(36.0 / 255, 9.0 / 255, 9.0 / 255, 1)
const TIER_RARE_COLOR_DARK = Color(16.0 / 255, 10.0 / 255, 27.0 / 255, 1)
const TIER_UNCOMMON_COLOR_DARK = Color(15.0 / 255, 32.0 / 255, 40.0 / 255, 1)

const NB_SHOP_ITEMS: = 4
const EVOLUTION_CAMP_LOCK_THRESHOLD: = 2.0
const MECA_PARTS_TEXT_KEY: = "EFFECT_MECA_PARTS_COUNT"

const CHANCE_WEAPON: = 0.35
const CHANCE_SAME_WEAPON: = 0.23
const CHANCE_SAME_WEAPON_SET: = 0.35
const MAX_WAVE_TWO_WEAPONS_GUARANTEED: = 2
const MAX_WAVE_ONE_WEAPON_GUARANTEED: = 5
const BONUS_CHANCE_SAME_WEAPON_SET: = 0.2
const BONUS_CHANCE_SAME_WEAPON: = 0.07
const CHANCE_SAME_WEAPON_PER_UNIQUE_WEAPON: = 0.02
const CHANCE_SAME_WEAPON_SET_PER_UNIQUE_WEAPON: = 0.01
const MAX_UNIQUE_WEAPONS_FOR_SHOP_BONUS: = 6
const CHANCE_WANTED_ITEM_TAG: = 0.05
const BOOSTED_WANTED_ITEM_TAG: = 0.1

enum TierData{
	ALL_ITEMS, 
	ITEMS, 
	WEAPONS, 
	CONSUMABLES, 
	UPGRADES, 
	MIN_WAVE, 
	BASE_CHANCE, 
	WAVE_BONUS_CHANCE, 
	MAX_CHANCE
}

var _tiers_data: Array
var _item_id_lookup: Dictionary
var _weapon_id_lookup: Dictionary
var _base_weapon_lookup: Dictionary
var _dlc_content_initialized: = false

var _items: Array = []
var _mod_items: Array = []
var _items_dirty: bool = true
var items setget set_items, get_items
var _limited_item_origins: = {}
var _limited_item_descendants: = {}
var _limited_item_origins_dirty: = true


func set_items(value: Array) -> void :
	_items = value
	_items_dirty = false
	_limited_item_origins_dirty = true

func get_items() -> Array:
	if _items_dirty:
		_rebuild_items()
		_items_dirty = false
	return _items

func invalidate_items_cache() -> void :
	_items_dirty = true

func _rebuild_items() -> void :
	_limited_item_origins_dirty = true
	_items.clear()
	if base_game_item_set != null:
		_items.append_array(base_game_item_set.items)
	for update_data in update_data_list:
		if update_data != null and update_data.item_set != null:
			if update_data.update_type == UpdateData.UpdateType.DLC and not ProgressData.available_dlc_ids.has(update_data.id):
				continue

			_items.append_array(update_data.item_set.items)

			
			
			
			
			if update_data.item_set is PrimalDreadItemSetData:
				_items.append_array(update_data.item_set.meca_items)
				_items.append_array(update_data.item_set.mutant_items)
				_items.append_array(update_data.item_set.evolution_items)

var _characters: Array = []
var _mod_characters: Array = []
var _characters_dirty: bool = true
var characters setget set_characters, get_characters

func set_characters(value: Array) -> void :
	_characters = value
	_characters_dirty = false

func get_characters() -> Array:
	if _characters_dirty:
		_rebuild_characters()
		_characters_dirty = false
	return _characters

func invalidate_characters_cache() -> void :
	_characters_dirty = true

func _rebuild_characters() -> void :
	_characters.clear()
	
	if base_game_item_set != null:
		_characters.append_array(base_game_item_set.characters)
	for update_data in update_data_list:
		if update_data != null and update_data.item_set != null:
			if update_data.update_type == UpdateData.UpdateType.DLC and not ProgressData.available_dlc_ids.has(update_data.id):
				continue
			_characters.append_array(update_data.item_set.characters)

var _weapons: Array = []
var _mod_weapons: Array = []
var _weapons_dirty: bool = true
var weapons setget set_weapons, get_weapons

func set_weapons(value: Array) -> void :
	_weapons = value
	_weapons_dirty = false

func get_weapons() -> Array:
	if _weapons_dirty:
		_rebuild_weapons()
		_weapons_dirty = false
	return _weapons

func invalidate_weapons_cache() -> void :
	_weapons_dirty = true

func _rebuild_weapons() -> void :
	_weapons.clear()
	
	if base_game_item_set != null:
		_weapons.append_array(base_game_item_set.weapons)
	for update_data in update_data_list:
		if update_data != null and update_data.item_set != null:
			if update_data.update_type == UpdateData.UpdateType.DLC and not ProgressData.available_dlc_ids.has(update_data.id):
				continue
			_weapons.append_array(update_data.item_set.weapons)

export (Array, Resource) var bosses
export (Array, Resource) var effects
export (Array, Resource) var stats
export (Array, Resource) var consumables
export (Array, Resource) var upgrades
export (Array, Resource) var sets
export (Array, Resource) var difficulties
export (Array, Resource) var icons
export (Array, Resource) var title_screen_backgrounds
export (Array, Resource) var backgrounds
export (Array, Color) var background_colors
export (Array, Resource) var entities
export (Array, StyleBox) var frames_element_level
export (Resource) var base_game_item_set
export (Array, Resource) var update_data_list

export (Resource) var weapon_slot_upgrade_data = null


var item_groups: Dictionary = {
	"harvesting": ["item_blood_donation", "item_crown", "item_fertilizer", "item_tractor", "item_wheelbarrow", "item_lost_organ"], 
	"melee_damage": ["item_mastery", "item_goat_skull", "item_riposte"], 
	"ranged_damage": ["item_lens"], 
	"melee_and_ranged_damage": ["item_big_arms", "item_hedgehog"], 
	"lifesteal": ["item_butterfly", "item_bat", "item_whetstone", "item_decomposing_flesh", "item_bloody_hand", "item_fresh_meat"], 
	"lifesteal_and_hp_regeneration": ["item_blood_leech", "item_doc_moth"], 
	"hp_regeneration": ["item_mushroom", "item_plant", "item_sad_tomato", "item_medikit", "item_fairy", "item_potion", "item_fried_rice", "item_baby_squid", "item_coral", "item_penguin"], 
	"consumable_heal": ["item_jerky", "item_weird_food", "item_lemonade", "item_fruit_basket"], 
	"speed": ["item_terrified_onion", "item_beanie", "item_power_generator"], 
	"engineering": ["item_lighthouse", "item_cog", "item_nail", "item_toolbox", "item_book", "item_pencil"], 
	"elemental_damage": ["item_strange_book", "item_frozen_heart", "item_boiling_water", "item_snowball", "item_toxic_sludge", "item_fuel_tank", "item_will_o_the_wisp"], 
	"armor": ["item_stone_skin", "item_helmet", "item_metal_plate"], 
	"dodge": ["item_adrenaline", "item_chameleon", "item_gambling_token", "item_ghost_outfit"], 
}

var banned_items_for_endless = [Keys.item_piggy_bank_hash, Keys.item_crown_hash]


func _ready() -> void :
	Utils.reset_stat_keys()

	init_dlc_content()

	for weapon in get_weapons():
		if weapon.upgrades_into != null:
			weapon.upgrades_into.previous_upgrade = weapon

func init_dlc_content() -> void :
	if _dlc_content_initialized:
		return
	_dlc_content_initialized = true

	for update in update_data_list:
		if update.update_type == UpdateData.UpdateType.DLC and ProgressData.available_dlc_ids.has(update.id):
			update.dlc_data.add_resources()


func reset_tiers_data() -> void :
		_tiers_data = [
		[[], [], [], [], [], 0, 1.0, 0.0, 1.0], 
		[[], [], [], [], [], 0, 0.0, 0.06, 0.6], 
		[[], [], [], [], [], 2, 0.0, 0.02, 0.25], 
		[[], [], [], [], [], 6, 0.0, 0.0023, 0.08]
	]


func init_unlocked_pool() -> void :
	reset_tiers_data()

	var item_sets = []
	item_sets.push_back(base_game_item_set)
	for update_data_id in ProgressData.active_update_data:
		for update_data in update_data_list:
			if update_data.id == update_data_id:
				item_sets.push_back(update_data.item_set)
				break

	for item_set in item_sets:
		for item in item_set.items:
			if not item.can_be_looted:
				continue
			if RunData.current_difficulty < item.minimum_difficulty:
				continue
			if item.required_dlc_stat != "" and not ProgressData.active_dlc_stats.has(item.required_dlc_stat):
				continue
			if ProgressData.items_unlocked.has(item.my_id_hash) and item.max_nb != 0:
				_tiers_data[item.tier][TierData.ALL_ITEMS].push_back(item)
				_tiers_data[item.tier][TierData.ITEMS].push_back(item)

		for weapon in item_set.weapons:
			if not weapon.can_be_looted:
				continue
			if weapon.required_dlc_stat != "" and not ProgressData.active_dlc_stats.has(weapon.required_dlc_stat):
				continue

			if ProgressData.weapons_unlocked.size() > 0:
				assert (ProgressData.weapons_unlocked[0] is int)
			if ProgressData.weapons_unlocked.has(weapon.weapon_id_hash):
				_tiers_data[weapon.tier][TierData.ALL_ITEMS].push_back(weapon)
				_tiers_data[weapon.tier][TierData.WEAPONS].push_back(weapon)

	for upgrade in upgrades:
		if upgrade.required_item_set != "" and not ProgressData.active_update_data.has(upgrade.required_item_set):
			continue

		if ProgressData.upgrades_unlocked.has(upgrade.upgrade_id_hash):
			_tiers_data[upgrade.tier][TierData.UPGRADES].push_back(upgrade)

	for consumable in consumables:
		if ProgressData.consumables_unlocked.has(consumable.my_id_hash):
			_tiers_data[consumable.tier][TierData.CONSUMABLES].push_back(consumable)


func add_mod_item(item: ItemParentData) -> void :
	if _mod_items.has(item):
		return

	_mod_items.push_back(item)
	_items_dirty = true

	if ProgressData.items_unlocked.size() > 0:
		assert (ProgressData.items_unlocked[0] is int)

	if item.unlocked_by_default and not ProgressData.items_unlocked.has(item.my_id_hash):
		ProgressData.items_unlocked.push_back(item.my_id_hash)


func remove_mod_item(p_item: ItemParentData) -> void :
	if not _mod_items.has(p_item):
		return

	for item in _mod_items:
		if item.my_id_hash == p_item.my_id_hash:
			_mod_items.erase(item)
			break

	_items_dirty = true

	if ProgressData.items_unlocked.has(p_item.my_id_hash):
		ProgressData.items_unlocked.erase(p_item.my_id_hash)


func get_consumable_to_drop(unit: Unit, item_chance: float) -> ConsumableData:
	var luck: = 0.0
	for player_index in RunData.get_player_count():
		luck += Utils.get_stat(Keys.stat_luck_hash, player_index) / 100.0

	var consumable_drop_chance: = min(1.0, unit.stats.base_drop_chance * (1.0 + luck))
	if RunData.current_wave > RunData.nb_of_waves:
		consumable_drop_chance /= (1.0 + RunData.get_endless_factor())

	if DebugService.always_drop_crates:
		consumable_drop_chance = 1.0
		item_chance = 1.0

	var consumable_to_drop: ConsumableData = null
	if Utils.get_chance_success(consumable_drop_chance) or unit.stats.always_drop_consumables:
		var consumable_tier: int = Utils.randi_range(unit.stats.min_consumable_tier, unit.stats.max_consumable_tier)

		if Utils.get_chance_success(item_chance):
			if unit is Boss and RunData.current_wave <= RunData.nb_of_waves:
				consumable_tier = Tier.LEGENDARY
			else:
				consumable_tier = Tier.UNCOMMON

		consumable_to_drop = get_consumable_for_tier(consumable_tier)

	elif Utils.get_chance_success(RunData.sum_all_player_effects(Keys.enemy_fruit_drops_hash) / 100.0):
		consumable_to_drop = get_consumable_for_tier(Tier.COMMON)
		for player_index in RunData.get_player_count():
			RunData.add_tracked_value(player_index, Keys.item_fruit_basket_hash, 1)


	return consumable_to_drop


func get_consumable_for_tier(tier: int = Tier.COMMON) -> ConsumableData:
	var consumable = Utils.get_rand_element(_tiers_data[tier][TierData.CONSUMABLES])

	for dlc_id in RunData.enabled_dlcs:
		var dlc_data = get_dlc_data_by_id(dlc_id)
		if dlc_data:
			consumable = dlc_data.update_consumable_to_get(consumable)

	consumable = consumable.duplicate()
	consumable.icon = RunData.current_background.get_zone_consumable_sprite(consumable)

	return consumable


func process_item_box(consumable_data: ConsumableData, wave: int, player_index: int) -> ItemParentData:
	var owned_items: Array = RunData.get_player_items(player_index)
	
	for locked_item in RunData.get_player_locked_shop_items(player_index):
		if locked_item[0] is ItemData:
			owned_items.push_back(locked_item[0])
	var args: = GetRandItemForWaveArgs.new()
	args.owned_and_shop_items = owned_items
	if consumable_data.my_id_hash == Keys.consumable_legendary_item_box_hash:
		args.fixed_tier = Tier.LEGENDARY
	var item: = _get_rand_item_for_wave(wave, player_index, TierData.ITEMS, args)
	var crate_give_weapon = RunData.get_player_effect(Keys.effect_crate_give_weapon_hash, player_index)
	if crate_give_weapon > 0:
		item = _get_rand_item_for_wave(wave, player_index, TierData.WEAPONS, args)

	return item


func get_player_shop_items(wave: int, player_index: int, args: ItemServiceGetShopItemsArgs) -> Array:
	var new_items: = []
	var nb_weapons_guaranteed = 0
	var nb_weapons_added = 0
	var guaranteed_items = RunData.get_player_effect(Keys.guaranteed_shop_items_hash, player_index).duplicate()

	var nb_locked_weapons = 0

	for locked_item in args.locked_items:
		if locked_item[0] is WeaponData:
			nb_locked_weapons += 1

	if RunData.current_wave <= MAX_WAVE_TWO_WEAPONS_GUARANTEED:
		nb_weapons_guaranteed = 2
	elif RunData.current_wave <= MAX_WAVE_ONE_WEAPON_GUARANTEED:
		nb_weapons_guaranteed = 1

	var minimum_weapons_in_shop = RunData.get_player_effect(Keys.minimum_weapons_in_shop_hash, player_index)
	nb_weapons_guaranteed = max(nb_weapons_guaranteed, minimum_weapons_in_shop)

	var no_weapons_in_shop = RunData.get_player_effect(Keys.effect_no_weapon_in_shop_hash, player_index) > 0

	for i in args.count:

		var type

		if RunData.current_wave <= MAX_WAVE_TWO_WEAPONS_GUARANTEED:
			type = TierData.WEAPONS if (nb_weapons_added + nb_locked_weapons < nb_weapons_guaranteed) else TierData.ITEMS
		elif guaranteed_items.size() > 0:
			type = TierData.ITEMS
		else:
			type = TierData.WEAPONS if (Utils.get_chance_success(CHANCE_WEAPON) or nb_weapons_added + nb_locked_weapons < nb_weapons_guaranteed) else TierData.ITEMS

		if type == TierData.WEAPONS:
			nb_weapons_added += 1

		if not RunData.player_has_weapon_slots(player_index) or no_weapons_in_shop:
			type = TierData.ITEMS

		var new_item

		if type == TierData.ITEMS and guaranteed_items.size() > 0:
			new_item = apply_item_effect_modifications(get_element(get_items(), guaranteed_items[0][0]), player_index)
			guaranteed_items.pop_front()
		else:
			
			
			var rand_item_args: = GetRandItemForWaveArgs.new()
			rand_item_args.excluded_items = args.prev_items + new_items
			rand_item_args.owned_and_shop_items = args.owned_and_shop_items
			rand_item_args.increase_tier = args.increase_tier
			new_item = _get_rand_item_for_wave(wave, player_index, type, rand_item_args)

		new_items.push_back([new_item, wave])
	return new_items


func get_pool(item_tier: int, type: int) -> Array:
	return _tiers_data[item_tier][type].duplicate()

func update_pools(pool: Array, backup_pool: Array, player_index: int, item_tier: int, type: int) -> void :
	if type == TierData.ITEMS and ProgressData.is_evolution_active():
		var primal_dread_item_set = get_item_set_from_id("primal_dread")
		var stat_evolution = RunData.get_player_effect(Keys.stat_evolution_hash, player_index)
		var dual: bool = RunData.is_dual_evolution(player_index)
		if stat_evolution > EVOLUTION_CAMP_LOCK_THRESHOLD:
			for item in primal_dread_item_set.meca_items:
				if item.tier == item_tier and ProgressData.items_unlocked.has(item.my_id_hash):
					pool.push_back(item.duplicate())
					backup_pool.push_back(item.duplicate())
		if stat_evolution < - EVOLUTION_CAMP_LOCK_THRESHOLD or (dual and stat_evolution > EVOLUTION_CAMP_LOCK_THRESHOLD):
			for item in primal_dread_item_set.mutant_items:
				if item.tier == item_tier and ProgressData.items_unlocked.has(item.my_id_hash):
					pool.push_back(item.duplicate())
					backup_pool.push_back(item.duplicate())
		if abs(stat_evolution) > EVOLUTION_CAMP_LOCK_THRESHOLD:
			for item in primal_dread_item_set.evolution_items:
				if item.tier == item_tier and ProgressData.items_unlocked.has(item.my_id_hash):
					pool.push_back(item.duplicate())
					backup_pool.push_back(item.duplicate())


class GetRandItemForWaveArgs:
	var excluded_items: = []
	var owned_and_shop_items
	var fixed_tier: = - 1
	var increase_tier: = 0
	var forced_shop_tag = null
	var shared_tags: = []
	
	var skip_item_effect_modifications: = false


func get_rand_item_for_wave(wave: int, player_index: int) -> ItemParentData:
	var args: = GetRandItemForWaveArgs.new()
	var owned_items: Array = RunData.get_player_items(player_index)

	for locked_item in RunData.get_player_locked_shop_items(player_index):
		if locked_item[0] is ItemData:
			owned_items.push_back(locked_item[0])

	args.owned_and_shop_items = owned_items
	return _get_rand_item_for_wave(wave, player_index, TierData.ITEMS, args)


func get_rand_weapon_for_wave(wave: int, player_index: int) -> ItemParentData:
	var args: = GetRandItemForWaveArgs.new()
	var owned_items: Array = RunData.get_player_items(player_index)

	for locked_item in RunData.get_player_locked_shop_items(player_index):
		if locked_item[0] is ItemData:
			owned_items.push_back(locked_item[0])

	args.owned_and_shop_items = owned_items
	return _get_rand_item_for_wave(wave, player_index, TierData.WEAPONS, args)


func get_rand_item_of_tier(item_tier: int, player_index: int, skip_item_effect_modifications: = false, shared_tags: = []) -> ItemParentData:
	var args: = GetRandItemForWaveArgs.new()
	args.fixed_tier = item_tier
	args.skip_item_effect_modifications = skip_item_effect_modifications
	args.shared_tags = shared_tags
	var owned_items: Array = RunData.get_player_items(player_index)

	for locked_item in RunData.get_player_locked_shop_items(player_index):
		if locked_item[0] is ItemData:
			owned_items.push_back(locked_item[0])

	args.owned_and_shop_items = owned_items
	return _get_rand_item_for_wave(RunData.current_wave, player_index, TierData.ITEMS, args)


func _get_rand_item_for_wave(wave: int, player_index: int, type: int, args: GetRandItemForWaveArgs) -> ItemParentData:
	var player_character = RunData.get_player_character(player_index)
	var rand_wanted = randf()
	var item_tier = get_tier_from_wave(wave, player_index, args.increase_tier)

	if args.fixed_tier != - 1:
		item_tier = args.fixed_tier

	if type == TierData.WEAPONS:
		var min_weapon_tier = RunData.get_player_effect(Keys.min_weapon_tier_hash, player_index)
		var max_weapon_tier = RunData.get_player_effect(Keys.max_weapon_tier_hash, player_index)
		item_tier = clamp(item_tier, min_weapon_tier, max_weapon_tier)

	var banned_items = RunData.players_data[player_index].banned_items
	var pool = get_pool(item_tier, type)
	var backup_pool = get_pool(item_tier, type)

	update_pools(pool, backup_pool, player_index, item_tier, type)

	var items_to_remove = []
	if banned_items.size() > 0:
		pool = remove_banned_items(pool, banned_items)
		backup_pool = remove_banned_items(backup_pool, banned_items)


	
	for shop_item in args.excluded_items:
		pool = remove_element_by_id_with_item(pool, shop_item[0])
		backup_pool = remove_element_by_id_with_item(pool, shop_item[0])

	if type == TierData.WEAPONS:
		var unique_weapon_ids: Dictionary = RunData.get_unique_weapon_ids(player_index)
		var nb_unique_weapons_for_bonus: int = min(unique_weapon_ids.size(), MAX_UNIQUE_WEAPONS_FOR_SHOP_BONUS) as int

		var bonus_chance_same_weapon_set = max(0, (MAX_WAVE_ONE_WEAPON_GUARANTEED + 1 - RunData.current_wave) * (BONUS_CHANCE_SAME_WEAPON_SET / MAX_WAVE_ONE_WEAPON_GUARANTEED))
		var chance_same_weapon_set = CHANCE_SAME_WEAPON_SET + bonus_chance_same_weapon_set + nb_unique_weapons_for_bonus * CHANCE_SAME_WEAPON_SET_PER_UNIQUE_WEAPON
		var bonus_chance_same_weapon = max(0, (MAX_WAVE_ONE_WEAPON_GUARANTEED + 1 - RunData.current_wave) * (BONUS_CHANCE_SAME_WEAPON / MAX_WAVE_ONE_WEAPON_GUARANTEED))
		var chance_same_weapon = CHANCE_SAME_WEAPON + bonus_chance_same_weapon + nb_unique_weapons_for_bonus * CHANCE_SAME_WEAPON_PER_UNIQUE_WEAPON

		var no_melee_weapons: bool = RunData.get_player_effect_bool(Keys.no_melee_weapons_hash, player_index)
		var no_ranged_weapons: bool = RunData.get_player_effect_bool(Keys.no_ranged_weapons_hash, player_index)
		var no_duplicate_weapons: bool = RunData.get_player_effect_bool(Keys.no_duplicate_weapons_hash, player_index)
		var no_structures: bool = RunData.get_player_effect(Keys.remove_shop_items_hash, player_index).has(Keys.structure_hash)

		var player_sets: Array = RunData.get_player_sets(player_index)

		for item in pool:
			if no_melee_weapons and item.type == WeaponType.MELEE:
				backup_pool = remove_element_by_id_with_item(backup_pool, item)
				items_to_remove.push_back(item)
				continue

			if no_ranged_weapons and item.type == WeaponType.RANGED:
				backup_pool = remove_element_by_id_with_item(backup_pool, item)
				items_to_remove.push_back(item)
				continue

			if no_duplicate_weapons:
				for weapon in unique_weapon_ids.values():
					
					if item.weapon_id_hash == weapon.weapon_id_hash and item.tier < weapon.tier:
						backup_pool = remove_element_by_id_with_item(backup_pool, item)
						items_to_remove.push_back(item)
						break

					
					elif item.my_id_hash == weapon.my_id_hash and weapon.upgrades_into == null:
						backup_pool = remove_element_by_id_with_item(backup_pool, item)
						items_to_remove.push_back(item)
						break

			if no_structures and (EntityService.is_weapon_spawning_structure(item) or item.weapon_id_hash == Keys.weapon_boomerang_hash):
				backup_pool = remove_element_by_id_with_item(backup_pool, item)
				items_to_remove.append(item)

			if rand_wanted < chance_same_weapon:
				if not item.weapon_id in unique_weapon_ids:
					items_to_remove.push_back(item)
					continue

			elif rand_wanted < chance_same_weapon_set:
				var remove: = true
				if not item.weapon_id in unique_weapon_ids:
					for set in item.sets:
						if set.my_id_hash in player_sets:
							remove = false
				if remove:
					items_to_remove.push_back(item)
					continue

			elif item.weapon_id in unique_weapon_ids:
				items_to_remove.push_back(item)
				continue

	elif type == TierData.ITEMS:
		var wanted_item_tag_chance = CHANCE_WANTED_ITEM_TAG
		if RunData.get_player_effects(player_index).has(Keys.stat_boosted_wanted_item_tag_hash) and RunData.get_player_effect_bool(Keys.stat_boosted_wanted_item_tag_hash, player_index):
			wanted_item_tag_chance = BOOSTED_WANTED_ITEM_TAG
		if Utils.get_chance_success(wanted_item_tag_chance) and player_character.wanted_tags.size() > 0:
			for item in pool:
				var has_wanted_tag = false

				for tag in item.tags:
					if player_character.wanted_tags.has(tag):
						has_wanted_tag = true
						break

				if not has_wanted_tag:
					items_to_remove.push_back(item)

		if args.forced_shop_tag != null:
			for item in pool:
				if not items_to_remove.has(item) and not item.tags.has(args.forced_shop_tag):
					items_to_remove.push_back(item)

		if args.shared_tags.size() > 0:
			for item in pool:
				if not shares_tag(item, args.shared_tags):
					backup_pool = remove_element_by_id_with_item(backup_pool, item)
					items_to_remove.push_back(item)

		var remove_item_tags: Array = RunData.get_player_effect(Keys.remove_shop_items_hash, player_index)

		for tag_to_remove in remove_item_tags:
			for item in pool:
				if Keys.hash_to_string[tag_to_remove] in item.tags:
					items_to_remove.append(item)

		if RunData.current_wave < RunData.nb_of_waves:
			if player_character.banned_item_groups.size() > 0:
				for banned_item_group in player_character.banned_item_groups:

					if not banned_item_group in item_groups:
						print(str(banned_item_group) + " does not exist in ItemService.item_groups")
						continue

					for item in pool:
						
						
						if item_groups[banned_item_group].has(item.my_id):
							items_to_remove.append(item)

			if player_character.banned_items.size() > 0:
				for item in pool:
					
					
					if player_character.banned_items.has(item.my_id):
						items_to_remove.append(item)
		else:
			
			for item in pool:
				if banned_items_for_endless.has(item.my_id_hash):
					items_to_remove.append(item)

	var limited_items = get_limited_items(args.owned_and_shop_items)
	var maxed_items: = []

	for key in limited_items:
		if limited_items[key][1] >= limited_items[key][0].max_nb:
			backup_pool = remove_element_by_id_with_item(backup_pool, limited_items[key][0])
			items_to_remove.push_back(limited_items[key][0])
			maxed_items.push_back(limited_items[key][0])

	for item in items_to_remove:
		pool = remove_element_by_id_with_item(pool, item)

	var elt

	if pool.size() == 0:
		if backup_pool.size() > 0:
			elt = Utils.get_rand_element(backup_pool)
		else:
			elt = Utils.get_rand_element(_get_last_resort_pool(item_tier, type, player_index, banned_items, maxed_items, args))
	else:
		elt = Utils.get_rand_element(pool)
		if elt.my_id_hash == Keys.item_axolotl_hash and randf() < 0.5:
			elt = Utils.get_rand_element(pool)

	if DebugService.force_item_in_shop != "" and randf() < 0.5:
		elt = get_element(get_items(), Keys.generate_hash(DebugService.force_item_in_shop))
		if elt == null:
			elt = get_element(get_weapons(), Keys.generate_hash(DebugService.force_item_in_shop))

	
	if elt.my_id_hash == Keys.item_axolotl_hash and elt.effects.size() > 0 and "stats_swapped" in elt.effects[0]:
		elt.effects[0].stats_swapped = []

	if args.skip_item_effect_modifications:
		return elt

	return apply_item_effect_modifications(elt, player_index)


func shares_tag(item: ItemParentData, tags: Array) -> bool:
	for tag in item.tags:
		if tags.has(tag):
			return true
	return false


func get_limited_items(from_items: Array) -> Dictionary:
	var limited_items = {}
	var origins: = _get_limited_item_origins()

	for item in from_items:
		var origin_hash: int = origins.get(item.my_id_hash, item.my_id_hash)
		var origin_item = item if origin_hash == item.my_id_hash else get_element(get_items(), origin_hash)

		if origin_item == null or origin_item.max_nb == - 1:
			continue

		if limited_items.has(origin_hash):
			limited_items[origin_hash][1] += 1
		else:
			var non_cursed_item = origin_item
			if origin_item.is_cursed:
				non_cursed_item = get_element(get_items(), origin_hash)

			limited_items[origin_hash] = [non_cursed_item, 1]

	return limited_items


func get_limited_item_descendants(origin_hash: int) -> Array:
	var _origins: = _get_limited_item_origins()
	return _limited_item_descendants.get(origin_hash, [])


func _get_limited_item_origins() -> Dictionary:
	var all_items: = get_items()

	if not _limited_item_origins_dirty:
		return _limited_item_origins

	_limited_item_origins = {}
	_limited_item_descendants = {}

	var descendant_hashes: = {}

	for item in all_items:
		var next = item.replaced_by

		while next != null and not descendant_hashes.has(next.my_id_hash):
			descendant_hashes[next.my_id_hash] = true
			next = next.replaced_by

	for item in all_items:
		if item.max_nb == - 1 or descendant_hashes.has(item.my_id_hash):
			continue

		var descendants: = []
		var next = item.replaced_by

		while next != null and not descendants.has(next.my_id_hash) and next.my_id_hash != item.my_id_hash:
			descendants.append(next.my_id_hash)
			_limited_item_origins[next.my_id_hash] = item.my_id_hash
			next = next.replaced_by

		if not descendants.empty():
			_limited_item_descendants[item.my_id_hash] = descendants

	_limited_item_origins_dirty = false
	return _limited_item_origins


func remove_banned_items(from: Array, banned_items: Array) -> Array:
	var result: = from

	for item_id in banned_items:
		if item_id is String:
			result = remove_element_by_id(result, Keys.generate_hash(item_id))
		else:
			result = remove_element_by_id(result, item_id)

	return result


func remove_elements(from: Array, elements: Array) -> Array:
	var result: = from

	for element in elements:
		result = remove_element_by_id_with_item(result, element)

	return result




func _get_last_resort_pool(item_tier: int, type: int, player_index: int, banned_items: Array, maxed_items: Array, args: GetRandItemForWaveArgs) -> Array:
	var same_tier: = remove_banned_items(_tiers_data[item_tier][type].duplicate(), banned_items)
	var same_tier_not_maxed: = remove_elements(same_tier, maxed_items)

	if not same_tier_not_maxed.empty():
		return same_tier_not_maxed

	if not same_tier.empty():
		return same_tier

	
	if args.fixed_tier == - 1:
		for tier in _get_fallback_tiers(item_tier, type, player_index):
			var other_tier: = remove_elements(remove_banned_items(_tiers_data[tier][type].duplicate(), banned_items), maxed_items)

			if not other_tier.empty():
				return other_tier

	return _tiers_data[item_tier][type]




func _get_fallback_tiers(item_tier: int, type: int, player_index: int) -> Array:
	var min_tier: = 0
	var max_tier: int = _tiers_data.size() - 1

	if type == TierData.WEAPONS:
		min_tier = max(min_tier, RunData.get_player_effect(Keys.min_weapon_tier_hash, player_index)) as int
		max_tier = min(max_tier, RunData.get_player_effect(Keys.max_weapon_tier_hash, player_index)) as int

	var tiers: = []

	for tier in range(item_tier - 1, min_tier - 1, - 1):
		tiers.push_back(tier)

	for tier in range(item_tier + 1, max_tier + 1):
		tiers.push_back(tier)

	return tiers


func remove_element_by_id(from: Array, my_id_hash: int) -> Array:
	var from_copy = from.duplicate()

	for i in from.size():
		if from[i].my_id_hash == my_id_hash:
			from_copy.remove(i)
			break

	return from_copy

func remove_element_by_id_with_item(from: Array, element: ItemParentData) -> Array:
	return remove_element_by_id(from, element.my_id_hash)

func apply_item_effect_modifications(item: ItemParentData, player_index: int) -> ItemParentData:
	var active: = []
	var ordered_ids: = []

	if ProgressData.is_curse_active():
		active.push_back("abyssal_terrors")
	if ProgressData.is_evolution_active():
		active.push_back("primal_dread")

	if "abyssal_terrors" in active and "primal_dread" in active:
		var stat_evolution = RunData.get_player_effect(Keys.stat_evolution_hash, player_index)
		var stat_curse = RunData.get_player_effect(Keys.stat_curse_hash, player_index)
		ordered_ids = ["primal_dread", "abyssal_terrors"]
		if stat_evolution < stat_curse:
			ordered_ids.invert()
	else:
		ordered_ids = active

	for dlc_id in ordered_ids:
		var dlc_data = get_dlc_data_by_id(dlc_id)
		if dlc_data:
			item = dlc_data.update_item_effects(item, player_index)
			if item.is_meca or item.is_cursed:
				break

	return item

func get_tier_from_wave(wave: int, player_index: int, increase_tier: = 0) -> int:
	var rand = rand_range(0.0, 1.0)
	var luck = Utils.get_stat(Keys.stat_luck_hash, player_index) / 100.0

	var tier: int = Tier.COMMON
	for i in range(_tiers_data.size() - 1, - 1, - 1):
		var tier_data = _tiers_data[i]

		
		var wave_base_chance = max(0.0, ((wave - 1) - tier_data[TierData.MIN_WAVE]) * tier_data[TierData.WAVE_BONUS_CHANCE])

		
		var wave_chance = 0.0
		if luck >= 0:
			wave_chance = wave_base_chance * (1 + luck)
		else:
			wave_chance = wave_base_chance / (1 + abs(luck))

		var chance = tier_data[TierData.BASE_CHANCE] + wave_chance
		var max_chance = tier_data[TierData.MAX_CHANCE]

		if rand <= min(chance, max_chance):
			tier = i
			break

	tier = clamp(tier + increase_tier, Tier.COMMON, Tier.LEGENDARY) as int

	return tier


func get_upgrades(level: int, number: int, old_upgrades: Array, player_index: int) -> Array:

	var weapon_slot_upgrades = RunData.get_player_effect(Keys.weapon_slot_upgrades_hash, player_index)
	var current_weapon_slots = RunData.get_player_effect(Keys.weapon_slot_hash, player_index)

	if weapon_slot_upgrades > 0 and current_weapon_slots < weapon_slot_upgrades:
		return [weapon_slot_upgrade_data]

	var upgrades_to_show = []
	var banned_upgrades = RunData.get_player_character(player_index).banned_upgrades
	var not_endless = RunData.current_wave < RunData.nb_of_waves

	for i in number:
		var upgrade = get_upgrade_data(level, player_index)
		var tries = 0

		while ((not_endless and is_upgrade_in_banned_items(banned_upgrades, upgrade)) or 
			is_upgrade_already_added(upgrades_to_show, upgrade) or 
				is_upgrade_already_added(old_upgrades, upgrade)) and tries < 50:
			upgrade = get_upgrade_data(level, player_index)
			tries += 1

		upgrades_to_show.push_back(upgrade)


	return upgrades_to_show

func is_upgrade_in_banned_items(banned_upgrades: Array, upgrade: UpgradeData) -> bool:
	return banned_upgrades.has(upgrade.upgrade_id)

func is_upgrade_already_added(p_upgrades: Array, upgrade: UpgradeData) -> bool:

	for upg in p_upgrades:
		if upg.upgrade_id_hash == upgrade.upgrade_id_hash:
			return true

	return false


func get_upgrade_data(level: int, player_index: int) -> UpgradeData:
	var tier = get_tier_from_wave(level, player_index)

	if level == 5:
		tier = Tier.UNCOMMON
	elif level == 10 or level == 15 or level == 20:
		tier = Tier.RARE
	elif level % 5 == 0:
		tier = Tier.LEGENDARY

	var upgrade_data: UpgradeData = Utils.get_rand_element(_tiers_data[tier][TierData.UPGRADES])
	var level_upgrades_modifications = RunData.get_player_effect(Keys.level_upgrades_modifications_hash, player_index)
	if level_upgrades_modifications != 0:
		upgrade_data = upgrade_data.duplicate()
		var new_effects: = []
		for effect in upgrade_data.effects:
			var new_effect = effect.duplicate()
			new_effect.value = int(effect.value * (1.0 + level_upgrades_modifications / 100.0))
			new_effects.push_back(new_effect)
		upgrade_data.effects = new_effects
	return upgrade_data


func get_color_from_tier(tier: int, dark_version: bool = false) -> Color:
	match tier:
		Tier.UNCOMMON:
			return Color(ProgressData.settings.tier_1_color_dark) if dark_version else Color(ProgressData.settings.tier_1_color)
		Tier.RARE:
			return Color(ProgressData.settings.tier_2_color_dark) if dark_version else Color(ProgressData.settings.tier_2_color)
		Tier.LEGENDARY:
			return Color(ProgressData.settings.tier_3_color_dark) if dark_version else Color(ProgressData.settings.tier_3_color)
		Tier.DANGER_0:
			return Color(ProgressData.settings.tier_0_color_dark) if dark_version else Color(ProgressData.settings.tier_0_color)
		Tier.DANGER_4:
			return Color(ProgressData.settings.tier_4_color_dark) if dark_version else Color(ProgressData.settings.tier_4_color)
		Tier.DANGER_5, Tier.NIGHTMARE:
			return Color(ProgressData.settings.tier_5_color_dark) if dark_version else Color(ProgressData.settings.tier_5_color)
		_:
			return Color.white


func get_color_from_entity_type(item: ItemEntity) -> Color:
	var color: Color = Color.white
	if item is ItemPet:
		color = Color.cornflower
	elif item is ItemEnemy:
		if item.is_elite:
			color = Color(ProgressData.settings.color_negative).linear_interpolate(Color.white, 0.5)
		elif item.is_boss:
			color = Color(ProgressData.settings.color_negative)
	return color


func get_tier_text(tier: int) -> String:
	if tier == 0: return "TIER_COMMON"
	elif tier == 1: return "TIER_UNCOMMON"
	elif tier == 2: return "TIER_RARE"
	else: return "TIER_LEGENDARY"


func get_tier_number(tier: int) -> String:
	if tier == 0: return ""
	elif tier == 1: return "II"
	elif tier == 2: return "III"
	else: return "IV"


func get_weapon_sets_text(weapon_sets: Array) -> String:
	var text = ""

	for set in weapon_sets:
		text += tr(set.name) + ", "

	text = text.trim_suffix(", ")

	return text


func get_category_text(category: int) -> String:
	if category == Category.ITEM: return "CATEGORY_ITEM"
	else: return "CATEGORY_WEAPON"


func change_panel_stylebox_from_tier(stylebox: StyleBox, tier: int, is_popup: = false, frame: Panel = null) -> void :
	var tier_color: Color = get_color_from_tier(tier)
	var dark_tier_color: Color = get_color_from_tier(tier, true)

	if tier_color == Color.white:
		tier_color = Color(0.3, 0.3, 0.3) if is_popup else Color.black

	if dark_tier_color == Color.white:
		dark_tier_color = Color.black

	if stylebox is StyleBoxFlat:
		stylebox.border_color = tier_color
		dark_tier_color.a = stylebox.bg_color.a
		stylebox.bg_color = dark_tier_color

	if stylebox is StyleBoxTexture:
		stylebox.modulate_color = lerp(Color("4a4a4a"), tier_color, 0.15)

	if frame != null:
		change_panel_from_tier(frame, tier)


func change_inventory_element_stylebox_from_tier(stylebox: StyleBox, tier: int, alpha: float = 1, frame: Panel = null) -> void :
	var tier_color: Color = get_color_from_tier(tier)

	if tier_color == Color.white:
		tier_color = Color.black
		tier_color.a = 0.39
	else:
		tier_color.a = alpha

	stylebox.bg_color = tier_color

	if frame != null:
		change_panel_from_tier(frame, tier)


func change_panel_from_tier(frame: Panel, tier: int) -> void :
	var level_frame = tier - 5
	if level_frame < 1 or level_frame - 1 >= frames_element_level.size():
		frame.hide()
	else:
		frame.show()
		frame.add_stylebox_override("panel", frames_element_level[level_frame - 1])


func change_inventory_element_stylebox_from_entity_type(stylebox: StyleBox, item_entity: ItemEntity, alpha: float = 1) -> void :
	var color: Color = get_color_from_entity_type(item_entity)
	if color == Color.white:
		color = Color.black
	color.a = alpha
	stylebox.bg_color = color

func get_value(wave: int, base_value: int, player_index: int, affected_by_items_price_stat: bool, is_weapon: bool, item_id: int = Keys.empty_hash) -> int:
	var value_after_weapon_price = base_value
	var specific_item_price_factor = 0
	var items_price_factor = 1.0

	var weapons_price = RunData.get_player_effect(Keys.weapons_price_hash, player_index)
	value_after_weapon_price = base_value if not is_weapon or not affected_by_items_price_stat else base_value * (1.0 + weapons_price / 100.0)

	if item_id != Keys.empty_hash:
		for specific_item_price in RunData.get_player_effect(Keys.specific_items_price_hash, player_index):
			if Keys.hash_to_string[specific_item_price[0]] in Keys.hash_to_string[item_id]:
				specific_item_price_factor = specific_item_price[1]
				break

	var items_price = RunData.get_player_effect(Keys.items_price_hash, player_index)
	items_price_factor = 1.0 + (items_price + specific_item_price_factor) / 100.0 if affected_by_items_price_stat else 1.0

	var base_inflation = 0.1
	var inflation_modifier = RunData.get_player_effect(Keys.inflation_modifier_hash, 0)
	if (inflation_modifier > 0):
		base_inflation = (1.0 + float(inflation_modifier / 100.0)) / 10.0

	var endless_factor = RunData.get_endless_factor(wave) / 5.0 if affected_by_items_price_stat else 0.0
	return max(1.0, ((value_after_weapon_price + wave + (value_after_weapon_price * wave * base_inflation)) * items_price_factor * (1 + endless_factor))) as int



func get_reroll_price(wave: int, reroll_count: int, player_index: int) -> Array:
	var delta: = int(max(1.0, (0.4 * wave * pow(1.0 + RunData.get_endless_factor(wave), 0.5))))
	var normal_price: = int(wave * 0.75) + delta + delta * reroll_count
	var reroll_price_amount: int = RunData.get_player_effect(Keys.reroll_price_hash, player_index)
	var reroll_price_factor: float = max(0.1, 1.0 + reroll_price_amount / 100.0)
	var discounted_price: = ceil(normal_price * reroll_price_factor) as int
	return [discounted_price, normal_price - discounted_price]


func get_recycling_value(wave: int, from_value: int, player_index: int, is_weapon: bool = false, affected_by_items_price_stat: bool = true) -> int:
	var actually_affected = affected_by_items_price_stat and RunData.current_wave <= RunData.nb_of_waves
	var recycling_gains = RunData.get_player_effect(Keys.recycling_gains_hash, player_index)
	var shop_value = get_value(wave, from_value, player_index, affected_by_items_price_stat, is_weapon)
	var recycling_value = max(1.0, (get_value(wave, from_value, player_index, actually_affected, is_weapon) * clamp(0.25 + recycling_gains / 100.0, 0.01, 1.0))) as int

	
	if from_value == 1:
		return 1

	return min(shop_value, recycling_value) as int


func get_item_box_recycling_value(wave: int, from_value: int, player_index: int, is_weapon: bool = false) -> int:
	var value: = get_recycling_value(wave, from_value, player_index, is_weapon)
	var bonus: float = RunData.get_player_effect(Keys.item_box_recycling_gains_hash, player_index) / 100.0

	return int(value * (1.0 + bonus))


func get_element_safe(from_array: Array, id: String = "", value: int = - 1) -> Resource:
	for elt in from_array:
		if elt.my_id == id or (id == "" and elt.value == value):
			return elt

	return null


func get_element(from_array: Array, id: int = Keys.empty_hash, value: int = - 1) -> Resource:
	for elt in from_array:
		if elt.my_id_hash == id or (id == Keys.empty_hash and elt.value == value):
			return elt

	return null


func get_set(p_set: int) -> SetData:
	for set in sets:
		assert (set.my_id_hash != Keys.empty_hash)
		if set.my_id_hash == p_set:
			return set

	return SetData.new()


func get_stat_icon(stat_hash: int) -> Resource:
	var stat = get_stat(stat_hash)

	if stat:
		return stat.icon

	return null


func get_stat_small_icon(stat_hash: int) -> Resource:
	var stat = get_stat(stat_hash)

	if stat:
		return stat.small_icon

	
	return null


func get_stat(stat_hash: int) -> StatData:
	
	for stat in base_game_item_set.stats:
		if stat.stat_hash == stat_hash:
			return stat

	
	for update_data in update_data_list:
		if update_data.update_type == UpdateData.UpdateType.DLC:
			for stat in update_data.item_set.stats:
				if stat.stat_hash == stat_hash:
					return stat

	return null


func get_stat_description_text(stat_hash: int, value: int, player_index: int) -> String:
	
	
	
	var stat_name = Keys.hash_to_string[stat_hash].to_upper()
	var stat_sign = "POS_" if value >= 0 else "NEG_"

	if stat_hash == Keys.stat_evolution_hash and RunData.is_dual_evolution(player_index):
		stat_sign = "DUAL_"
	elif stat_hash == Keys.stat_evolution_hash and value == 0:
		stat_sign = "ZERO_"

	var key = "INFO_" + stat_sign + stat_name
	if stat_hash == Keys.stat_armor_hash:
		return Text.text(key, [str(abs(round((1.0 - RunData.get_armor_coef(value)) * 100.0)))])
	elif stat_hash == Keys.stat_harvesting_hash:
		if value >= 0: key += "_LIMITED"
		return Text.text(key, [str(abs(value)), str(RunData.get_player_effect(Keys.harvesting_growth_hash, player_index)), str(RunData.nb_of_waves), str(RunData.ENDLESS_HARVESTING_DECREASE)])
	elif stat_hash == Keys.stat_lifesteal_hash:
		return Text.text(key, [str(abs(value)), "10"])
	elif stat_hash == Keys.stat_hp_regeneration_hash:
		var val = RunData.get_hp_regeneration_timer(value)
		var amount = 1
		var amount_per_sec = 1 / val
		return Text.text(key, [str(amount), str(stepify(val, 0.01)), str(stepify(amount_per_sec, 0.01))])
	elif stat_hash == Keys.stat_dodge_hash:
		return Text.text(key, [str(abs(value)), str(RunData.get_player_effect(Keys.dodge_cap_hash, player_index)) + "%"])
	elif stat_hash == Keys.stat_crit_chance_hash:
		return Text.text(key, [str(abs(value)), str(RunData.get_player_effect(Keys.crit_chance_cap_hash, player_index)) + "%"])
	elif stat_hash == Keys.stat_curse_hash:
		var chance = 0.0
		for dlc_id in ProgressData.available_dlc_ids:
			var dlc_data = get_dlc_data_by_id(dlc_id)
			if dlc_data and "max_curse_item_chance" in dlc_data:
				chance = dlc_data.max_curse_item_chance
				break

		var enemy_curse_chance = stepify(abs(Utils.get_curse_factor(value) / 2.0), 0.1)
		var item_curse_chance = stepify(abs(Utils.get_curse_factor(value, chance * 100.0)), 0.1)

		return Text.text(key, [str(enemy_curse_chance), str(item_curse_chance)])
	return Text.text(key, [str(abs(value))])


func get_random_elite_id_from_zone(zone_id: int) -> String:
	return Utils.get_rand_element(ZoneService.get_elites_from_zone(zone_id)).my_id

func get_random_elite_id_hash_from_zone(zone_id: int) -> String:
	return Utils.get_rand_element(ZoneService.get_elites_from_zone(zone_id)).my_id_hash


func get_random_neutral_elite_id_hash_from_zone(zone_id: int) -> int:
	var possible_elites = ZoneService.get_elites_by_camp(zone_id, EliteCamp.NEUTRAL)

	if possible_elites.empty():
		possible_elites = ZoneService.get_elites_from_zone(zone_id)

	return Utils.get_rand_element(possible_elites).my_id_hash

func is_item_id(item_id: int) -> bool:
	if not _item_id_lookup or not _item_id_lookup.has(item_id):
		for item in get_items():
			_item_id_lookup[item.my_id_hash] = item

	return _item_id_lookup.has(item_id)

func is_weapon_id(weapon_id: int) -> bool:
	if not _weapon_id_lookup or not _weapon_id_lookup.has(weapon_id):
		for weapon in get_weapons():
			if _weapon_id_lookup.has(weapon.weapon_id_hash):
				_weapon_id_lookup[weapon.weapon_id_hash].push_back(weapon)
			else:
				_weapon_id_lookup[weapon.weapon_id_hash] = [weapon]

	return _weapon_id_lookup.has(weapon_id)

func get_item_from_id(item_id: int) -> ItemData:
	if not _item_id_lookup or not _item_id_lookup.has(item_id):
		for item in get_items():
			_item_id_lookup[item.my_id_hash] = item

	assert (_item_id_lookup.has(item_id), "item_id not found in items")
	return _item_id_lookup[item_id]

func get_base_weapon(my_id_hash: int) -> WeaponData:
	if not _base_weapon_lookup.has(my_id_hash):
		for weapon in get_weapons():
			_base_weapon_lookup[weapon.my_id_hash] = weapon

	return _base_weapon_lookup.get(my_id_hash)


func get_weapon_from_weapon_id(weapon_id: int) -> WeaponData:
	if not _weapon_id_lookup or not _weapon_id_lookup.has(weapon_id):
		for weapon in get_weapons():
			if _weapon_id_lookup.has(weapon.weapon_id_hash):
				_weapon_id_lookup[weapon.weapon_id_hash].push_back(weapon)
			else:
				_weapon_id_lookup[weapon.weapon_id_hash] = [weapon]

	assert (_weapon_id_lookup.has(weapon_id), "weapon_id not found in weapons")
	return _weapon_id_lookup[weapon_id][0]

func get_icon(icon_id: int) -> Resource:
	return get_element(icons, icon_id).icon


func get_icon_for_duplicate_shop_item(character: CharacterData, player_items: Array, player_weapons: Array, shop_item: ItemParentData, player_index: int) -> Texture:

	if character == null or shop_item == null:
		return null

	var copies = 0
	var same_tier_copies = 0
	var fairy_data = null
	var has_free_weapon_slot = false

	if shop_item is ItemData:
		for item in player_items:
			if item.my_id_hash == shop_item.my_id_hash:
				copies += 1

			if item.my_id_hash == Keys.item_fairy_hash:
				fairy_data = item

	if shop_item is WeaponData:
		has_free_weapon_slot = RunData.has_weapon_slot_available(shop_item, player_index)
		for weapon in player_weapons:
			if weapon.weapon_id_hash == shop_item.weapon_id_hash:
				copies += 1
			if weapon.my_id_hash == shop_item.my_id_hash:
				same_tier_copies += 1

	var already_has_it = copies > 0
	var weapon_is_max_tier = shop_item.tier == Tier.LEGENDARY
	var would_combine_on_buy = not weapon_is_max_tier and not has_free_weapon_slot and same_tier_copies >= 1

	var renegade_cond = character.my_id_hash == Keys.character_renegade_hash and shop_item is ItemData and shop_item.tier == Tier.COMMON and not already_has_it
	var curious_cond_neg = character.my_id_hash == Keys.character_curious_hash and already_has_it and ( not (shop_item is WeaponData) or not would_combine_on_buy)
	var curious_cond_pos = character.my_id_hash == Keys.character_curious_hash and shop_item is ItemData and not already_has_it
	var king_cond_pos = character.my_id_hash == Keys.character_king_hash and ((shop_item is ItemData and not already_has_it) or shop_item is WeaponData) and shop_item.tier == Tier.LEGENDARY
	var king_cond_neg = character.my_id_hash == Keys.character_king_hash and ((shop_item is ItemData and not already_has_it) or shop_item is WeaponData) and shop_item.tier == Tier.COMMON and not would_combine_on_buy

	var fairy_cond_pos = fairy_data and shop_item.tier == Tier.COMMON and not already_has_it
	var fairy_cond_neg = fairy_data and shop_item.tier == Tier.LEGENDARY and not already_has_it

	if curious_cond_pos:
		return get_icon(Keys.generate_hash("icon_curious_happy")).get_data()
	elif curious_cond_neg:
		return get_icon(Keys.generate_hash("icon_curious_sad")).get_data()
	elif king_cond_pos:
		return get_icon(Keys.generate_hash("icon_king_happy")).get_data()
	elif king_cond_neg:
		return get_icon(Keys.generate_hash("icon_king_sad")).get_data()
	elif fairy_cond_pos:
		return get_icon(Keys.generate_hash("icon_fairy_happy")).get_data()
	elif fairy_cond_neg:
		return get_icon(Keys.generate_hash("icon_fairy_sad")).get_data()
	elif renegade_cond:
		return character.get_icon().get_data()

	return null


func get_chance_getting_caught(shop_item: ShopItem, wave: int, base_chance: float = 0.0) -> float:
	var wave_factor: float = wave * 10.0 / 100.0
	var value_factor: float = shop_item.value / 300.0
	var tier_factor: float = (shop_item.item_data.tier + 1.0) * 25.0 / 100.0
	var caught_chance: float = min(0.95, base_chance + wave_factor * value_factor * tier_factor)
	return caught_chance


func can_item_be_mutated(item: ItemParentData) -> bool:
	if "item_builder_turret" in item.my_id or "evolved_leap" in item.my_id or item.my_id == "item_tumor" or item.my_id == "item_axolotl":
		return false

	return not (item.is_cursed or item.is_meca)


func can_item_be_cursed(item: ItemParentData) -> bool:
	return not (item.is_cursed or item.is_meca or item.is_mutant)


func can_weapon_be_mechanized(weapon) -> bool:
	if not weapon is WeaponData:
		return false

	return not (weapon.is_cursed or weapon.is_mutant)


func get_flavor(item: ItemParentData) -> int:
	if item.is_cursed:
		return ItemFlavor.CURSED
	elif item.is_meca:
		return ItemFlavor.MECA
	elif item.is_mutant:
		return ItemFlavor.MUTANT

	return ItemFlavor.PLAIN


func are_flavors_compatible(a: int, b: int) -> bool:
	return a == ItemFlavor.PLAIN or b == ItemFlavor.PLAIN or a == b


func get_meca_parts(item: ItemParentData) -> int:
	return _get_counter_value(item, MECA_PARTS_TEXT_KEY)


func _get_counter_value(item: ItemParentData, text_key: String) -> int:
	for effect in item.effects:
		if effect.key_hash == Keys.empty_hash and effect.text_key == text_key:
			return int(effect.value)

	return 0


func get_preferred_flavor(player_index: int) -> int:
	var evolution: float = RunData.get_player_effect(Keys.stat_evolution_hash, player_index)
	var curse: float = max(0, Utils.get_max_capped_stat(Keys.stat_curse_hash, player_index))

	if abs(evolution) > curse:
		if RunData.is_dual_evolution(player_index):
			return Utils.get_rand_element([ItemFlavor.MECA, ItemFlavor.MUTANT])

		return ItemFlavor.MECA if evolution > 0 else ItemFlavor.MUTANT

	return ItemFlavor.CURSED


func get_combined_weapon(weapon_data: WeaponData, other_weapon, player_index: int) -> WeaponData:
	var weapon_to_upgrade_into = weapon_data.upgrades_into
	var flavor: int = get_flavor(weapon_data)

	if flavor == ItemFlavor.PLAIN and other_weapon != null:
		flavor = get_flavor(other_weapon)

	match flavor:
		ItemFlavor.CURSED:
			weapon_to_upgrade_into = _curse_upgrade(weapon_to_upgrade_into, weapon_data, other_weapon, player_index)
		ItemFlavor.MECA:
			weapon_to_upgrade_into = _meca_upgrade(weapon_to_upgrade_into, weapon_data, other_weapon, player_index)

	return weapon_to_upgrade_into


func _curse_upgrade(weapon_to_upgrade_into: WeaponData, weapon_data: WeaponData, other_weapon, player_index: int) -> WeaponData:
	var new_cursed_weapon_min_factor = _get_curse_factor(weapon_data)

	if other_weapon != null:
		new_cursed_weapon_min_factor = max(new_cursed_weapon_min_factor, _get_curse_factor(other_weapon))

	if ProgressData.is_curse_active():
		var dlc_data = get_dlc_data_by_id("abyssal_terrors")
		if dlc_data:
			weapon_to_upgrade_into = dlc_data.curse_item(weapon_to_upgrade_into, player_index, false, new_cursed_weapon_min_factor)

	return weapon_to_upgrade_into


func _get_curse_factor(weapon_data: WeaponData) -> float:
	if not weapon_data.is_cursed:
		return 0.0

	var curse_factor: float = weapon_data.curse_factor

	for effect in weapon_data.effects:
		curse_factor = max(curse_factor, effect.curse_factor)

	return curse_factor


func _meca_upgrade(weapon_to_upgrade_into: WeaponData, weapon_data: WeaponData, other_weapon, player_index: int) -> WeaponData:
	var modular_effects = _get_modular_effects(weapon_data)

	if other_weapon != null:
		modular_effects.append_array(_get_modular_effects(other_weapon))

	modular_effects = _merge_modular_effects(modular_effects)

	if ProgressData.is_evolution_active():
		var dlc_data = get_dlc_data_by_id("primal_dread")
		if dlc_data:
			var meca_power: int = dlc_data.get_meca_power(weapon_data)
			var meca_parts: int = get_meca_parts(weapon_data)
			var meca_rank: int = weapon_data.meca_rank

			if other_weapon != null:
				meca_power += dlc_data.get_meca_power(other_weapon)
				meca_parts += get_meca_parts(other_weapon)
				meca_rank = max(meca_rank, other_weapon.meca_rank) as int

			weapon_to_upgrade_into = dlc_data.meca_item(weapon_to_upgrade_into, player_index, true)
			dlc_data.set_meca_parts(weapon_to_upgrade_into, meca_parts)
			weapon_to_upgrade_into.meca_rank = meca_rank
			dlc_data.apply_meca_power(weapon_to_upgrade_into, meca_power)

			
			
			weapon_to_upgrade_into.effects.append_array(modular_effects)

	return weapon_to_upgrade_into


func _merge_modular_effects(modular_effects: Array) -> Array:
	var merged: = []
	var by_key: = {}

	for effect in modular_effects:
		var existing = by_key.get(effect.key_hash)

		if existing == null:
			by_key[effect.key_hash] = effect
			merged.append(effect)
		else:
			existing.value += effect.value

	return merged


func _get_modular_effects(weapon_data: WeaponData) -> Array:
	var modular_effects: = []

	if not weapon_data.is_meca:
		return modular_effects

	for effect in weapon_data.effects:
		if effect is ModularEffect:
			modular_effects.append(effect.duplicate())

	return modular_effects


func is_same_weapon(a: WeaponData, b: WeaponData) -> bool:
	var scaling_stats_are_the_same = false

	if a.stats.scaling_stats.size() == b.stats.scaling_stats.size():
		scaling_stats_are_the_same = true
		for i in a.stats.scaling_stats.size():
			if a.stats.scaling_stats[i][0] == b.stats.scaling_stats[i][0] and a.stats.scaling_stats[i][1] == b.stats.scaling_stats[i][1]:
				continue
			scaling_stats_are_the_same = false

	var effects_are_the_same = false

	if a.effects.size() == b.effects.size():
		effects_are_the_same = true
		for i in a.effects.size():
			if a.effects[i].key_hash == b.effects[i].key_hash and a.effects[i].value == b.effects[i].value:
				continue
			effects_are_the_same = false

	return (
		a.my_id_hash == b.my_id_hash and 
		a.stats.damage == b.stats.damage and 
		a.is_cursed == b.is_cursed and 
		a.is_meca == b.is_meca and 
		a.is_mutant == b.is_mutant and 
		scaling_stats_are_the_same and 
		effects_are_the_same
	)


func is_same_item(a: ItemData, b: ItemData) -> bool:
	if a.my_id != b.my_id:
		return false

	return str(a.serialize()) == str(b.serialize())


func add_backgrounds(p_backgrounds: Array) -> void :
	backgrounds.append_array(p_backgrounds)
	emit_signal("backgrounds_updated")


func remove_backgrounds(p_backgrounds: Array) -> void :
	for p_background in p_backgrounds:
		backgrounds.erase(p_background)
	emit_signal("backgrounds_updated")


func get_background_gradient_color() -> Resource:
	return Utils.get_rand_element(background_colors)


func get_ordered_starting_weapons(starting_weapons: Array) -> Array:
	var new_starting_weapons = []

	for starting_weapon in starting_weapons:
		if starting_weapon.type == WeaponType.MELEE:
			new_starting_weapons.push_back(starting_weapon)

	for starting_weapon in starting_weapons:
		if starting_weapon.type == WeaponType.RANGED:
			new_starting_weapons.push_back(starting_weapon)

	return new_starting_weapons

func get_ordered_starting_items(starting_items: Array) -> Array:
	var new_starting_items = starting_items.duplicate()
	new_starting_items.sort_custom(Sorter, "sort_item_by_tier")
	return new_starting_items

func get_update_data_from_item(item_data: ItemParentData) -> UpdateData:
	if item_data is WeaponData:
		for update_data in update_data_list:
			if update_data.item_set.weapons.has(item_data):
				return update_data
	else:
		for update_data in update_data_list:
			if update_data.item_set.items.has(item_data):
				return update_data
	return null

func get_update_data_by_item_id(item_data: ItemParentData) -> UpdateData:
	for update_data in update_data_list:
		if update_data == null or update_data.item_set == null:
			continue
		var elements: Array = update_data.item_set.weapons if item_data is WeaponData else update_data.item_set.items
		for element in elements:
			if element.my_id_hash == item_data.my_id_hash:
				return update_data
	return null

func get_dlc_data_by_id(id: String) -> DLCData:
	for update_data in update_data_list:
		if update_data.update_type == UpdateData.UpdateType.DLC and update_data.id == id:
			return update_data.dlc_data
	return null

func get_disabled_required_update(character: CharacterData) -> UpdateData:
	if character.required_item_set == "" or ProgressData.has_item_set(character.required_item_set):
		return null
	for update_data in update_data_list:
		if update_data != null and update_data.id == character.required_item_set:
			return update_data
	return null

func get_disabled_required_dlc_stat(item: ItemParentData) -> String:
	if item.required_dlc_stat == "" or ProgressData.active_dlc_stats.has(item.required_dlc_stat):
		return ""
	return item.required_dlc_stat

func get_item_set_from_id(id: String) -> ItemSetData:
	for update_data in update_data_list:
		if id == update_data.id:
			return update_data.item_set
	return null
