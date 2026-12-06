class_name WeaponSelection
extends BaseSelection


var _player_weapons: = []
var _picked_elements: = []

onready var _back_button: Button = $"%BackButton"
onready var _character_panel: ItemPanelUI = $"%CharacterPanelUI"
onready var _item_set_bar: Control = $"%ItemSetBar"
onready var _locked_panel1: Container = $"%LockedPanel1"
onready var _locked_panel2: Container = $"%LockedPanel2"
onready var _locked_panel3: Container = $"%LockedPanel3"
onready var _locked_panel4: Container = $"%LockedPanel4"


func _ready() -> void :
	RunData.menu_selection_back = false;
	_player_weapons.resize(RunData.get_player_count())
	_picked_elements.resize(RunData.get_player_count())

	for player_index in RunData.get_player_count():
		_player_weapons[player_index] = []
		_picked_elements[player_index] = []

	var player_index_0: = 0
	_character_panel.set_data(RunData.players_data[player_index_0].current_character, player_index_0)
	_character_panel.visible = not RunData.is_coop_run

	var inventories = _get_inventories()

	var base_columns = inventories[0].columns

	if RunData.get_player_count() > 1:
		base_columns = 16

	var columns = int(base_columns / RunData.get_player_count())

	for inventory in inventories:
		inventory.columns = columns
		inventory.queue_set_focus_neighbours()

	for margin in [MARGIN_LEFT, MARGIN_TOP]:
		_back_button.set_focus_neighbour(margin, _back_button.get_path_to(_back_button))

	for player_index in RunData.get_player_count():
		if not RunData.player_has_weapon_slots(player_index) and not RunData.player_has_starting_items(player_index):
			
			_set_selected_element(player_index)
			
			var panel = _get_panels()[player_index]
			panel.set_data(RunData.get_player_character(player_index), player_index)
			panel.show()
			
			var inventory_container = _get_inventory_containers()[player_index]
			inventory_container.rect_min_size = Vector2(panel.rect_size.x, 0)

	_background.texture = ZoneService.get_zone_data(RunData.current_zone).ui_background

	_item_set_bar.set_horizontal(RunData.is_coop_run)
	var required_by: = {}
	var required_by_dlc_stat: = {}
	for player_index in RunData.get_player_count():
		var character = RunData.get_player_character(player_index)
		if character.required_item_set != "":
			if not required_by.has(character.required_item_set):
				required_by[character.required_item_set] = []
			required_by[character.required_item_set].push_back(tr(character.name))
		if character.required_dlc_stat != "":
			if not required_by_dlc_stat.has(character.required_dlc_stat):
				required_by_dlc_stat[character.required_dlc_stat] = []
			required_by_dlc_stat[character.required_dlc_stat].push_back(tr(character.name))
	_item_set_bar.set_required_item_sets(required_by, required_by_dlc_stat)

	if RunData.is_coop_run and Utils.on_nintendo_nx_or_ounce:
		
		
		if OS.get_controller_count() <= 1 and OS.get_controller_style(0) == 0:
			_manage_back()
			return


func _on_BackButton_pressed():
	_manage_back()


func _process(_delta: float) -> void :
	if RunData.is_coop_run and Utils.on_nintendo_nx_or_ounce:
		
		
		if OS.get_controller_count() <= 1 and OS.get_controller_style(0) == 0:
			_manage_back()
			return


func _input(event: InputEvent) -> void :
	if not RunData.is_coop_run:
		return

	
	for player_index in RunData.get_player_count():
		if not RunData.player_has_weapon_slots(player_index):
			
			continue
		var panel = _get_panels()[player_index]
		if Utils.is_player_action_pressed(event, player_index, CoopShowCharacterHint.UI_ACTION):
			
			panel.set_data(RunData.get_player_character(player_index), player_index)
			panel.selected = false
		elif Utils.is_player_action_released(event, player_index, CoopShowCharacterHint.UI_ACTION) and _displayed_panel_data_element[player_index] != null:
			
			_display_element_panel_data(_displayed_panel_data_element[player_index], player_index)
			panel.selected = _has_player_selected[player_index]


func _get_unlocked_elements(player_index: int) -> Array:
	var elements_unlocked = []
	var starting_weapons = ItemService.get_ordered_starting_weapons(RunData.get_player_character(player_index).starting_weapons)

	for weapon in starting_weapons:
		if ProgressData.weapons_unlocked.has(weapon.weapon_id_hash):
			elements_unlocked.push_back(weapon.my_id_hash)

	var starting_items = ItemService.get_ordered_starting_items(RunData.get_player_character(player_index).starting_items)
	for item in starting_items:
		if ProgressData.items_unlocked.has(item.my_id_hash):
			elements_unlocked.push_back(item.my_id_hash)

	return elements_unlocked


func _go_back() -> void :
	for player_index in RunData.get_player_count():
		var character = RunData.get_player_character(player_index)
		Utils.last_elt_selected[player_index] = character
		RunData.remove_character(character, player_index)
	RunData.revert_all_selections()
	RunData.menu_selection_back = true

	_change_scene(MenuData.character_selection_scene)


func _get_all_possible_elements(player_index: int) -> Array:
	var character_data = RunData.get_player_character(player_index)
	var elements = []
	elements.append_array(ItemService.get_ordered_starting_weapons(character_data.starting_weapons))
	elements.append_array(ItemService.get_ordered_starting_items(character_data.starting_items))
	return elements


func _get_reward_type() -> int:
	return RewardType.STARTING_WEAPON


func _on_element_pressed(element: InventoryElement, inventory_player_index: int) -> void :
	if _has_player_selected[inventory_player_index]:
		return

	var picked = null

	if element.is_random:
		var available_elements: = []
		for element in displayed_elements[inventory_player_index]:
			if not element.is_locked and _get_item_disabled_update(element) == null and _get_item_disabled_dlc_stat(element) == "":
				available_elements.push_back(element)
		picked = Utils.get_rand_element(available_elements)
	elif element.is_special:
		return
	else:
		picked = element.item

	_player_weapons[inventory_player_index].push_back(picked)
	_picked_elements[inventory_player_index].push_back(element)

	var required_pick_count: = _get_required_pick_count(inventory_player_index)

	if required_pick_count > 1:
		_update_pick_count_label(element, inventory_player_index)

	if _player_weapons[inventory_player_index].size() >= required_pick_count:
		_set_selected_element(inventory_player_index)


func _get_required_pick_count(player_index: int) -> int:
	return 1 + int(RunData.get_player_effect(Keys.extra_starting_weapon_choices_hash, player_index))


func _update_pick_count_label(element: InventoryElement, player_index: int) -> void :
	var count: int = _picked_elements[player_index].count(element)
	element._number_label.text = "x" + str(count) if count > 0 else ""


func _remove_last_pick(player_index: int) -> bool:
	if player_index >= _player_weapons.size() or _player_weapons[player_index].empty():
		return false

	_player_weapons[player_index].pop_back()
	var element = _picked_elements[player_index].pop_back()

	if is_instance_valid(element):
		_update_pick_count_label(element, player_index)

	return true


func _cancel_partial_selection(player_index: int) -> bool:
	return _remove_last_pick(player_index)


func _clear_selected_element(player_index: int) -> void :
	if _has_player_selected[player_index]:
		var _removed = _remove_last_pick(player_index)

	._clear_selected_element(player_index)


func _on_selections_completed() -> void :
	for player_index in _player_weapons.size():
		for element in _player_weapons[player_index]:
			if element is WeaponData:
				var _weapon = RunData.add_weapon(element, player_index, true)
			elif element is ItemData:
				var _item = RunData.add_item(element, player_index, true)

	RunData.add_starting_items_and_weapons()
	_change_scene(MenuData.difficulty_selection_scene)


func _on_element_focused(element: InventoryElement, inventory_player_index: int, displayPanelData: bool = true) -> void :
	._on_element_focused(element, inventory_player_index, displayPanelData)

	var player_index = FocusEmulatorSignal.get_player_index(element)
	if player_index >= 0:
		_clear_selected_element(player_index)

	_update_locked_panel(element, player_index if player_index >= 0 else inventory_player_index)


func _get_wheel_descriptions() -> Array:
	return [_get_panels()[0].get_description_scroll(), _character_panel.get_description_scroll()]


func _get_wheel_grid() -> ScrollContainer:
	return _get_inventory_containers()[0] as ScrollContainer


func _get_locked_panels() -> Array:
	return [_locked_panel1, _locked_panel2, _locked_panel3, _locked_panel4]


func _get_item_disabled_update(item: ItemParentData) -> UpdateData:
	var update_data: UpdateData = ItemService.get_update_data_by_item_id(item)
	if update_data == null or ProgressData.has_item_set(update_data.id):
		return null
	return update_data


func _get_item_disabled_dlc_stat(item: ItemParentData) -> String:
	return ItemService.get_disabled_required_dlc_stat(item) if item is WeaponData else ""


func _clear_unavailable_selection(player_index: int) -> void :
	if player_index >= _player_weapons.size():
		return

	for picked in _player_weapons[player_index]:
		if _get_item_disabled_update(picked) != null or _get_item_disabled_dlc_stat(picked) != "":
			while _remove_last_pick(player_index):
				pass
			_clear_selected_element(player_index)
			return


func _is_locked_elements_displayed() -> bool:
	return false


func _get_inventories() -> Array:
	
	var inventory_containers: = _get_inventory_containers()
	var inventories: = []
	for container in inventory_containers:
		inventories.push_back(container.inventory)
	return inventories
