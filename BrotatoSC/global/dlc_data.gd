class_name DLCData
extends Resource

export (String) var my_id
var my_id_hash: int = Keys.empty_hash
export (Array, Resource) var groups_in_all_zones
export (Array, Resource) var backgrounds
export (Array, Resource) var entities_items
export (Array, Resource) var effect_scripts = []
export (Array, Resource) var music_tracks
export (Array, Resource) var title_screen_backgrounds
export (Dictionary) var tracked_items
var tracked_items_hash: Dictionary


func _init() -> void :
	
	
	if my_id_hash == Keys.empty_hash:
		call_deferred("_generate_hashes")


func _generate_hashes() -> void :
	my_id_hash = Keys.generate_hash(my_id)


func duplicate(subresources: = false) -> Resource:
	var duplication = .duplicate(subresources)

	if my_id_hash == Keys.empty_hash:
		my_id_hash = Keys.generate_hash(my_id)

	duplication.my_id_hash = self.my_id_hash
	duplication.tracked_items_hash = self.tracked_items_hash.duplicate()

	return duplication


func add_resources():
	_generate_hashes()
	ItemService.add_backgrounds(backgrounds)
	ItemService.title_screen_backgrounds.append_array(title_screen_backgrounds)
	ItemService.entities.append_array(entities_items)
	ItemService.effects.append_array(effect_scripts)

func remove_resources():
	ItemService.remove_backgrounds(backgrounds)

	var _res

	for background in title_screen_backgrounds:
		ItemService.title_screen_backgrounds.erase(background)
	for enemy in entities_items:
		ItemService.entities.erase(enemy)
	for effect_script in effect_scripts:
		ItemService.effects.erase(effect_script)


func update_consumable_to_get(base_consumable_data: ConsumableData) -> ConsumableData:
	return base_consumable_data


func update_item_effects(item: ItemParentData, _player_index: int) -> ItemParentData:
	return item
