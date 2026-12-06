tool
class_name ExportItemSet
extends Reference

const ITEM_SET_FOLDER_PATH = "res://updates/item_sets/"

const WEAPON_SETS_KEY = "__weapon_sets"

const TRANSLATIONS_CSV_PATH = "res://resources/translations/translations.csv"

const CHALLENGE_SERVICE_SCENE_PATH = "res://singletons/challenge_service.tscn"
const BASE_GAME_SET_ID = "base_game_set"

static func _translate(key: String, translations: Array) -> String:
	for translation in translations:
		var message = translation.get_message(key)
		if message != "" and message != key:
			return message
	return key






static func _is_callable(effect: Effect) -> bool:
	var script = effect.get_script()
	return script != null and script.is_tool()

static func _translate_arg(arg, translations: Array):
	if not arg is String:
		return arg

	var text: String = arg

	if text.find(", ") != - 1:
		var parts: Array = text.split(", ")
		for i in parts.size():
			parts[i] = _translate_arg(parts[i], translations)
		return PoolStringArray(parts).join(", ")

	if text.length() < 2 or text != text.to_upper():
		return arg

	var first: String = text.substr(0, 1)
	if first < "A" or first > "Z":
		return arg

	return _translate(text, translations)


static func get_text(effect: Effect, translations: Array) -> String:
	var key_text = effect.key.to_upper() if effect.text_key.length() == 0 else effect.text_key.to_upper()

	if not _is_callable(effect):
		return myText(key_text, [], [], translations)

	var args = []
	if effect.has_method("get_args_tool"):
		args = effect.get_args_tool()
	elif effect.has_method("get_args"):
		args = effect.get_args(0)

	for i in args.size():
		args[i] = _translate_arg(args[i], translations)

	var signs = []

	for i in args:
		signs.push_back(get_sign(effect, effect.effect_sign, effect.value))

	if "_custom_args_added" in effect and not effect._custom_args_added:
		effect._add_custom_args()
		effect._custom_args_added = true

	for custom_arg in effect.custom_args:
		var i = custom_arg.arg_index
		if i >= args.size():
			for j in (i - args.size()) + 1:
				args.push_back("")
				signs.push_back(Sign.NEUTRAL)

		args[i] = effect.get_arg_value_tool(custom_arg, args[i], 0)
		if args[i] == "no_display":
			return ""
		if args[i] == null:
			args[i] = ""
		args[i] = _translate_arg(args[i], translations)
		signs[i] = effect.get_sign(custom_arg.arg_sign, int(args[i]))
		args[i] = effect.get_formatted(custom_arg.arg_format, args[i], custom_arg.arg_value)

	var text = myText(key_text, args, signs, translations)

	if effect._custom_args_added:
		effect._remove_custom_args()
		effect._custom_args_added = false

	if text == "":
		return text

	return text

static func get_sign(effect: Effect, from_sign: int, from_value: int) -> int:

	var final_sign = from_sign

	if from_sign == Sign.FROM_VALUE:
		final_sign = Sign.POSITIVE if effect.value > 0 else Sign.NEGATIVE if effect.value < 0 else Sign.NEUTRAL
	elif from_sign == Sign.FROM_ARG:
		final_sign = Sign.POSITIVE if from_value > 0 else Sign.NEGATIVE if from_value < 0 else Sign.NEUTRAL
	else:
		final_sign = from_sign

	return final_sign

static func myText(key: String, args: Array, arg_signs: Array, translations: Array) -> String:

	if key == "[EMPTY]":
		return ""

	var text = _translate(key, translations)
	var before = ""
	var after = ""
	var sign_for_all_args = Sign.NEUTRAL
	var add_arg_front = false

	if args.size() > arg_signs.size() and arg_signs.size() > 0:
		sign_for_all_args = arg_signs[0]

	var args_needing_op = Text.get_args_needing_operator(key.to_lower())
	var args_needing_percent = Text.get_args_needing_percent(key.to_lower())

	
	if args_needing_op.has(0) and _translate(key.to_upper(), translations).find("{0}") == - 1:
		add_arg_front = true

	
	if add_arg_front:
		text = "{0} " + text


	if key == "ENEMY_DAMAGE_HP_INCREASE":
		arg_signs.clear()
		text = "[color=#" + Utils.SECONDARY_FONT_COLOR.to_html() + "]" + _translate("MENU_ENEMY_DAMAGE", translations) + ": [/color]" + "[color=" + Utils.NEG_COLOR_STR + "]" + text + "[/color]"
	elif key == "EFFECT_ENEMY_HEALTH":
		arg_signs.clear()
		text = "[color=#" + Utils.SECONDARY_FONT_COLOR.to_html() + "]" + _translate("MENU_ENEMY_HEALTH", translations) + ": [/color]" + "[color=" + Utils.NEG_COLOR_STR + "]" + text + "[/color]"
	elif key == "EFFECT_ENEMY_SPEED":
		arg_signs.clear()
		text = "[color=#" + Utils.SECONDARY_FONT_COLOR.to_html() + "]" + _translate("MENU_ENEMY_SPEED", translations) + ": [/color]" + "[color=" + Utils.NEG_COLOR_STR + "]" + text + "[/color]"
	elif key == "INFLATION_MODIFIER":
		text = ""
		return text

	for i in args.size():
		var checked_sign = sign_for_all_args

		if arg_signs.size() > 0:
			checked_sign = arg_signs[i]

		if checked_sign == Sign.POSITIVE:
			before = "[color=#" + Color.green.to_html() + "]"
			after = "[/color]"
		elif checked_sign == Sign.NEGATIVE:
			before = "[color=#" + Color.red.to_html() + "]"
			after = "[/color]"
		elif checked_sign == Sign.OVERRIDE:
			before = "[color=#" + Color.violet.to_html() + "]"
			after = "[/color]"
		elif checked_sign == Sign.NEUTRAL:
			before = ""
			after = ""

		text = text.replace("{" + str(i) + "}", before + get_value(args[i], args_needing_op.has(i), args_needing_percent.has(i)) + after)

	return text

static func get_value(value: String, add_operators: bool, add_percent: bool) -> String:
	if add_operators:
		value = get_operator(value) + value

	if add_percent:
		value = value + "%"

	return value

static func get_operator(value: String) -> String:
	return "+" if int(value) >= 0 else ""



static func _load_translations_from_csv() -> Translation:
	var translation: = Translation.new()
	translation.locale = "en"

	var file: = File.new()
	if file.open(TRANSLATIONS_CSV_PATH, File.READ) != OK:
		printerr("Impossible d'ouvrir " + TRANSLATIONS_CSV_PATH)
		return translation

	var _header = file.get_csv_line()

	while not file.eof_reached():
		var line = file.get_csv_line()
		if line.size() < 2 or line[0] == "":
			continue
		translation.add_message(line[0], line[1].c_unescape())

	file.close()

	return translation


static func convert_item_set_to_dict() -> Dictionary:
	var _translations: = []
	_translations.push_back(_load_translations_from_csv())

	var data = {}
	var weapon_sets = {}

	var dir = Directory.new()
	var err = dir.open(ITEM_SET_FOLDER_PATH)
	if err != OK:
		printerr("Impossible d'ouvrir le dossier : " + ITEM_SET_FOLDER_PATH)
		return data

	dir.list_dir_begin(true, true)

	var item_set_paths = []
	while true:
		var file_name = dir.get_next()
		if file_name == "":
			break

		if dir.current_is_dir():
			continue

		if file_name.ends_with(".import"):
			file_name = file_name.get_basename()
		if not (file_name.ends_with(".tres") or file_name.ends_with(".res")):
			continue

		item_set_paths.append(file_name)

	dir.list_dir_end()

	var item_sets = []
	for path in item_set_paths:
		var item_set: ItemSetData = load(ITEM_SET_FOLDER_PATH + path) as ItemSetData
		if item_set == null:
			printerr("Échec du chargement : " + path)
			continue
		data[item_set.my_id] = {"items": [], "weapons": [], "characters": [], "challenges": []}
		for item in item_set.items:
			data[item_set.my_id]["items"].append(_convert_item_to_dict(item, _translations))

		if item_set.weapons != null:
			for weapon in item_set.weapons:
				data[item_set.my_id]["weapons"].append(_convert_weapon_to_dict(weapon, _translations))
				_collect_weapon_sets(weapon, weapon_sets, _translations)

		if item_set.characters != null:
			for character in item_set.characters:
				data[item_set.my_id]["characters"].append(_convert_character_to_dict(character, _translations))

		var challenges: Array = item_set.challenges if item_set.challenges != null else []
		if item_set.my_id == BASE_GAME_SET_ID:
			challenges = _load_base_game_challenges() + challenges
		for challenge in challenges:
			data[item_set.my_id]["challenges"].append(_convert_challenge_to_dict(challenge, _translations))

		
		
		if item_set is PrimalDreadItemSetData:
			for item in item_set.meca_items:
				data[item_set.my_id]["items"].append(_convert_item_to_dict(item, _translations, "meca"))
			for item in item_set.mutant_items:
				data[item_set.my_id]["items"].append(_convert_item_to_dict(item, _translations, "mutant"))
			for item in item_set.evolution_items:
				data[item_set.my_id]["items"].append(_convert_item_to_dict(item, _translations, "both"))

	data[WEAPON_SETS_KEY] = weapon_sets

	return data


static func _collect_weapon_sets(weapon: Resource, weapon_sets: Dictionary, translations: Array) -> void :
	if weapon.sets == null:
		return

	for weapon_set in weapon.sets:
		var set_name: String = _translate(weapon_set.name.to_upper(), translations)
		if weapon_sets.has(set_name):
			continue
		weapon_sets[set_name] = _convert_weapon_set_to_dict(weapon_set, set_name, translations)


static func _convert_weapon_set_to_dict(weapon_set: Resource, set_name: String, translations: Array) -> Dictionary:
	var bonuses: = []
	var set_bonuses: Array = weapon_set.set_bonuses if weapon_set.set_bonuses != null else []

	for i in set_bonuses.size():
		var effects: = []
		for effect in set_bonuses[i]:
			var text: String = get_text(effect, translations)
			if text != "":
				effects.append(text)
		bonuses.append({"nb_weapons": i + 2, "effects": effects})

	return {
		"id": weapon_set.my_id, 
		"name": set_name, 
		"bonuses": bonuses
	}

static func _convert_item_to_dict(item: Resource, translations: Array, evolution_side: String = "") -> Dictionary:
	
	
	var icon_path: = ""
	if item.icon != null:
		icon_path = item.icon.resource_path.replace("res://", "")
	else:
		printerr("Icône manquante sur l'item : %s (%s)" % [item.my_id, item.resource_path])

	var data = {
		"id": item.my_id, 
		"name": _translate(item.name.to_upper(), translations), 
		"tier": item.tier, 
		"base_cost": item.value, 
		"max_number": item.max_nb, 
		"tags": [], 
		"unlocked_by_default": item.unlocked_by_default, 
		"evolution_side": evolution_side, 
		"effects": [], 
		"icon": icon_path
	}

	for tag in item.tags:
		data["tags"].append(tag)

	for effect in item.effects:
		if effect.text_key == "[EMPTY]":
			continue
		elif effect.text_key != "":
			data["effects"].append(get_text(effect, translations))
		else:
			data["effects"].append(get_text(effect, translations))

	return data



static func _convert_character_to_dict(character: Resource, translations: Array) -> Dictionary:
	var data = _convert_item_to_dict(character, translations)

	data["starting_weapons"] = _collect_ids(character.starting_weapons)
	data["starting_items"] = _collect_ids(character.starting_items)
	data["wanted_tags"] = _copy_strings(character.wanted_tags)
	data["banned_items"] = _copy_strings(character.banned_items)
	data["banned_item_groups"] = _copy_strings(character.banned_item_groups)
	data["banned_upgrades"] = _copy_strings(character.banned_upgrades)
	data["banned_meca_stats"] = _copy_strings(character.banned_meca_stats)

	return data




static func _collect_ids(resources: Array) -> Array:
	var ids: = []

	if resources == null:
		return ids

	for resource in resources:
		if resource == null:
			continue
		ids.append(resource.my_id)

	return ids


static func _copy_strings(values: Array) -> Array:
	var result: = []

	if values == null:
		return result

	for value in values:
		result.append(value)

	return result


static func _load_base_game_challenges() -> Array:
	var scene: PackedScene = load(CHALLENGE_SERVICE_SCENE_PATH)
	if scene == null:
		printerr("Impossible de charger " + CHALLENGE_SERVICE_SCENE_PATH)
		return []

	var state: = scene.get_state()
	for i in state.get_node_property_count(0):
		if state.get_node_property_name(0, i) == "challenges":
			return state.get_node_property_value(0, i).duplicate()

	return []


static func _fill_args(text: String, args: Array) -> String:
	for i in args.size():
		text = text.replace("{" + str(i) + "}", str(args[i]))
	return text


static func _convert_challenge_to_dict(challenge: Resource, translations: Array) -> Dictionary:
	var icon_path: = ""
	if challenge.icon != null:
		icon_path = challenge.icon.resource_path.replace("res://", "")
	else:
		printerr("Icône manquante sur le challenge : %s (%s)" % [challenge.my_id, challenge.resource_path])

	var desc_args: = []
	if challenge.name.begins_with("CHARACTER_"):
		desc_args.append(_translate(challenge.name, translations))
	else:
		desc_args.append(str(challenge.value))
		desc_args.append(_translate(challenge.stat.to_upper(), translations))
		for arg in challenge.additional_args:
			desc_args.append(_translate(str(arg), translations))

	return {
		"id": challenge.my_id, 
		"name": _fill_args(_translate(challenge.name, translations), [str(challenge.number)]), 
		"description": _fill_args(_translate(challenge.description, translations), desc_args), 
		"value": challenge.value, 
		"number": challenge.number, 
		"stat": challenge.stat, 
		"icon": icon_path, 
		"reward": _convert_challenge_reward(challenge, translations)
	}


static func _convert_challenge_reward(challenge: Resource, translations: Array) -> Dictionary:
	var result = {
		"type": ChallengeData.RewardType.keys()[challenge.reward_type].to_lower(), 
		"id": "", 
		"name": "", 
		"icon": ""
	}

	var reward = challenge.reward
	if reward == null:
		return result

	result["id"] = reward.my_id
	if reward.name != "":
		result["name"] = _fill_args(_translate(reward.name.to_upper(), translations), [str(reward.value)])
	if reward.icon != null:
		result["icon"] = reward.icon.resource_path.replace("res://", "")

	return result


static func _get_animation_duration(stats: Resource, is_ranged: bool) -> float:
	if is_ranged:
		return stats.recoil_duration * 2.0

	if stats.attack_duration > 0.0:
		return stats.attack_duration

	var range_factor: float = max(0.0, stats.max_range / 70.0)
	var atk_duration: float = MeleeShootingData.BASE_ATK_DURATION + range_factor * 0.15

	return atk_duration / 2.0 + MeleeShootingData.BASE_ATK_DURATION + stats.recoil_duration


static func _convert_weapon_to_dict(weapon: Resource, translations: Array) -> Dictionary:
	var icon_path: = ""
	if weapon.icon != null:
		icon_path = weapon.icon.resource_path.replace("res://", "")
	else:
		printerr("Icône manquante sur l'arme : %s (%s)" % [weapon.my_id, weapon.resource_path])

	var stats = weapon.stats
	if stats == null:
		printerr("Stats manquantes sur l'arme : %s" % weapon.my_id)
		return {"id": weapon.my_id, "name": weapon.my_id, "tier": 0, "base_cost": 0, "icon": icon_path}

	
	
	var is_ranged: bool = stats is RangedWeaponStats

	var data = {
		"id": weapon.my_id, 
		
		"weapon_id": weapon.weapon_id, 
		"name": _translate(weapon.name.to_upper(), translations), 
		"tier": weapon.tier, 
		"base_cost": weapon.value, 
		"unlocked_by_default": weapon.unlocked_by_default, 
		"type": "ranged" if is_ranged else "melee", 
		"weapon_sets": [], 
		"damage": stats.damage, 
		"cooldown": stats.cooldown, 
		"crit_chance": stats.crit_chance, 
		"crit_damage": stats.crit_damage, 
		"min_range": stats.min_range, 
		"max_range": stats.max_range, 
		"knockback": stats.knockback, 
		"lifesteal": stats.lifesteal, 
		"scaling_stats": _convert_scaling_stats(stats.scaling_stats), 
		"effects": [], 
		"icon": icon_path
	}

	data["recoil_duration"] = stats.recoil_duration
	data["animation_duration"] = _get_animation_duration(stats, is_ranged)
	data["additional_cooldown_every_x_shots"] = stats.additional_cooldown_every_x_shots
	data["additional_cooldown_multiplier"] = stats.additional_cooldown_multiplier

	if is_ranged:
		data["nb_projectiles"] = stats.nb_projectiles
		data["projectile_spread"] = stats.projectile_spread
		data["piercing"] = stats.piercing
		data["bounce"] = stats.bounce
		data["projectile_speed"] = stats.projectile_speed
	else:
		data["attack_type"] = "sweep" if stats.attack_type == MeleeWeaponStats.AttackType.SWEEP else "thrust"
		data["alternate_attack_type"] = stats.alternate_attack_type
		data["deal_dmg_on_return"] = stats.deal_dmg_on_return
		data["attack_duration"] = stats.attack_duration

	if weapon.sets != null:
		for weapon_set in weapon.sets:
			data["weapon_sets"].append(_translate(weapon_set.name.to_upper(), translations))

	for effect in weapon.effects:
		if effect.text_key == "[EMPTY]":
			continue
		data["effects"].append(get_text(effect, translations))

	return data





static func _convert_scaling_stats(scaling_stats: Array) -> Array:
	var result: = []

	for scaling_stat in scaling_stats:
		if scaling_stat.size() < 2:
			continue

		var stat_name = scaling_stat[0]
		if stat_name is int:
			stat_name = Keys.hash_to_string[stat_name] if Keys.hash_to_string.has(stat_name) else str(stat_name)

		result.append([stat_name, scaling_stat[1]])

	return result


static func _save_json_to_file(data: Dictionary, file_path: String):
	var file = File.new()
	if file.open(file_path, File.WRITE) == OK:
		file.store_string(JSON.print(data, "\t"))
		file.close()
		print("JSON exporté vers : ", file_path)
	else:
		printerr("Erreur lors de l'export JSON")
