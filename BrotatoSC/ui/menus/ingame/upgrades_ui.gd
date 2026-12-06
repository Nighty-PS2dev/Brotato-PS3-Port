class_name UpgradesUI
extends Control

signal options_processed
signal upgrade_selected(upgrade_data, upgrade)
signal consumable_selected(consumable)
signal item_take_button_pressed(item_data, consumable)
signal item_discard_button_pressed(item_data, consumable)
signal item_ban_button_pressed(item_data, consumable)

export var is_coop_ui: = false
export (Array, Resource) var combine_sounds
export (Array, Resource) var recycle_sounds
export (Array, AudioStream) var mechanize_weapons_sounds
export (Array, AudioStream) var dismantle_weapons_sounds

onready var _popup_manager: PopupManager = $PopupManager
onready var _stats_container = get_node_or_null("%StatsContainer")
onready var _stat_popup1 = $"%StatPopup1"
onready var _stat_popup2 = get_node_or_null("%StatPopup2")
onready var _stat_popup3 = get_node_or_null("%StatPopup3")
onready var _stat_popup4 = get_node_or_null("%StatPopup4")
onready var _player_container1 = $"%UpgradesUIPlayerContainer1"
onready var _player_container2 = get_node_or_null("%UpgradesUIPlayerContainer2")
onready var _player_container3 = get_node_or_null("%UpgradesUIPlayerContainer3")
onready var _player_container4 = get_node_or_null("%UpgradesUIPlayerContainer4")
onready var _weapons_column = get_node_or_null("%WeaponsColumn")
onready var _weapons_container = get_node_or_null("%WeaponsContainer")
onready var _item_popup = get_node_or_null("%ItemPopup")
onready var _block_background = get_node_or_null("%BlockBackground")

var _weapons_inventory_enabled: = [false, false, false, false]

class ConsumableToProcess:
	var consumable_data: ConsumableData
	var player_index: int
var _consumables_to_process: Array

class UpgradeToProcess:
	var level: int
	var player_index: int
var _upgrades_to_process: Array

var _showing_option: = [null, null, null, null]
var _player_is_choosing: = [false, false, false, false]
var _extra_items_to_process: = [[], [], [], []]


func _ready() -> void :
	
	if RunData.is_coop_run != is_coop_ui:
		return

	var player_count = RunData.get_player_count()

	if RunData.is_coop_run:
		for i in CoopService.UI_MAX_PLAYER_COUNT:
			_get_player_container(i).visible = i < player_count

	var stat_popups = [_stat_popup1, _stat_popup2, _stat_popup3, _stat_popup4]
	for player_index in player_count:
		var player_container: = _get_player_container(player_index)
		var _error_connect = player_container.connect("choose_button_pressed", self, "_on_choose_button_pressed", [player_index])
		_error_connect = player_container.connect("item_take_button_pressed", self, "_on_take_button_pressed", [player_index])
		_error_connect = player_container.connect("item_discard_button_pressed", self, "_on_discard_button_pressed", [player_index])
		_error_connect = player_container.connect("item_ban_button_pressed", self, "_on_ban_button_pressed", [player_index])

		var stat_popup = stat_popups[player_index]
		if RunData.is_coop_run:
			stat_popup.parent_node_path = _get_player_container(player_index).carousel.get_path()
		else:
			stat_popup.parent_node_path = _stats_container.get_path()
		_popup_manager.add_stat_popup(stat_popup, player_index)

		if RunData.is_coop_run:
			player_container.focus_emulator = Utils.get_focus_emulator(player_index, self)
			_popup_manager.connect_stats_container(player_container.primary_stats_container)
			_popup_manager.connect_stats_container(player_container.secondary_stats_container)
			_popup_manager.add_item_popup(player_container.item_popup, player_index)
			_popup_manager.connect_inventory_container(player_container.player_gear_container.weapons_container)
			_popup_manager.connect_inventory_container(player_container.player_gear_container.items_container)

	if not RunData.is_coop_run:
		_popup_manager.connect_stats_container(_stats_container)

	_setup_weapons_inventory()


func _setup_weapons_inventory() -> void :
	if _weapons_column != null:
		_weapons_column.visible = false

	for player_index in RunData.get_player_count():
		var weapons_container = _get_crate_weapons_container(player_index)

		if weapons_container == null or RunData.get_player_effect(Keys.effect_crate_give_weapon_hash, player_index) <= 0:
			continue

		_weapons_inventory_enabled[player_index] = true
		var item_popup = _get_weapons_item_popup(player_index)

		if RunData.is_coop_run:
			weapons_container.visible = true
			item_popup.buttons_enabled = true

			if RunData.get_player_count() >= 4:
				weapons_container.reserve_column_count = 3
				weapons_container.reserve_row_count = 2
		else:
			_popup_manager.add_item_popup(item_popup, player_index)

			if _block_background != null:
				var _err_toggled = item_popup.connect("meca_upgrade_choice_toggled", self, "_on_meca_upgrade_choice_toggled")

		_popup_manager.connect_inventory_container(weapons_container)
		var _error = item_popup.connect("item_combine_button_pressed", self, "_on_weapon_combine_button_pressed", [player_index])
		_error = item_popup.connect("item_discard_button_pressed", self, "_on_weapon_discard_button_pressed", [player_index])
		_error = item_popup.connect("item_meca_upgrade_selected", self, "_on_weapon_meca_upgrade_selected", [player_index])
		_error = item_popup.connect("item_cancel_button_pressed", self, "_on_weapon_cancel_button_pressed", [player_index])
		_get_player_container(player_index).focus_blockers = [weapons_container, item_popup]


func _get_crate_weapons_container(player_index: int):
	if RunData.is_coop_run:
		return _get_player_container(player_index).crate_weapons_container

	return _weapons_container


func _get_weapons_item_popup(player_index: int):
	if RunData.is_coop_run:
		return _get_player_container(player_index).item_popup

	return _item_popup


func is_choosing_meca_upgrade() -> bool:
	for player_index in RunData.get_player_count():
		if not _weapons_inventory_enabled[player_index]:
			continue

		var item_popup = _get_weapons_item_popup(player_index)

		if item_popup != null and item_popup.is_choosing_meca_upgrade():
			return true

	return false


func _on_meca_upgrade_choice_toggled(choosing: bool) -> void :
	_block_background.visible = choosing


func _refresh_weapons_inventory(player_index: int, focused_weapon: WeaponData = null) -> void :
	if not _weapons_inventory_enabled[player_index]:
		return

	var player_container: = _get_player_container(player_index)
	var weapons_container = _get_crate_weapons_container(player_index)
	var showing_item: bool = player_container.is_showing_item()

	_popup_manager.reset_focus(player_index)

	if not RunData.is_coop_run:
		_weapons_column.visible = showing_item

	if not showing_item:
		if RunData.is_coop_run:
			player_container.set_bottom_focus_neighbour(null)
		else:
			player_container.set_left_focus_neighbour(null)
		return

	var weapons = RunData.get_player_weapons(player_index)
	var weapon_slot = RunData.get_player_effect(Keys.weapon_slot_hash, player_index)
	weapons_container.set_data(tr("WEAPONS") + " (" + str(weapons.size()) + "/" + str(weapon_slot) + ")", Category.WEAPON, weapons)

	var first_weapon = weapons_container.get_element(0)

	if RunData.is_coop_run:
		player_container.set_bottom_focus_neighbour(first_weapon)
		weapons_container.focus_neighbour_top = weapons_container.get_path_to(player_container.get_last_item_button())
	else:
		player_container.set_left_focus_neighbour(first_weapon)
		weapons_container.focus_neighbour_right = weapons_container.get_path_to(player_container.get_focus_control())

	weapons_container.forward_focus_settings_to_inventory()

	if focused_weapon == null:
		return

	if RunData.is_coop_run:
		for element in weapons_container._elements.get_children():
			if element.item == focused_weapon:
				Utils.focus_player_control(element, player_index, player_container.focus_emulator)
				break
	elif Input.get_mouse_mode() == Input.MOUSE_MODE_HIDDEN:
		weapons_container._elements.focus_element(focused_weapon)


func _after_weapons_changed(player_index: int, focused_weapon: WeaponData) -> void :
	var player_container: = _get_player_container(player_index)

	LinkedStats.reset_player(player_index)
	_update_player_stats(player_index)
	player_container.update_inventory()
	player_container.refresh_take_button()
	_refresh_weapons_inventory(player_index, focused_weapon)

	if focused_weapon == null:
		player_container.focus()


func _on_weapon_combine_button_pressed(weapon_data: WeaponData, player_index: int) -> void :
	if RunData.get_player_effect_bool(Keys.lock_current_weapons_hash, player_index):
		return

	var partner = RunData.get_combine_partner(weapon_data, player_index)

	if partner == null:
		return

	var new_weapon = RunData.combine_weapon(weapon_data, partner, player_index)
	SoundManager.play(Utils.get_rand_element(combine_sounds), 0, 0.1, true)
	_after_weapons_changed(player_index, new_weapon)


func _on_weapon_discard_button_pressed(weapon_data: WeaponData, player_index: int) -> void :
	if RunData.get_player_effect_bool(Keys.lock_current_weapons_hash, player_index):
		return

	RunData.recycle_weapon(weapon_data, player_index)
	SoundManager.play(Utils.get_rand_element(recycle_sounds), 0, 0.1, true)
	_after_weapons_changed(player_index, null)


func _on_weapon_meca_upgrade_selected(weapon_data: WeaponData, upgraded_weapon: WeaponData, player_index: int) -> void :
	var new_weapon = RunData.meca_upgrade_weapon(weapon_data, upgraded_weapon, player_index)

	if new_weapon == null:
		_popup_manager.reset_focus(player_index)
		return

	SoundManager.play(Utils.get_rand_element(mechanize_weapons_sounds), 0, 0.1, true)
	_after_weapons_changed(player_index, new_weapon)


func _on_weapon_cancel_button_pressed(item_data: ItemParentData, player_index: int) -> void :
	_popup_manager.reset_focus(player_index)
	var weapons_container = _get_crate_weapons_container(player_index)

	if RunData.is_coop_run:
		var player_container: = _get_player_container(player_index)

		for container in [weapons_container, player_container.player_gear_container.weapons_container]:
			if not container.is_visible_in_tree():
				continue

			for element in container._elements.get_children():
				if element.item == item_data:
					Utils.focus_player_control(element, player_index, player_container.focus_emulator)
					return
	else:
		weapons_container._elements.focus_element(item_data)


func focus() -> void :
	for player_index in RunData.get_player_count():
		var player_container: = _get_player_container(player_index)
		player_container.focus()


func show_options(consumables_to_process: Array, upgrades_to_process: Array) -> bool:
	_consumables_to_process = consumables_to_process
	_upgrades_to_process = upgrades_to_process
	for player_index in RunData.get_player_count():
		var player_container = _get_player_container(player_index)
		player_container.update_inventory()
		player_container.show_remaining_things(upgrades_to_process[player_index], consumables_to_process[player_index])
	return _show_next_player_options()



func _show_next_player_options() -> bool:
	var players_to_refresh: = []

	for player_index in RunData.get_player_count():
		var player_container = _get_player_container(player_index)
		if _player_is_choosing[player_index]:
			continue

		players_to_refresh.push_back(player_index)

		if _extra_items_to_process[player_index]:
			var extra_item: ItemParentData = _get_extra_crate_item(player_index)
			player_container.show_item(extra_item)
			_player_is_choosing[player_index] = true
			continue

		var do_process_consumables: bool = not _consumables_to_process[player_index].empty()
		var player_options_to_process = _consumables_to_process[player_index] if do_process_consumables else _upgrades_to_process[player_index]
		if player_options_to_process.empty():
			player_container.finish()
			continue

		var option_to_process = player_options_to_process.pop_front()
		if do_process_consumables:
			_check_extra_items_in_crate_effect(player_index)
			player_container.show_consumable_data(option_to_process.consumable_data)

		else:
			player_container.show_upgrades_for_level(option_to_process.level)
		_update_player_stats(player_index)
		show()
		player_container.focus()
		_player_is_choosing[player_index] = true
		_showing_option[player_index] = option_to_process

	for player_index in players_to_refresh:
		_refresh_weapons_inventory(player_index)

	for player_index in RunData.get_player_count():
		if _player_is_choosing[player_index]:
			return true
	return false


func _check_extra_items_in_crate_effect(player_index: int) -> void :
	if _extra_items_to_process[player_index]:
		return

	var extra_item_effects: Array = RunData.get_player_effect(Keys.extra_item_in_crate_hash, player_index)
	for effect in extra_item_effects:
		if Utils.get_chance_success(effect[1] / 100.0):
			_extra_items_to_process[player_index].append(effect[0])



func _recheck_extra_items(player_index: int) -> void :
	var items_to_remove: = []
	for extra_item in _extra_items_to_process[player_index]:
		assert (extra_item is int)
		if extra_item != Keys.random_hash:
			var item_data = ItemService.get_item_from_id(extra_item)
			var player_items = RunData.get_player_items(player_index)

			for locked_item in RunData.get_player_locked_shop_items(player_index):
				if locked_item[0] is ItemData:
					player_items.push_back(locked_item[0])

			var limited_items = ItemService.get_limited_items(player_items)

			if limited_items.has(item_data.my_id_hash) and limited_items[item_data.my_id_hash][1] >= limited_items[item_data.my_id_hash][0].max_nb:
				items_to_remove.append(extra_item)

	for item_to_remove in items_to_remove:
		_extra_items_to_process[player_index].erase(item_to_remove)


func _get_extra_crate_item(player_index: int) -> ItemParentData:
	var item_data: ItemParentData

	var effect_key = _extra_items_to_process[player_index].pop_front()
	assert (effect_key is int)
	if effect_key == Keys.random_hash:
		if RunData.get_player_effect(Keys.effect_crate_give_weapon_hash, player_index) > 0:
			item_data = ItemService.get_rand_weapon_for_wave(RunData.current_wave, player_index)
		else:
			item_data = ItemService.get_rand_item_for_wave(RunData.current_wave, player_index)
		RunData.add_tracked_value(player_index, Keys.item_treasure_map_hash, 1)

	else:
		item_data = ItemService.get_item_from_id(effect_key).duplicate()
		item_data.value = 1

	return item_data


func _update_player_stats(player_index: int) -> void :
	if RunData.is_coop_run:
		_get_player_container(player_index).update_stats()
	else:
		_stats_container.update_player_stats(player_index)


func _on_choose_button_pressed(upgrade_data: UpgradeData, player_index: int) -> void :
	_player_is_choosing[player_index] = false
	emit_signal("upgrade_selected", upgrade_data, _showing_option[player_index])
	
	LinkedStats.reset_player(player_index)
	_update_player_stats(player_index)
	if not _show_next_player_options():
		emit_signal("options_processed")


func _on_take_button_pressed(item_data: ItemParentData, player_index: int) -> void :
	_player_is_choosing[player_index] = false
	var consumable = _showing_option[player_index]
	emit_signal("item_take_button_pressed", item_data, consumable)
	
	LinkedStats.reset_player(player_index)
	_update_player_stats(player_index)
	_recheck_extra_items(player_index)
	if not _extra_items_to_process[player_index]:
		emit_signal("consumable_selected", consumable)
		_showing_option[player_index] = null
	if not _show_next_player_options():
		emit_signal("options_processed")


func _on_discard_button_pressed(item_data: ItemParentData, player_index: int) -> void :
	_player_is_choosing[player_index] = false
	var consumable = _showing_option[player_index]
	emit_signal("item_discard_button_pressed", item_data, consumable)
	LinkedStats.reset_player(player_index)
	_update_player_stats(player_index)
	_recheck_extra_items(player_index)
	if not _extra_items_to_process[player_index]:
		emit_signal("consumable_selected", consumable)
		_showing_option[player_index] = null
	if not _show_next_player_options():
		emit_signal("options_processed")


func _on_ban_button_pressed(item_data: ItemParentData, player_index: int) -> void :
	_player_is_choosing[player_index] = false
	var consumable = _showing_option[player_index]
	emit_signal("item_ban_button_pressed", item_data, consumable)
	LinkedStats.reset_player(player_index)
	_update_player_stats(player_index)
	_recheck_extra_items(player_index)
	if not _extra_items_to_process[player_index]:
		emit_signal("consumable_selected", consumable)
		_showing_option[player_index] = null
	if not _show_next_player_options():
		emit_signal("options_processed")



func _get_player_container(player_index: int) -> UpgradesUIPlayerContainer:
	return [_player_container1, _player_container2, _player_container3, _player_container4][player_index]
