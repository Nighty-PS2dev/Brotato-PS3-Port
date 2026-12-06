tool
class_name Effect
extends Resource

enum Sign { POSITIVE, NEGATIVE, NEUTRAL, FROM_VALUE, FROM_ARG, OVERRIDE, EVOLUTION_MECA, EVOLUTION_MUTANT }
enum StorageMethod { SUM, KEY_VALUE, REPLACE , APPEND_KEY, APPEND_KEY_VALUE }

export(String) var key := ""
var key_hash: int = Keys.empty_hash

export(String) var text_key := ""

export(int) var value := 0


export(String) var custom_key := ""
var custom_key_hash: int = Keys.empty_hash


export(StorageMethod) var storage_method = StorageMethod.SUM

export(Sign) var effect_sign := Sign.FROM_VALUE

export(Array, Resource) var custom_args

var curse_factor: float = 0.0
var added_by_mutation := false
var mutation_source_hash: int = Keys.empty_hash
var base_value = 0
var _custom_args_added := false


func duplicate(subresources := false) -> Resource:
	var duplication = .duplicate(subresources)

	if key_hash == Keys.empty_hash and key != "":
		key_hash = Keys.generate_hash(key)

	duplication.key_hash = self.key_hash

	if custom_key_hash == Keys.empty_hash:
		custom_key_hash = Keys.generate_hash(custom_key)

	duplication.custom_key_hash = self.custom_key_hash
	duplication.added_by_mutation = self.added_by_mutation
	duplication.mutation_source_hash = self.mutation_source_hash

	return duplication


static func get_id() -> String:
	return "effect"


func _init() -> void:
	if Engine.editor_hint:
		return  # on ne génère pas les hashes dans l'éditeur


	if custom_key_hash == Keys.empty_hash or key_hash == Keys.empty_hash:
		call_deferred("_generate_hashes")


func _generate_hashes() -> void:
	custom_key_hash = Keys.generate_hash(custom_key)
	key_hash = Keys.generate_hash(key)


func apply(player_index: int) -> void:
	if key_hash == Keys.empty_hash: return

	var effects = RunData.get_player_effects(player_index)
	if storage_method == StorageMethod.KEY_VALUE:
		var effect_items: Array = effects[custom_key_hash]
		for existing_item in effect_items:
			if existing_item[0] == key_hash:
				existing_item[1] += value
				return
		effect_items.push_back([key_hash, value])
	elif storage_method == StorageMethod.APPEND_KEY:
		if not key_hash in effects[custom_key_hash]:
			effects[custom_key_hash].append(key_hash)
	elif storage_method == StorageMethod.APPEND_KEY_VALUE:
		effects[custom_key_hash].append([key_hash, value])
	elif storage_method == StorageMethod.REPLACE:
		base_value = effects[key_hash]
		effects[key_hash] = value
	else:
		effects[key_hash] += get_applied_value(player_index)
	Utils.reset_stat_cache(player_index)


func get_applied_value(player_index: int):
	if key_hash == Keys.stat_evolution_hash and RunData.is_dual_evolution(player_index):
		return abs(value)

	return value


func unapply(player_index: int) -> void:
	if key_hash == Keys.empty_hash: return

	var effects = RunData.get_player_effects(player_index)
	if storage_method == StorageMethod.KEY_VALUE:
		var effect_items: Array = effects[custom_key_hash]
		for i in effect_items.size():
			var effect_item = effect_items[i]
			assert(effect_item[0] is int)
			if effect_item[0] == key_hash:
				effect_item[1] -= value
				if effect_item[1] == 0:
					effect_items.remove(i)
				return
	elif storage_method == StorageMethod.APPEND_KEY:
		effects[custom_key_hash].erase(key_hash)
	elif storage_method == StorageMethod.APPEND_KEY_VALUE:
		var effect_items: Array = effects[custom_key_hash]
		for i in effect_items.size():
			var effect_item = effect_items[i]
			if effect_item[0] == key_hash and int(effect_item[1]) == value:
				effect_items.remove(i)
				return
	elif storage_method == StorageMethod.REPLACE:
		effects[key_hash] = base_value
	else:
		effects[key_hash] -= get_applied_value(player_index)
	Utils.reset_stat_cache(player_index)


func get_text(player_index: int, colored: bool = true) -> String:
	var key_text = key.to_upper() if text_key.length() == 0 else text_key.to_upper()
	var args = get_args(player_index)
	var signs = []

	for i in args:
		signs.push_back(get_sign(effect_sign, get_applied_value(player_index)))

	if key_hash == Keys.stat_evolution_hash and effect_sign == Sign.FROM_VALUE and value != 0:
		var evolution_sign := get_evolution_sign(player_index)
		for i in signs.size():
			signs[i] = evolution_sign

	if not _custom_args_added:
		_add_custom_args()
		_custom_args_added = true

	for custom_arg in custom_args:
		var i = custom_arg.arg_index
		if i >= args.size():
			for j in (i - args.size()) + 1:
				args.push_back("")
				signs.push_back(Sign.NEUTRAL)

		args[i] = get_arg_value(custom_arg, args[i], player_index)
		if args[i] == "no_display" :
			return ""
		signs[i] = get_sign(custom_arg.arg_sign, int(args[i]))
		args[i] = get_formatted(custom_arg.arg_format, args[i], custom_arg.arg_value)

	var text = Text.text(key_text, args, [] if !colored else signs)
	if text == "":
		return text

	return text


func get_icon(_player_index: int) -> Texture:
	var icon : Texture

	var stat_icon : int
	match key_hash :
		Keys.effect_increase_stat_gains_hash, Keys.effect_reduce_stat_gains_hash :
			stat_icon = Keys.generate_hash(get("stat_displayed"))
		Keys.effect_weapon_class_bonus_hash:
			stat_icon = Keys.generate_hash(get("stat_displayed_name"))
		_ :


			stat_icon = key_hash
	match stat_icon :
		Keys.stat_crit_damage_hash :
			stat_icon = Keys.stat_crit_chance_hash
		Keys.stat_damage_hash :
			stat_icon = Keys.stat_percent_damage_hash

	if stat_icon != Keys.empty_hash and stat_icon != Keys.explosion_damage_hash and stat_icon != Keys.xp_gain_hash:
		icon = ItemService.get_stat_small_icon(stat_icon)
	if icon == null :
		return UIService.empty_stat


	return icon


func get_arg_value(custom_arg: CustomArg, p_base_value: String, player_index: int) -> String:
	var from_arg_value = custom_arg.arg_value
	var from_arg_key = custom_arg.arg_key
	var final_value = p_base_value

	if from_arg_value != ArgValue.USUAL:
		match from_arg_value:
			ArgValue.VALUE: final_value = str(value)
			ArgValue.ABS_VALUE: final_value = str(abs(value))
			ArgValue.DIFFICULTY_VALUE:
				if RunData.current_difficulty < int(from_arg_key) and not (key_hash == Keys.stat_fog_visibility_hash and RunData.get_players_effect_bool(Keys.fog_of_war_permanent_hash)):
					final_value = "no_display"
			ArgValue.KEY:
				var arg_key = key if from_arg_key.empty() else from_arg_key
				final_value = str(tr(arg_key.to_upper()))
			ArgValue.UNIQUE_WEAPONS:
				var nb = RunData.get_unique_weapon_ids(player_index).size()
				final_value = str(value * nb)
			ArgValue.ADDITIONAL_WEAPONS:
				var nb = RunData.get_player_weapons_ref(player_index).size()
				final_value = str(value * nb)
			ArgValue.TIER:
				var val = "TIER_I"
				if value == 1: val = "TIER_II"
				elif value == 2: val = "TIER_III"
				elif value == 3: val = "TIER_IV"
				final_value = tr(val)
			ArgValue.SCALING_STAT:



				var show_plus_prefix := false
				assert(key_hash != null and key_hash != Keys.empty_hash)
				final_value = Utils.get_scaling_stat_icon_text(key_hash, value/100.0, show_plus_prefix)
			ArgValue.SCALING_STAT_VALUE:
				final_value = str(WeaponService.sum_scaling_stat_values([[key_hash, value/100.0]], player_index))
			ArgValue.MAX_NB_OF_WAVES:
				final_value = str(RunData.nb_of_waves)
			ArgValue.TIER_IV_WEAPONS:
				var weapons = RunData.get_player_weapons_ref(player_index)
				var nb_tier_iv_weapons = 0
				for weapon in weapons:
					if weapon.tier >= Tier.LEGENDARY:
						nb_tier_iv_weapons += 1
				final_value = str(value * nb_tier_iv_weapons)
			ArgValue.TIER_I_WEAPONS:
				var weapons = RunData.get_player_weapons_ref(player_index)
				var nb_tier_i_weapons = 0
				for weapon in weapons:
					if weapon.tier <= Tier.COMMON:
						nb_tier_i_weapons += 1
				final_value = str(value * nb_tier_i_weapons)
			_: print("wrong value")
	return final_value

func get_arg_value_tool(custom_arg: CustomArg, p_base_value: String, player_index: int) -> String:
	var from_arg_value = custom_arg.arg_value
	var from_arg_key = custom_arg.arg_key
	var final_value = p_base_value

	if from_arg_value != ArgValue.USUAL:
		match from_arg_value:
			ArgValue.VALUE: final_value = str(value)
			ArgValue.ABS_VALUE: final_value = str(abs(value))
			ArgValue.DIFFICULTY_VALUE:
				final_value = p_base_value
			ArgValue.KEY:
				var arg_key = key if from_arg_key.empty() else from_arg_key
				final_value = str(tr(arg_key.to_upper()))
			ArgValue.UNIQUE_WEAPONS:
				var nb = 0
				final_value = str(value * nb)
			ArgValue.ADDITIONAL_WEAPONS:


				var nb = 0
				final_value = str(value * nb)
			ArgValue.TIER:
				var val = "TIER_I"
				if value == 1: val = "TIER_II"
				elif value == 2: val = "TIER_III"
				elif value == 3: val = "TIER_IV"
				final_value = tr(val)
			ArgValue.SCALING_STAT:
				final_value = "??"
			ArgValue.SCALING_STAT_VALUE:
				final_value = str(0)
			ArgValue.MAX_NB_OF_WAVES:
				final_value = str(20)
			ArgValue.TIER_IV_WEAPONS:

				var nb_tier_iv_weapons = 0
				final_value = str(value * nb_tier_iv_weapons)
			ArgValue.TIER_I_WEAPONS:
				var nb_tier_i_weapons = 0
				final_value = str(value * nb_tier_i_weapons)
			_: print("wrong value test")
	return final_value


func get_evolution_sign(player_index: int) -> int:
	if RunData.is_dual_evolution(player_index):
		return Sign.POSITIVE
	return Sign.EVOLUTION_MECA if value > 0 else Sign.EVOLUTION_MUTANT


func get_sign(from_sign: int, from_value: int) -> int:

	var final_sign = from_sign

	if from_sign == Sign.FROM_VALUE:
		final_sign = Sign.POSITIVE if value > 0 else Sign.NEGATIVE if value < 0 else Sign.NEUTRAL
	elif from_sign == Sign.FROM_ARG:
		final_sign = Sign.POSITIVE if from_value > 0 else Sign.NEGATIVE if from_value < 0 else Sign.NEUTRAL
	else:
		final_sign = from_sign

	return final_sign


func get_formatted(from_format: int, from_value: String, base_arg_value: int) -> String:
	var formatted = from_value

	if from_format != Format.USUAL:
		match from_format:
			Format.PERCENT: formatted = str(float(from_value) / 100.0)
			Format.ARG_VALUE_AS_NUMBER: formatted = str(base_arg_value)
			Format.REMOVE_OPERATOR: formatted = from_value.replace("-", "")
			_: print("wrong format")

	return formatted


func get_args(_player_index: int) -> Array:
	var displayed_key = key

	if custom_key == "starting_weapon":
		displayed_key = key.substr(0, key.length() - 2)

	return [str(get_applied_value(_player_index)), tr(displayed_key.to_upper())]

func get_scaling_stats_text_tool(scaling_stats: Array) -> String:
	var names := []

	for scaling_stat in scaling_stats:
		var stat = scaling_stat[0]

		if stat is int:
			stat = Keys.hash_to_string.get(stat, str(stat))

		names.push_back(tr(str(stat).to_upper()))

	return PoolStringArray(names).join(", ")


func get_args_tool() -> Array:
	var displayed_key = key

	if custom_key == "starting_weapon":
		displayed_key = key.substr(0, key.length() - 2)

	return [str(value), tr(displayed_key.to_upper())]

func serialize() -> Dictionary:

	var custom_args_serialized = []

	for custom_arg in custom_args:
		custom_args_serialized.push_back(custom_arg.serialize())

	return {
		"effect_id": get_id(),
		"key": key,
		"custom_key": custom_key,
		"text_key": text_key,
		"storage_method": storage_method,
		"value": str(value),
		"effect_sign": effect_sign,
		"base_value": base_value,
		"curse_factor": curse_factor,
		"added_by_mutation": added_by_mutation,
		"mutation_source_hash": mutation_source_hash,
		"custom_args": custom_args_serialized
	}


func deserialize_and_merge(effect: Dictionary) -> void:
	key = effect.key
	key_hash = Keys.generate_hash(key)
	custom_key = effect.custom_key
	custom_key_hash = Keys.generate_hash(custom_key)
	text_key = effect.text_key
	value = effect.value as int
	effect_sign = effect.effect_sign as int
	storage_method = effect.storage_method as int
	base_value = effect.base_value
	curse_factor = effect.curse_factor if "curse_factor" in effect else 0.0
	added_by_mutation = effect.added_by_mutation if "added_by_mutation" in effect else false
	mutation_source_hash = effect.mutation_source_hash as int if "mutation_source_hash" in effect else Keys.empty_hash

	if "custom_args" in effect:
		var deserialized_custom_args = []
		for serialized_custom_arg in effect.custom_args:
			var deserialized_custom_arg = CustomArg.new()
			deserialized_custom_arg.deserialize_and_merge(serialized_custom_arg)
			deserialized_custom_args.push_back(deserialized_custom_arg)
		custom_args = deserialized_custom_args


func _add_custom_args() -> void:

	return

func _remove_custom_args() -> void:

	return
