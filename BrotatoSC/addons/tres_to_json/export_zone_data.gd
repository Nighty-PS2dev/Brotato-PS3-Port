tool
class_name ExportZoneData
extends Reference


const CRASH_ZONE_DATA_PATH = "res://zones/zone_1_crash/zone_crash_data.tres"
const ABYSS_ZONE_DATA_PATH = "res://zones/zone_2_abyss/zone_abyss_data.tres"
const JUNGLE_ZONE_DATA_PATH = "res://zones/zone_3_jungle/zone_jungle_data.tres"

const PROGRESS_DATA_SCRIPT_PATH = "res://singletons/progress_data.gd"
const COOP_SERVICE_SCRIPT_PATH = "res://singletons/coop_service.gd"
const COOP_SERVICE_SCENE_PATH = "res://singletons/coop_service.tscn"
const UNIT_SCRIPT_PATH = "res://entities/units/unit/unit.gd"



const DIFFICULTY_DATA_PATHS = [
	"res://items/difficulties/0/difficulty_0.tres", 
	"res://items/difficulties/1/difficulty_1.tres", 
	"res://items/difficulties/2/difficulty_2.tres", 
	"res://items/difficulties/3/difficulty_3.tres", 
	"res://items/difficulties/4/difficulty_4.tres", 
	"res://items/difficulties/5/difficulty_5.tres", 
	"res://items/difficulties/6-Nightmare/difficulty_6.tres", 
]


const DANGER_KEYS = ["danger_enemy_health", "danger_enemy_damage", "danger_enemy_speed"]



const DEFAULT_NB_OF_WAVES = 20


static func _convert_all_zone_to_dct() -> Dictionary:
	var crash_zone_data = load(CRASH_ZONE_DATA_PATH) as ZoneData
	var abyss_zone_data = load(ABYSS_ZONE_DATA_PATH) as ZoneData
	var jungle_zone_data = load(JUNGLE_ZONE_DATA_PATH) as ZoneData

	
	
	var units: = {}

	var data = {
		"meta": _convert_meta(), 
		"units": units, 
		"crash_zone": _convert_zone_data_to_dict(crash_zone_data, units), 
		"abyss_zone": _convert_zone_data_to_dict(abyss_zone_data, units), 
		"jungle_zone": _convert_zone_data_to_dict(jungle_zone_data, units)
	}

	print("Unités distinctes exportées : ", units.size())

	return data


static func _convert_meta() -> Dictionary:
	return {
		"version": _get_script_constant(PROGRESS_DATA_SCRIPT_PATH, "VERSION", ""), 
		"nb_of_waves": DEFAULT_NB_OF_WAVES, 
		"difficulties": _convert_difficulties(), 
		"coop": _convert_coop_factors()
	}


static func _get_script_constant(script_path: String, constant_name: String, default_value):
	var script: = load(script_path) as GDScript
	if script == null:
		printerr("Échec du chargement du script : " + script_path)
		return default_value
	return script.get_script_constant_map().get(constant_name, default_value)


static func _convert_difficulties() -> Dictionary:
	var difficulties = {}

	for path in DIFFICULTY_DATA_PATHS:
		var difficulty_data = load(path) as DifficultyData
		if difficulty_data == null:
			printerr("Échec du chargement de la difficulté : " + path)
			continue

		var modifiers = {}
		for danger_key in DANGER_KEYS:
			modifiers[danger_key] = 0

		for effect in difficulty_data.effects:
			if DANGER_KEYS.has(effect.key):
				modifiers[effect.key] += effect.value

		difficulties[str(difficulty_data.value)] = modifiers

	return difficulties


static func _convert_coop_factors() -> Dictionary:
	var coop = {
		"enemies_per_player": 0.0, 
		"health_per_player": 0.0, 
		"damage_per_player": 0.0, 
		"materials_factor": _get_script_constant(COOP_SERVICE_SCRIPT_PATH, "ADDITIONAL_MATERIALS_FACTOR", 0.0)
	}

	
	
	var packed_scene: = load(COOP_SERVICE_SCENE_PATH) as PackedScene
	if packed_scene == null:
		printerr("Échec du chargement de la scène : " + COOP_SERVICE_SCENE_PATH)
		return coop

	var exported_names = {
		"additional_enemies_per_coop_player": "enemies_per_player", 
		"additional_enemy_health_per_coop_player": "health_per_player", 
		"additional_enemy_damage_per_coop_player": "damage_per_player"
	}

	var state: = packed_scene.get_state()
	for i in state.get_node_property_count(0):
		var property_name: String = state.get_node_property_name(0, i)
		if exported_names.has(property_name):
			coop[exported_names[property_name]] = state.get_node_property_value(0, i)

	return coop


static func _convert_zone_data_to_dict(zone_data: ZoneData, units: Dictionary) -> Dictionary:
	var waves = []
	for wave in zone_data.waves_data:
		waves.append(_convert_wave_data(wave, units))

	var data = {
		"id": zone_data.my_id, 
		"name": zone_data.name, 
		"dlc_id": zone_data.dlc_id, 
		"unlocked_by_default": zone_data.unlocked_by_default, 
		"width": zone_data.width, 
		"height": zone_data.height, 
		
		
		"groups_data_in_all_waves": _convert_groups(zone_data.groups_data_in_all_waves, units), 
		"loot_alien_groups": _convert_groups(zone_data.loot_alien_groups, units), 
		
		"horde_groups": _convert_groups(zone_data.horde_groups, units), 
		
		
		"bosses": _convert_enemy_data_array(zone_data.bosses, units), 
		"elites": _convert_enemy_data_array(zone_data.elites, units), 
		"meca_elites": _convert_enemy_data_array(zone_data.meca_elites, units), 
		"mutant_elites": _convert_enemy_data_array(zone_data.mutant_elites, units), 
		"waves": waves
	}

	return data


static func _convert_enemy_data_array(enemy_data_array: Array, units: Dictionary) -> Array:
	var result = []

	for enemy_data in enemy_data_array:
		result.append({
			"id": enemy_data.my_id, 
			"zone_id": enemy_data.zone_id, 
			"unit_id": _register_unit(enemy_data.scene, units)
		})

	return result


static func _convert_groups(groups_data: Array, units: Dictionary) -> Array:
	var result = []

	for group_data in groups_data:
		result.append(_convert_group_data(group_data, units))

	return result


static func _convert_resource_array(resources: Array) -> Array:
	var result = []
	for resource in resources:
		if resource is Resource:
			result.append(_convert_resource_to_dict(resource))
	return result


static func _convert_wave_data(wave_resource: Resource, units: Dictionary) -> Dictionary:
	
	var data = {
		"wave_duration": wave_resource.wave_duration, 
		"max_enemies": wave_resource.max_enemies, 
		"groups_data": []
	}

	for group_data in wave_resource.groups_data:
		data["groups_data"].append(_convert_group_data(group_data, units))

	return data


static func _convert_group_data(group_data_resource: Resource, units: Dictionary) -> Dictionary:

	var data = {
		"spawn_chance": group_data_resource.spawn_chance, 
		"spawn_timing": group_data_resource.spawn_timing, 
		"repeating": group_data_resource.repeating, 
		"repeating_interval": group_data_resource.repeating_interval, 
		"reduce_repeating_interval": group_data_resource.reduce_repeating_interval, 
		"min_repeating_interval": group_data_resource.min_repeating_interval, 
		"area": group_data_resource.area, 
		"spawn_dist_away_from_edges": group_data_resource.spawn_dist_away_from_edges, 
		"spawn_edge_of_map": group_data_resource.spawn_edge_of_map, 
		"spawn_at_player_vertically": group_data_resource.spawn_at_player_vertically, 
		"wave_units_data": [], 
		"is_neutral": group_data_resource.is_neutral, 
		"is_boss": group_data_resource.is_boss, 
		"is_horde": group_data_resource.is_horde, 
		"is_loot": group_data_resource.is_loot, 
		"prevent_if_elite": group_data_resource.prevent_if_elite, 
		"prevent_if_horde": group_data_resource.prevent_if_horde, 
		"min_difficulty": group_data_resource.min_difficulty, 
		"max_difficulty": group_data_resource.max_difficulty, 
		"min_wave": group_data_resource.min_wave, 
		"max_wave": group_data_resource.max_wave
	}

	for unit_data in group_data_resource.wave_units_data:
		data["wave_units_data"].append(_convert_unit_data(unit_data, units))

	return data


static func _convert_unit_data(unit_data_resource: Resource, units: Dictionary) -> Dictionary:
	var unit_id: = _register_unit(unit_data_resource.unit_scene, units)

	var data = {
		"type": unit_data_resource.type, 
		
		
		"unit_scene_name": unit_data_resource.unit_scene_name, 
		"unit_id": unit_id, 
		"min_number": unit_data_resource.min_number, 
		"max_number": unit_data_resource.max_number, 
		"spawn_chance": unit_data_resource.spawn_chance, 
		"additional_min_distance_from_player": unit_data_resource.additional_min_distance_from_player
	}

	
	data["gold"] = units[unit_id]["value"] if units.has(unit_id) else 0

	return data




static func _register_unit(unit_scene: PackedScene, units: Dictionary) -> String:
	if unit_scene == null:
		return ""

	
	
	var unit_id: String = unit_scene.resource_path.replace("res://", "")

	if unit_id == "":
		printerr("Scène ignorée, elle n'a pas de resource_path")
		return ""

	if units.has(unit_id):
		return unit_id

	
	
	var instance = unit_scene.instance()

	if instance == null:
		printerr("Échec de l'instanciation : " + unit_scene.resource_path)
		return ""

	if not instance is Unit:
		printerr("Scène ignorée, ce n'est pas une Unit : " + unit_scene.resource_path)
		instance.queue_free()
		return ""

	var stats: Stats = instance.stats

	if stats == null:
		printerr("Unit sans stats : " + unit_scene.resource_path)
		instance.queue_free()
		return ""

	units[unit_id] = {
		"unit_scene_name": unit_scene.resource_path.get_file(), 
		"class": _get_unit_class(instance), 
		"health": stats.health, 
		"health_increase_each_wave": stats.health_increase_each_wave, 
		"damage": stats.damage, 
		"damage_increase_each_wave": stats.damage_increase_each_wave, 
		"armor": stats.armor, 
		"armor_increase_each_wave": stats.armor_increase_each_wave, 
		"speed": stats.speed, 
		"speed_randomization": stats.speed_randomization, 
		"attack_cd": stats.attack_cd, 
		"knockback_resistance": stats.knockback_resistance, 
		"value": stats.value, 
		"custom_gold_value": _overrides_get_stats_value(instance), 
		"gold_spread": stats.gold_spread, 
		"can_drop_consumables": stats.can_drop_consumables, 
		"always_drop_consumables": stats.always_drop_consumables, 
		"base_drop_chance": stats.base_drop_chance, 
		"item_drop_chance": stats.item_drop_chance
	}

	instance.queue_free()

	return unit_id






static func _overrides_get_stats_value(instance: Node) -> bool:
	
	
	
	var script: = instance.get_script() as GDScript

	while script != null and script.resource_path != UNIT_SCRIPT_PATH:
		if _get_script_source(script).find("func get_stats_value") != - 1:
			return true
		script = script.get_base_script()

	return false


static func _get_script_source(script: GDScript) -> String:
	if script.source_code != "":
		return script.source_code

	var file: = File.new()
	if file.open(script.resource_path, File.READ) != OK:
		printerr("Lecture impossible : " + script.resource_path)
		return ""

	var source: = file.get_as_text()
	file.close()

	return source


static func _get_unit_class(unit: Unit) -> String:
	
	if unit is Boss:
		return "Boss"
	if unit is Enemy:
		return "Enemy"
	if unit is Neutral:
		return "Neutral"
	return "Unit"


static func _convert_resource_to_dict(resource: Resource) -> Dictionary:
	
	var dict = {}
	for property in resource.get_property_list():
		var name = property.name
		dict[name] = resource.get(name)
	return dict


static func _get_texture_path(texture: Texture) -> String:
	if texture:
		return texture.resource_path
	return ""


static func _save_json_to_file(data: Dictionary, file_path: String):
	var file = File.new()
	if file.open(file_path, File.WRITE) == OK:
		file.store_string(JSON.print(data, "\t"))
		file.close()
		print("JSON exporté vers : ", file_path)
	else:
		printerr("Erreur lors de l'export JSON")
