class_name ItemPopup
extends BasePopup

signal item_discard_button_pressed(item_data)
signal item_cancel_button_pressed(item_data)
signal item_combine_button_pressed(item_data)
signal item_meca_upgrade_selected(item_data, upgraded_weapon)
signal meca_upgrade_choice_toggled(choosing)


export (bool) var buttons_enabled = false setget _set_buttons_enabled
func _set_buttons_enabled(value: bool) -> void :
	buttons_enabled = value
	if is_inside_tree():
		_update_button_visibilities()


var player_index: = 0 setget _set_player_index
func _set_player_index(value: int) -> void :
	player_index = value

var item_steals: = 0

onready var _panel = $"%ItemPanelUI"
onready var _combine_button = $"%CombineButton"
onready var _upgrade_button = get_node_or_null("%UpgradeButton")
onready var _effect_choice_container = get_node_or_null("%EffectChoiceContainer")
onready var _effect_button_0 = get_node_or_null("%EffectButton0")
onready var _effect_button_1 = get_node_or_null("%EffectButton1")
onready var _discard_button = $"%DiscardButton"
onready var _recycle_value_display = get_node_or_null("%RecycleValueDisplay")
onready var _meca_upgrade_value_display = get_node_or_null("%MecaUpgradeValueDisplay")
onready var _recycle_progress = get_node_or_null("%RecycleProgress")
onready var _cancel_button = $"%CancelButton"
onready var _synergy_container = $"%SynergyContainer"
onready var _tags_container = $"%TagsContainer"
onready var _last_wave_info_container = $"%LastWaveInfoContainer"

var _item_data: ItemParentData = null
var _focused: = false
var _is_inventory_element: = false
var _pending_upgrade: WeaponData = null
var _upgrade_preview_cache: = {}
var _recycle_button_held: = false
var _recycle_hold_id: = 0


func _ready() -> void :
	_set_buttons_enabled(buttons_enabled)

	var last_wave_dmg_stylebox = _last_wave_info_container._panel_container.get_stylebox("panel").duplicate()
	last_wave_dmg_stylebox.border_color = Color(0.3, 0.3, 0.3)
	_last_wave_info_container._panel_container.add_stylebox_override("panel", last_wave_dmg_stylebox)

	for synergy_panel in _synergy_container.get_children():
		synergy_panel.add_stylebox_override("panel", last_wave_dmg_stylebox)

	set_process_input(false)

	if _recycle_progress != null:
		_recycle_progress.modulate = Color(ProgressData.settings.color_negative)

	var _error = _discard_button.connect("button_down", self, "_on_DiscardButton_button_down")
	_error = _discard_button.connect("button_up", self, "_on_DiscardButton_button_up")

	if _upgrade_button != null:
		_error = _upgrade_button.connect("focus_entered", self, "_show_upgrade_preview")
		_error = _upgrade_button.connect("mouse_entered", self, "_show_upgrade_preview")
		_error = _upgrade_button.connect("focus_exited", self, "_hide_upgrade_preview")
		_error = _upgrade_button.connect("mouse_exited", self, "_hide_upgrade_preview")

func ignore_mouse_outside_card() -> void :
	mouse_filter = MOUSE_FILTER_IGNORE
	_ignore_mouse($VBoxContainer)


func _ignore_mouse(control: Control) -> void :
	control.mouse_filter = MOUSE_FILTER_IGNORE
	for child in control.get_children():
		if child is Control:
			_ignore_mouse(child)


func display_element(element: InventoryElement) -> void :
	display_item_data(element.item, element, true)


func display_item_data(item_data: ItemParentData, attachment: Control, is_inventory_element: = false) -> void :
	_item_data = item_data
	_attachment = attachment
	_is_inventory_element = is_inventory_element
	_panel.set_data(item_data, player_index)
	set_synergies_text(item_data)
	set_tags_text(item_data)

	_last_wave_info_container.hide()
	if is_inventory_element and item_data is WeaponData and item_data.dmg_dealt_last_wave != 0:
		_last_wave_info_container.display(Text.text("DAMAGE_DEALT_LAST_WAVE", [Text.get_formatted_number(item_data.dmg_dealt_last_wave)], [Sign.POSITIVE]))
	elif is_inventory_element and item_data is ItemData and "item_builder_turret" in item_data.my_id:
		
		
		var tracked_id: int = item_data.my_id_hash

		
		if RunData.tracked_item_effects[player_index][item_data.my_id_hash] == 0:
			var turret_lvl = item_data.my_id.trim_prefix("item_builder_turret_") as int

			if turret_lvl > 0:
				tracked_id = Keys.item_builder_turret_n_hash[turret_lvl - 1]

		_last_wave_info_container.display(Text.text("DAMAGE_DEALT_LAST_WAVE", [Text.get_formatted_number(RunData.tracked_item_effects[player_index][tracked_id])], [Sign.POSITIVE]))

	_update_button_visibilities()

	var stylebox_color = _panel.get_stylebox("panel").duplicate()
	ItemService.change_panel_stylebox_from_tier(stylebox_color, item_data.tier, true, get_node_or_null("%frame"))
	_panel.add_stylebox_override("panel", stylebox_color)

	show()
	set_pos_from(attachment, _panel)


func set_synergies_text(item_data: ItemParentData) -> void :
	_synergy_container.set_synergies_text(item_data, player_index)


func set_synergies_visible(visible: bool) -> void :
	_synergy_container.visible = visible


func set_tags_text(item_data: ItemParentData) -> void :
	_tags_container.set_tags_text(item_data, player_index)


func set_tags_visible(visible: bool) -> void :
	_tags_container.visible = visible


func _input(event: InputEvent) -> void :
	if _focused and Utils.is_player_cancel_pressed(event, player_index):
		if _pending_upgrade == null:
			emit_signal("item_cancel_button_pressed", _item_data)
		get_viewport().set_input_as_handled()


func _notification(what):
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		if not RunData.is_coop_run:
			set_process_input(is_visible_in_tree())


func focus() -> void :
	_focused = true
	
	_update_button_visibilities()
	assert (_cancel_button.visible)
	_cancel_button.grab_focus()


func hide(_player_index: = - 1) -> void :
	.hide(_player_index)
	_focused = false
	_cancel_recycle_hold()
	
	_update_button_visibilities()


func cancel() -> void :
	if visible:
		_on_CancelButton_pressed()


func is_choosing_meca_upgrade() -> bool:
	return _pending_upgrade != null


func _update_button_visibilities() -> void :
	_cancel_pending_upgrade()

	var buttons: = [_combine_button, _discard_button, _cancel_button]

	if _upgrade_button != null:
		buttons.push_back(_upgrade_button)

	if _item_data == null or not should_show_buttons(_item_data, _focused):
		for button in buttons:
			button.hide()
			button.focus_mode = FOCUS_NONE
		return
	for button in buttons:
		button.show()
		
		
		button.focus_mode = FOCUS_ALL if _focused else FOCUS_NONE
	_combine_button.visible = RunData.can_combine(_item_data, player_index)

	if _upgrade_button != null:
		_upgrade_button.visible = should_show_meca_upgrade()

		if _upgrade_button.visible:
			_update_upgrade_button_text()

	var base_recycling_value = _item_data.value
	var specific_recycling_price_factor = 1.0

	for specific_item_price in RunData.get_player_effect(Keys.specific_items_price_hash, player_index):
		assert (specific_item_price[0] is int)
		if Keys.hash_to_string[specific_item_price[0]] in _item_data.my_id:
			specific_recycling_price_factor = specific_item_price[1]
			break

	base_recycling_value *= specific_recycling_price_factor
	if RunData.get_player_effect_bool(Keys.fog_of_war_permanent_hash, player_index):
		base_recycling_value = 0
		_discard_button.text = tr("MENU_BURN")

		if _recycle_value_display != null:
			_recycle_value_display.hide()
	else:
		var recycling_value: int = ItemService.get_recycling_value(RunData.current_wave, base_recycling_value, player_index, _item_data is WeaponData)

		if _recycle_value_display != null:
			_recycle_value_display.update_button(tr("MENU_RECYCLE"), recycling_value, ItemService.get_meca_parts(_item_data))
		else:
			_discard_button.text = tr("MENU_RECYCLE") + " (+" + str(recycling_value) + ")"

	if RunData.get_player_effect_bool(Keys.lock_current_weapons_hash, player_index):
		_combine_button.hide()
		_discard_button.hide()

	_update_button_focus_neighbours()


func _update_button_focus_neighbours() -> void :
	var visible_buttons: = []

	for button in [_combine_button, _upgrade_button, _discard_button, _cancel_button]:
		if button != null and button.visible:
			visible_buttons.push_back(button)

	visible_buttons.sort_custom(self, "_is_above_in_container")

	for i in visible_buttons.size():
		var button: Control = visible_buttons[i]
		var above: Control = visible_buttons[i - 1] if i > 0 else button
		var below: Control = visible_buttons[i + 1] if i < visible_buttons.size() - 1 else button
		button.focus_neighbour_top = button.get_path_to(above)
		button.focus_neighbour_bottom = button.get_path_to(below)


func _is_above_in_container(a: Control, b: Control) -> bool:
	return a.get_index() < b.get_index()


func will_show_buttons_when_focused(item_data: ItemParentData) -> bool:
	return should_show_buttons(item_data, true)


func should_show_buttons(item_data: ItemParentData, focused: bool) -> bool:
	
	return buttons_enabled and item_data is WeaponData and ( not RunData.is_coop_run or focused)


func _get_popup_width_factor() -> float:
	
	return 0.8


func _on_DiscardButton_pressed() -> void :
	if not _requires_recycle_hold():
		_recycle()
	elif RunData.is_coop_run:
		_start_recycle_hold()


func _recycle() -> void :
	emit_signal("item_discard_button_pressed", _item_data)
	_focused = false


func _requires_recycle_hold() -> bool:
	return ProgressData.settings.holding_button and _recycle_progress != null


func _on_DiscardButton_button_down() -> void :
	if _requires_recycle_hold() and not RunData.is_coop_run:
		_start_recycle_hold()


func _start_recycle_hold() -> void :
	_cancel_recycle_hold()
	_recycle_button_held = true
	var hold_id: = _recycle_hold_id
	var held_item = _item_data

	while true:
		_recycle_progress.value += 0.025
		yield(get_tree(), "physics_frame")

		if hold_id != _recycle_hold_id:
			return

		if not _recycle_button_held or _item_data != held_item or not is_visible_in_tree():
			_cancel_recycle_hold()
			return

		if _recycle_progress.value >= 1:
			break

	_cancel_recycle_hold()
	_recycle()


func _on_DiscardButton_button_up() -> void :
	if not RunData.is_coop_run:
		_recycle_button_held = false


func handle_recycle_hold_release(event: InputEvent) -> void :
	if _recycle_button_held and Utils.is_player_action_released(event, player_index, "ui_accept"):
		_recycle_button_held = false


func _cancel_recycle_hold() -> void :
	_recycle_hold_id += 1
	_recycle_button_held = false

	if _recycle_progress != null:
		_recycle_progress.value = 0


func _on_CancelButton_pressed() -> void :
	if _pending_upgrade != null:
		return

	emit_signal("item_cancel_button_pressed", _item_data)
	_focused = false


func get_meca_upgrade_cost() -> int:
	if not _item_data is WeaponData:
		return 0

	var dlc_data = ItemService.get_dlc_data_by_id("primal_dread")

	return dlc_data.get_meca_upgrade_cost(_item_data) if dlc_data != null else 0


func can_meca_upgrade() -> bool:
	if not has_meca_upgrade_ui() or not ItemService.can_weapon_be_mechanized(_item_data):
		return false

	if not ProgressData.is_evolution_active():
		return false

	var cost: int = get_meca_upgrade_cost()

	return cost > 0 and RunData.get_player_meca_parts(player_index) >= cost


func should_show_meca_upgrade() -> bool:
	if can_meca_upgrade():
		return true

	if not has_meca_upgrade_ui() or not ItemService.can_weapon_be_mechanized(_item_data):
		return false

	if not ProgressData.is_evolution_active():
		return false

	return _item_data.is_meca and get_meca_upgrade_cost() > 0


func _update_upgrade_button_text() -> void :
	var cost: = get_meca_upgrade_cost()
	var forced_color = null if can_meca_upgrade() else Color(ProgressData.settings.color_negative)

	if _meca_upgrade_value_display != null:
		_meca_upgrade_value_display.update_button(tr("MENU_UPGRADE_MECA"), cost, forced_color)
		return

	_upgrade_button.text = Text.text("MENU_UPGRADE_MECA", [str(cost)])

	for color_name in ["font_color", "font_color_hover", "font_color_focus", "font_color_pressed"]:
		if forced_color == null:
			_upgrade_button.remove_color_override(color_name)
		else:
			_upgrade_button.add_color_override(color_name, forced_color)


func has_meca_upgrade_ui() -> bool:
	return _upgrade_button != null


func _cancel_pending_upgrade() -> void :
	var was_choosing: = _pending_upgrade != null
	_pending_upgrade = null

	if was_choosing:
		emit_signal("meca_upgrade_choice_toggled", false)

	if _effect_choice_container != null:
		_effect_choice_container.visible = false
		_update_button_focus_neighbours()


func _get_effect_options(weapon: WeaponData) -> Array:
	var options: = []

	for effect in weapon.effects:
		if effect is EffectOption:
			options.push_back(effect)

	return options


func _get_upgrade_preview() -> WeaponData:
	var source_id: = _item_data.get_instance_id()

	if _upgrade_preview_cache.has(source_id):
		return _upgrade_preview_cache[source_id]

	var dlc_data = ItemService.get_dlc_data_by_id("primal_dread")

	if dlc_data == null:
		return null

	var preview: WeaponData = dlc_data.meca_item(_item_data, player_index)

	if _get_effect_options(preview).size() < 2:
		return null

	_upgrade_preview_cache[source_id] = preview

	return preview


func _show_upgrade_preview() -> void :
	if _pending_upgrade != null or not visible or not should_show_meca_upgrade() or not _upgrade_button.visible:
		return

	var preview: = _get_upgrade_preview()

	if preview != null:
		_display_upgrade_preview(preview)


func _hide_upgrade_preview() -> void :
	if _pending_upgrade != null or not visible or _item_data == null:
		return

	_panel.set_data(_item_data, player_index)
	set_pos_from(_attachment, _panel)


func _display_upgrade_preview(preview: WeaponData) -> void :
	var displayed: WeaponData = preview.duplicate()
	var displayed_effects: = []

	for effect in preview.effects:
		if not effect is EffectOption:
			displayed_effects.push_back(effect)

	displayed.effects = displayed_effects
	displayed.stats_compare_to = _item_data
	_panel.set_data(displayed, player_index)
	set_pos_from(_attachment, _panel)


func _on_UpgradeButton_pressed() -> void :
	if not can_meca_upgrade():
		return

	var preview: = _get_upgrade_preview()

	if preview == null:
		_cancel_pending_upgrade()
		return

	_display_upgrade_preview(preview)
	_pending_upgrade = preview
	emit_signal("meca_upgrade_choice_toggled", true)
	var options: = _get_effect_options(_pending_upgrade)

	_effect_button_0.set_material_icon(options[0].get_icon(player_index))
	_effect_button_0.set_text("+" + str(options[0].value))
	_effect_button_1.set_material_icon(options[1].get_icon(player_index))
	_effect_button_1.set_text("+" + str(options[1].value))

	for button in [_combine_button, _upgrade_button, _discard_button, _cancel_button]:
		if button != null:
			button.hide()

	_effect_choice_container.visible = true

	for button in [_effect_button_0, _effect_button_1]:
		var other_button: Control = _effect_button_1 if button == _effect_button_0 else _effect_button_0
		button.focus_mode = FOCUS_ALL if _focused else FOCUS_NONE
		button.focus_neighbour_left = button.get_path_to(other_button)
		button.focus_neighbour_right = button.get_path_to(other_button)
		button.focus_neighbour_top = button.get_path_to(button)
		button.focus_neighbour_bottom = button.get_path_to(button)
		button.focus_next = button.get_path_to(other_button)
		button.focus_previous = button.get_path_to(other_button)

	if _focused:
		_effect_button_0.grab_focus()


func _select_upgrade_effect(index: int) -> void :
	if _pending_upgrade == null:
		_update_button_visibilities()
		return

	var upgraded = DLC2Data.change_effect_option_to_modular_effect(_pending_upgrade, index)
	var source = _item_data

	_cancel_pending_upgrade()
	_focused = false

	emit_signal("item_meca_upgrade_selected", source, upgraded)


func _on_EffectButton0_pressed() -> void :
	_select_upgrade_effect(0)


func _on_EffectButton1_pressed() -> void :
	_select_upgrade_effect(1)


func _on_CombineButton_pressed() -> void :
	emit_signal("item_combine_button_pressed", _item_data)
	_focused = false
