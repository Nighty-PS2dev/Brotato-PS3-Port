class_name Shop
extends BaseShop

onready var _title = $"%Title"
onready var _endless_button = $"%EndlessButton"
onready var _go_button = $"%GoButton"
onready var _stat_popup: StatPopup = $"%StatPopup"
onready var _stats_container: StatsContainer
onready var _block_background = $Content / BlockBackground

var focus_before_pause: Control


func _ready() -> void :
	_title.text = tr("MENU_SHOP") + " (" + Text.text("WAVE", [str(RunData.current_wave)]) + ")"

	_stats_container.update_player_stats(0)
	_popup_manager.connect_stats_container(_stats_container)

	_popup_manager.add_stat_popup(_stat_popup, 0)
	_popup_manager.connect_shop_items_container(_get_shop_items_container(0))

	_background.texture = ZoneService.get_zone_data(RunData.current_zone).ui_background

	_set_popup_block(false)

	_update_endless_button()


func _update_endless_button() -> void :
	_endless_button.visible = RunData.should_show_endless_button()
	var boss_icon = null
	var button_below_stats = _go_button
	if _endless_button.visible:
		_get_elite_container(0).hide()
		_get_elite_info_panel(0).hide()
		boss_icon = ItemService.get_icon(Keys.icon_two_bosses_hash if RunData.current_difficulty >= 5 else Keys.icon_boss_hash)
		button_below_stats = _endless_button
	for button in [_endless_button, _go_button]:
		button.icon = boss_icon
		button.expand_icon = true
		button.icon_align = Button.ALIGN_RIGHT
	_go_button.focus_neighbour_top = _endless_button.get_path() if _endless_button.visible else NodePath()
	_stats_container.focus_neighbour_bottom = button_below_stats.get_path()
	_stats_container.set_focus_neighbours()


func _input(event: InputEvent) -> void :
	if event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down") or event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		_update_shop_items_focus_neighbours()
	if event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down"):
		enable_shop_buttons_focus()
	if event.is_action_released("ui_cancel"):
		if _block_background.visible and not _get_item_popup(0).is_choosing_meca_upgrade():
			_set_popup_block(false)


func _update_shop_items_focus_neighbours() -> void :
	var shop_items: Array = _get_shop_items_container(0)._shop_items
	var rows_by_item: = []
	for shop_item in shop_items:
		rows_by_item.append(shop_item.get_focus_rows())

	var last_item_index: = shop_items.size() - 1
	var reroll_button: = _get_reroll_button(0)
	var weapons_elements: Control = _get_gear_container(0).weapons_container._elements

	for item_index in shop_items.size():
		var rows: Array = rows_by_item[item_index]
		for row_index in rows.size():
			var row: Array = rows[row_index]
			for control_index in row.size():
				var control: Control = row[control_index]

				var left = row[control_index - 1] if control_index > 0 else _get_row_end_in_next_item(rows_by_item, item_index, row_index, - 1)
				var right = row[control_index + 1] if control_index < row.size() - 1 else _get_row_end_in_next_item(rows_by_item, item_index, row_index, 1)
				if right == null:
					right = _go_button

				var top = _get_closest_in_next_row(rows, row_index, - 1, control)
				if top == null and item_index == last_item_index:
					top = reroll_button

				var bottom = _get_closest_in_next_row(rows, row_index, 1, control)
				if bottom == null and item_index == last_item_index:
					bottom = weapons_elements

				_set_focus_neighbour(control, MARGIN_LEFT, left)
				_set_focus_neighbour(control, MARGIN_RIGHT, right)
				_set_focus_neighbour(control, MARGIN_TOP, top)
				_set_focus_neighbour(control, MARGIN_BOTTOM, bottom)

	var reroll_bottom: Control = null
	for item_index in range(last_item_index, - 1, - 1):
		reroll_bottom = _get_closest_in_next_row(rows_by_item[item_index], - 1, 1, reroll_button)
		if reroll_bottom != null:
			break
	_set_focus_neighbour(reroll_button, MARGIN_BOTTOM, reroll_bottom)


func _get_row_end_in_next_item(rows_by_item: Array, item_index: int, row_index: int, direction: int) -> Control:
	var next_index: = item_index + direction
	while next_index >= 0 and next_index < rows_by_item.size():
		var row: Array = rows_by_item[next_index][row_index]
		if not row.empty():
			return row[0] if direction > 0 else row[row.size() - 1]
		next_index += direction
	return null


func _get_closest_in_next_row(rows: Array, row_index: int, direction: int, from: Control) -> Control:
	var next_index: = row_index + direction
	while next_index >= 0 and next_index < rows.size():
		if not rows[next_index].empty():
			var from_x: = from.rect_global_position.x + from.rect_size.x / 2
			var closest: Control = null
			for control in rows[next_index]:
				var x: float = control.rect_global_position.x + control.rect_size.x / 2
				if closest == null or abs(x - from_x) < abs(closest.rect_global_position.x + closest.rect_size.x / 2 - from_x):
					closest = control
			return closest
		next_index += direction
	return null


func _set_focus_neighbour(control: Control, margin: int, neighbour: Control) -> void :
	control.set_focus_neighbour(margin, control.get_path_to(neighbour) if neighbour != null else NodePath(""))


func on_paused() -> void :
	focus_before_pause = get_focus_owner()
	.on_paused()


func on_unpaused() -> void :
	if focus_before_pause:
		focus_before_pause.grab_focus()
	else:
		_go_button.grab_focus()

	.on_unpaused()


func disable_shop_buttons_focus() -> void :
	_get_shop_items_container(0).disable_shop_buttons_focus()


func enable_shop_buttons_focus() -> void :
	_get_shop_items_container(0).enable_shop_buttons_focus()


func disable_shop_lock_buttons_focus() -> void :
	_get_shop_items_container(0).disable_shop_lock_buttons_focus()


func enable_shop_lock_buttons_focus() -> void :
	_get_shop_items_container(0).enable_shop_lock_buttons_focus()


func _on_EndlessButton_pressed() -> void :
	RunData.is_endless_run = true
	_on_GoButton_pressed(0)


func _on_element_focused(element: InventoryElement, player_index: int) -> void :
	._on_element_focused(element, player_index)

	
	disable_shop_buttons_focus()
	disable_shop_lock_buttons_focus()

	
	_stats_container.disable_focus()


func _on_element_unfocused(element: InventoryElement, player_index: int) -> void :
	._on_element_unfocused(element, player_index)

	
	enable_shop_buttons_focus()


func _on_element_pressed(element: InventoryElement, player_index: int, popup_focused: bool) -> void :
	
	if _focused_shop_item[player_index] != null:
		_focused_shop_item[player_index]._can_be_selected(false)

	._on_element_pressed(element, player_index, popup_focused)
	if popup_focused:
		_set_popup_block(true)
	else:
		_on_player_focus_lost(0)


func _on_item_combine_button_pressed(weapon_data: WeaponData, player_index: int) -> void :
	_set_popup_block(false)
	._on_item_combine_button_pressed(weapon_data, player_index)

	if _focused_shop_item[player_index] != null:
		_focused_shop_item[player_index]._can_be_selected()


func _on_item_meca_upgrade_selected(weapon_data: WeaponData, upgraded_weapon: WeaponData, player_index: int) -> void :
	_set_popup_block(false)
	._on_item_meca_upgrade_selected(weapon_data, upgraded_weapon, player_index)

	if _focused_shop_item[player_index] != null:
		_focused_shop_item[player_index]._can_be_selected()


func _on_item_discard_button_pressed(weapon_data: WeaponData, player_index: int) -> void :
	_set_popup_block(false)
	._on_item_discard_button_pressed(weapon_data, player_index)

	if _focused_shop_item[player_index] != null:
		_focused_shop_item[player_index]._can_be_selected()


func _on_item_cancel_button_pressed(item_data: ItemParentData, player_index: int) -> void :
	_set_popup_block(false)
	._on_item_cancel_button_pressed(item_data, player_index)

	if _focused_shop_item[player_index] != null:
		_focused_shop_item[player_index]._can_be_selected()


func on_shop_item_focused(shop_item: ShopItem) -> void :
	.on_shop_item_focused(shop_item)
	_stats_container.disable_focus()



func _find_nodes() -> void :
	if _stats_container != null:
		return
	_stats_container = get_node("%StatsContainer") as StatsContainer


func _update_stats_ui(_player_index: = - 1) -> void :
	_stats_container.update_player_stats(0)


func _get_shop_items_container(_player_index: int) -> ShopItemsContainer:
	return get_node("%ShopItemsContainer") as ShopItemsContainer


func _get_gear_container(_player_index: int) -> PlayerGearContainer:
	return get_node("%GearContainer") as PlayerGearContainer


func _get_gold_label(_player_index: int) -> Control:
	return get_node("%GoldLabel") as Control


func _get_stat_popup(_player_index: int) -> StatPopup:
	return _stat_popup


func _get_meca_parts_ui(_player_index: int) -> Control:
	return get_node("%MecaPartsUI") as Control


func _get_meca_parts_label(_player_index: int) -> Control:
	return get_node("%MecaPartsLabel") as Control


func _get_reroll_button(_player_index: int) -> Control:
	return get_node("%RerollButton") as Control


func _set_popup_block(blocked: bool) -> void :
	_block_background.visible = blocked

	var reroll_button: = _get_reroll_button(0)

	if reroll_button != null:
		reroll_button.set_process_input( not blocked)

		if blocked:
			reroll_button.cancel_loading()


func _get_go_button(_player_index: int) -> Control:
	return get_node("%GoButton") as Control


func _get_item_popup(_player_index: int) -> ItemPopup:
	return get_node("%ItemPopup") as ItemPopup


func _get_elite_info_panel(_player_index: int) -> EliteInfoPanel:
	return get_node("%EliteInfoPanel") as EliteInfoPanel


func _get_elite_container(_player_index: int) -> Container:
	return get_node("%EliteContainer") as Container
