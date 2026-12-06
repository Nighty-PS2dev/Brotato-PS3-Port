class_name BaseSelection
extends Control

const DISABLED_ICON_MODULATE: = Color(0.5, 0.5, 0.5, 0.5)

export (Texture) var random_icon
export (bool) var add_random_element = true


export (bool) var enable_coop_panels = true

var displayed_elements: = [[], [], [], []]
var _has_player_selected: = [false, false, false, false]
var _displayed_panel_data_element = [null, null, null, null]
var _latest_focused_element: = [null, null, null, null]
var __going_back: = false
var _ignore_next_cancel_release: = false


var _selections_completed_timer: Timer
var _selections_completed_delay: = 0.8

onready var _inventory1: Container = $"%Inventory1"
onready var _inventory2: Container = get_node_or_null("%Inventory2")
onready var _inventory3: Container = get_node_or_null("%Inventory3")
onready var _inventory4: Container = get_node_or_null("%Inventory4")
onready var _panel1: Control = $"%Panel1"
onready var _panel2: Control = $"%Panel2"
onready var _panel3: Control = $"%Panel3"
onready var _panel4: Control = $"%Panel4"
onready var _background: TextureRect = $"%Background"


func _ready() -> void :
	_selections_completed_timer = Timer.new()
	_selections_completed_timer.wait_time = _selections_completed_delay
	_selections_completed_timer.one_shot = true
	_selections_completed_timer.autostart = false
	add_child(_selections_completed_timer)
	var _error_timeout = _selections_completed_timer.connect("timeout", self, "_on_selections_completed_timer_timeout")

	var _e = ProgressData.connect("item_sets_changed", self, "_on_item_sets_changed")

	_init_players()

	var inventories = _get_inventories()
	for i in inventories.size():
		var inventory = inventories[i]
		inventory.connect("element_pressed", self, "_on_element_pressed", [i])
		inventory.connect("element_hovered", self, "_on_element_hovered", [i])
		inventory.connect("element_focused", self, "_on_element_focused", [i])

	var did_set_focus: = [false, false, false, false]
	for player_index in RunData.get_player_count():
		var last_elt = Utils.last_elt_selected[player_index]
		if last_elt == null:
			continue
		var my_id = last_elt.my_id_hash
		var element: = _find_inventory_element_by_id(my_id, player_index)
		if element != null:
			
			Utils.call_deferred("focus_player_control", element, player_index)
			did_set_focus[player_index] = true
	Utils.reset_last_elt_selected()

	for player_index in RunData.get_player_count():
		if did_set_focus[player_index]:
			continue
		var inventory = inventories[player_index % inventories.size()]
		if inventory.get_child_count() == 0:
			continue
		var element = inventory.get_child(0)
		Utils.call_deferred("focus_player_control", element, player_index)


func _input(event: InputEvent) -> void :
	if _scroll_with_mouse_wheel(event):
		return

	for player_index in RunData.get_player_count():
		if not Utils.is_player_cancel_pressed(event, player_index):
			continue

		if _has_player_selected[player_index]:
			_clear_selected_element(player_index)
			return

		if _cancel_partial_selection(player_index):
			_ignore_next_cancel_release = true
			return

	if event.is_action_released("ui_cancel"):
		if _ignore_next_cancel_release:
			_ignore_next_cancel_release = false
			return

		if _can_go_back_with_ui_cancel():
			_manage_back()
			return


func _init_players() -> void :
	
	_set_base_ui_player_count(RunData.get_player_count(), RunData.is_coop_run, true)


func _get_unlocked_elements(_player_index: int) -> Array:
	return []


func _cancel_partial_selection(_player_index: int) -> bool:
	return false


func _get_all_possible_elements(_player_index: int) -> Array:
	return []


func _get_displayed_elements(possible_elements: Array, unlocked_elements: Array) -> Array:
	var result: = []
	for element in possible_elements:
		var new_element = element.duplicate()

		new_element.is_locked = not unlocked_elements.has(new_element.my_id_hash)

		if not _is_locked_elements_displayed() and new_element.is_locked:
			continue

		result.push_back(new_element)

	return result


func _set_base_ui_player_count(count: int, is_coop_run: bool, initialize: bool = false) -> void :
	if count == 0 or not is_coop_run:
		
		for player_index in CoopService.UI_MAX_PLAYER_COUNT:
			_clear_selected_element(player_index)

	if not enable_coop_panels:
		count = 1

	var panels: = _get_panels()
	for i in range(panels.size()):
		var panel = panels[i]
		
		if count == 0:
			panel.visible = false
		if i >= count:
			
			panel.visible = false
		panel.player_color_index = i if is_coop_run and enable_coop_panels else - 1

	var inventories = _get_inventories()
	var inventory_containers = _get_inventory_containers()
	for i in range(inventories.size()):
		var inventory = inventories[i]
		var container = inventory_containers[i]

		var was_visible = container.visible
		container.visible = i < count

		var inventory_appeared: bool = container.visible and ( not was_visible or not is_coop_run or initialize)
		if inventory_appeared:
			var possible_elements = _get_all_possible_elements(i)
			var unlocked_elements = _get_unlocked_elements(i)
			displayed_elements[i] = _get_displayed_elements(possible_elements, unlocked_elements)
			inventory.clear_elements()
			if possible_elements.size() > 1 and add_random_element:
				inventory.add_special_element(random_icon, true)
			inventory.set_elements(displayed_elements[i], false, false)

		inventory.mouse_focus_enabled = container.visible and not is_coop_run

	_refresh_item_set_requirements()


func _set_selected_element(p_player_index: int) -> void :
	if _has_player_selected[p_player_index]:
		return

	_get_panels()[p_player_index].selected = RunData.is_coop_run
	_has_player_selected[p_player_index] = true

	for player_index in RunData.get_player_count():
		if not _has_player_selected[player_index]:
			return

	
	if RunData.is_coop_run and RunData.get_player_count() <= 1:
		return

	
	CoopService.listening_for_inputs = false

	if RunData.is_coop_run:
		_selections_completed_timer.start()
	else:
		_on_selections_completed()


func _on_selections_completed_timer_timeout() -> void :
	_on_selections_completed()


func _clear_selected_element(player_index: int) -> void :
	_get_panels()[player_index].selected = false
	_has_player_selected[player_index] = false
	_selections_completed_timer.stop()


func _display_element_panel_data(element: InventoryElement, player_index: int) -> void :
	_displayed_panel_data_element[player_index] = element
	var panel = _get_panels()[player_index]
	if element.is_random:
		panel.set_custom_data("RANDOM", element.get_inventory_icon())
	else:
		panel.set_data(element.item, player_index)


func _manage_back() -> void :
	if not __going_back:
		__going_back = true
		_go_back()


func _go_back() -> void :
	pass


func _can_go_back_with_ui_cancel() -> bool:
	
	return not RunData.play_mode != RunData.PlayMode.SOLO


func _on_element_pressed(_element: InventoryElement, _inventory_player_index: int) -> void :
	pass


func _on_element_hovered(element: InventoryElement, inventory_player_index: int) -> void :
	_on_element_focused(element, inventory_player_index)


func _on_element_focused(element: InventoryElement, inventory_player_index: int, displayPanelData: bool = true) -> void :
	var player_index = FocusEmulatorSignal.get_player_index(element)
	
	
	if player_index < 0:
		player_index = inventory_player_index

	var panel = _get_panels()[player_index]
	if element.is_random:
		if displayPanelData:
			panel._show_random()
		panel.visible = true
	else:
		panel.visible = not element.is_special

	_latest_focused_element[player_index] = element
	if panel.visible and displayPanelData:
		_display_element_panel_data(element, player_index)


func _on_selections_completed() -> void :
	
	pass


func _set_initial_focus() -> void :
	
	pass


func _get_reward_type() -> int:
	return RewardType.CHARACTER


func _is_locked_elements_displayed() -> bool:
	return true


func _get_inventory_containers() -> Array:
	var containers: = [_inventory1]
	for inventory in [_inventory2, _inventory3, _inventory4]:
		if inventory != null:
			containers.push_back(inventory)
	return containers


func _get_wheel_descriptions() -> Array:
	return []


func _get_wheel_grid() -> ScrollContainer:
	return null


func _scroll_with_mouse_wheel(event: InputEvent) -> bool:
	if RunData.is_coop_run or not event is InputEventMouseButton or not event.pressed:
		return false

	var direction: = 0.0
	if event.button_index == BUTTON_WHEEL_UP:
		direction = - 1.0
	elif event.button_index == BUTTON_WHEEL_DOWN:
		direction = 1.0
	else:
		return false

	var mouse_position: = get_global_mouse_position()
	var descriptions: = _get_wheel_descriptions()

	for description in descriptions:
		if description.is_visible_in_tree() and description.get_global_rect().has_point(mouse_position):
			return false

	var candidates: = []
	var grid: = _get_wheel_grid()

	if grid != null and grid.is_visible_in_tree() and grid.get_global_rect().has_point(mouse_position):
		if not descriptions.empty() and _is_mouse_over_element(mouse_position):
			candidates.push_back(descriptions[0])
		candidates.push_back(grid)
		for i in range(1, descriptions.size()):
			candidates.push_back(descriptions[i])
	else:
		candidates.append_array(descriptions)
		if grid != null:
			candidates.push_back(grid)

	for scroll in candidates:
		if _can_scroll_vertically(scroll):
			scroll.scroll_vertical += direction * ItemDescription.MOUSE_SCROLL_STEP
			get_tree().set_input_as_handled()
			return true

	return false


func _is_mouse_over_element(mouse_position: Vector2) -> bool:
	for inventory in _get_inventories():
		for element in inventory.get_children():
			if element is InventoryElement and element.is_visible_in_tree() and element.get_global_rect().has_point(mouse_position):
				return true
	return false


func _can_scroll_vertically(scroll: ScrollContainer) -> bool:
	return scroll.is_visible_in_tree() and scroll.scroll_vertical_enabled and scroll.get_v_scrollbar().max_value > scroll.rect_size.y


func _get_locked_panels() -> Array:
	return []


func _get_item_disabled_update(_item: ItemParentData) -> UpdateData:
	return null


func _clear_unavailable_selection(_player_index: int) -> void :
	pass


func _get_element_disabled_update(element: InventoryElement) -> UpdateData:
	if element.is_random or element.item == null or element.item.is_locked:
		return null
	return _get_item_disabled_update(element.item)


func _get_item_disabled_dlc_stat(_item: ItemParentData) -> String:
	return ""


func _get_element_disabled_dlc_stat(element: InventoryElement) -> String:
	if element.is_random or element.item == null or element.item.is_locked:
		return ""
	return _get_item_disabled_dlc_stat(element.item)


func _is_element_disabled(element: InventoryElement) -> bool:
	return _get_element_disabled_update(element) != null or _get_element_disabled_dlc_stat(element) != ""


func _get_item_set_required_text_key(item: ItemParentData) -> String:
	if item is CharacterData:
		return "ITEM_SET_REQUIRED_FOR_CHARACTER"
	if item is WeaponData:
		return "ITEM_SET_REQUIRED_FOR_WEAPON"
	return "ITEM_SET_REQUIRED_FOR_ITEM"


func _get_dlc_stat_required_text_key(item: ItemParentData) -> String:
	if item is WeaponData:
		return "DLC_STAT_REQUIRED_FOR_WEAPON"
	return "DLC_STAT_REQUIRED_FOR_CHARACTER"


func _update_locked_panel(element: InventoryElement, player_index: int) -> void :
	var locked_panels: = _get_locked_panels()
	if player_index < 0 or player_index >= locked_panels.size():
		return

	var locked_panel = locked_panels[player_index]
	locked_panel.visible = not element.is_random and element.is_special
	if not locked_panel.visible:
		return

	locked_panel.player_color_index = player_index if RunData.is_coop_run else - 1

	var required_update: = _get_element_disabled_update(element)
	var required_dlc_stat: = _get_element_disabled_dlc_stat(element)
	if required_update != null:
		locked_panel.set_description(Text.text(_get_item_set_required_text_key(element.item), [tr(required_update.name)]))
	elif required_dlc_stat != "":
		locked_panel.set_description(Text.text(_get_dlc_stat_required_text_key(element.item), [tr(("stat_" + required_dlc_stat).to_upper())]))
	else:
		locked_panel.set_element(element.item, _get_reward_type())


func _refresh_item_set_requirements() -> void :
	for inventory in _get_inventories():
		for element in inventory.get_children():
			if not element is InventoryElement:
				continue
			var disabled: = _is_element_disabled(element)
			if disabled == element.get_meta("disabled_by_item_set", false):
				continue
			element.set_meta("disabled_by_item_set", disabled)
			element.is_special = disabled
			element._icon.modulate = DISABLED_ICON_MODULATE if disabled else Color.white


func _on_item_sets_changed() -> void :
	_refresh_item_set_requirements()

	for player_index in RunData.get_player_count():
		_clear_unavailable_selection(player_index)

		var element = _latest_focused_element[player_index]
		if is_instance_valid(element):
			_get_panels()[player_index].visible = element.is_random or not element.is_special
			_update_locked_panel(element, player_index)


func _get_inventories() -> Array:
	
	return _get_inventory_containers()


func _get_panels() -> Array:
	return [_panel1, _panel2, _panel3, _panel4]


func _get_focus_emulator(player_index: int) -> FocusEmulator:
	return get_node("FocusEmulator%s" % (player_index + 1)) as FocusEmulator


func _find_inventory_element_by_id(my_id: int, player_index: int) -> InventoryElement:
	var inventories = _get_inventories()
	var inventory = inventories[player_index % inventories.size()]
	for child in inventory.get_children():
		if child.is_special:
			continue
		if child.item.my_id_hash == my_id:
			return child
	return null



func _change_scene(path: String) -> void :
	var _error = get_tree().change_scene(path)
