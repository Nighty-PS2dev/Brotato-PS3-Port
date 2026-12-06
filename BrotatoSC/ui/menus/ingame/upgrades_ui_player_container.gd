class_name UpgradesUIPlayerContainer
extends Container

export (int) var player_index: = 0
export (float) var max_item_description_height: = 400.0

signal choose_button_pressed(upgrade)
signal item_take_button_pressed(item_data)
signal item_discard_button_pressed(item_data)
signal item_ban_button_pressed(item_data)

onready var _button_delay_timer = $ButtonDelayTimer
onready var _upgrade_ui_1 = $"%UpgradeUI"
onready var _upgrade_ui_2 = $"%UpgradeUI2"
onready var _upgrade_ui_3 = $"%UpgradeUI3"
onready var _upgrade_ui_4 = $"%UpgradeUI4"
onready var _reroll_button = $"%RerollButton"

onready var _item_panel_container = $"%ItemPanelContainer"
onready var _item_description = $"%ItemDescription"
onready var _item_description_scroll = get_node_or_null("%ItemDescriptionScroll")
onready var _take_button = $"%TakeButton"
onready var _discard_button = $"%DiscardButton"
onready var _recycle_value_display = $"%RecycleValueDisplay"
onready var _ban_button = $"%BanButton"
onready var _ban_button_label = $"%label_banitem"
onready var _progress_ban = $"%progress_ban"
onready var _icon_ban = $"%icon_ban"

onready var _meca_effect_container = $"%MecaEffectContainer"
onready var _meca_effect_button_0 = $"%MecaEffectButton0"
onready var _meca_effect_button_1 = $"%MecaEffectButton1"

onready var _items_container = $"%ItemsContainer"
onready var _upgrades_container = $"%UpgradesContainer"


onready var _things_to_process_container = get_node_or_null("%UIThingsToProcessPlayerContainer")

var _level: = 0
var _reroll_price: = 0
var _reroll_discount: = 0
var _reroll_count: = 0
var _old_upgrades = []
var _consumable_data: ConsumableData = null
var _item_data: ItemParentData = null
var _button_pressed: = false
var is_pressing_b: = false
var _meca_effect_choice_selected = - 1
var focus_blockers: = []


func _ready() -> void :
	for upgrade_ui in _get_upgrade_uis():
		upgrade_ui.connect("choose_button_pressed", self, "_on_choose_button_pressed")
	_items_container.hide()
	_upgrades_container.hide()

	if _item_description_scroll != null:
		var _error = _item_description.connect("minimum_size_changed", self, "_update_item_description_scroll_height")
		_update_item_description_scroll_height()

	if not ChallengeService.is_challenge_completed(ChallengeService.chal_banned_items_hash) or not RunData.is_ban_active_in_current_run():
		_ban_button.visible = false
	else:
		_ban_button.visible = true
		_icon_ban.modulate = Color(ProgressData.settings.color_negative)
		_progress_ban.modulate = Color(ProgressData.settings.color_negative)


func show_upgrades_for_level(level: int) -> void :
	if _reroll_price == 0:
		var result = ItemService.get_reroll_price(RunData.current_wave, _reroll_count, player_index)
		_reroll_price = result[0]
		_reroll_discount = result[1]
	_reroll_button.init(_reroll_price, player_index)

	_level = level
	var upgrades = ItemService.get_upgrades(level, 4, _old_upgrades, player_index)
	_old_upgrades = upgrades

	var upgrade_uis: = _get_upgrade_uis()
	for i in upgrade_uis.size():
		var upgrade_ui = upgrade_uis[i]
		upgrade_ui.visible = i < upgrades.size()
		if upgrade_ui.visible:
			upgrade_ui.set_upgrade(upgrades[i], player_index)

	_reroll_button.visible = upgrades.size() > 1
	_update_gold_label()
	_items_container.hide()
	_upgrades_container.show()


func _input(event):
	if not RunData.is_coop_run:
		if event.is_action_pressed("ui_info") and _discard_button.is_visible_in_tree() and not _is_focus_in_blockers():
			_discard_button.emit_signal("pressed")

	if _items_container.visible:
		if ChallengeService.is_challenge_completed(ChallengeService.chal_banned_items_hash) and RunData.is_ban_active_in_current_run():
			var player_run_data = RunData.players_data[player_index]
			if player_run_data.remaining_ban_token > 0 and _ban_button.visible:
				if Utils.is_player_ui_coop_ban_pressed(event, player_index):
					_on_BanButton_pressed()
					while is_pressing_b:
						yield(get_tree(), "physics_frame")
						_ban_button.pressed = true
				elif Utils.is_player_ui_coop_ban_released(event, player_index):
					_on_BanButton_button_up()


func show_consumable_data(consumable_data: ConsumableData):
	var item_data = ItemService.process_item_box(consumable_data, RunData.current_wave, player_index)
	_consumable_data = consumable_data
	show_item(item_data)


func show_item(item_data: ItemParentData) -> void :
	_item_data = item_data
	_meca_effect_choice_selected = - 1

	_item_description.set_item(item_data, player_index)

	if _item_description_scroll != null:
		_item_description_scroll.scroll_vertical = 0
	var recycling_value: int = ItemService.get_item_box_recycling_value(RunData.current_wave, item_data.value, player_index, item_data is WeaponData)
	var meca_parts: int = ItemService.get_meca_parts(item_data) if item_data is WeaponData else 0
	_recycle_value_display.update_button(tr("MENU_RECYCLE"), recycling_value, meca_parts)
	_update_take_button()

	var player_run_data = RunData.players_data[player_index]
	var _crate_give_weapon = RunData.get_player_effect(Keys.effect_crate_give_weapon_hash, player_index)
	if _crate_give_weapon > 0:
		_ban_button.visible = false
	else:
		if player_run_data.remaining_ban_token > 0:
			var used_ban_tokens: int = player_run_data.banned_items.size()
			var total_ban_tokens: int = used_ban_tokens + player_run_data.remaining_ban_token
			_ban_button_label.text = tr("MENU_BAN") + " (" + str(used_ban_tokens) + "/" + str(total_ban_tokens) + ") (+" + str(ItemService.get_item_box_recycling_value(RunData.current_wave, item_data.value, player_index, item_data is WeaponData)) + ")"
		else:
			_ban_button.visible = false

	_reset_effect_choice_buttons_visuals()
	if item_data.is_meca:
		var effect_option_0 = null
		var effect_option_1 = null

		for effect in item_data.effects:
			if effect is EffectOption:
				if effect_option_0 == null:
					effect_option_0 = effect
				else:
					effect_option_1 = effect

		if effect_option_0 != null and effect_option_1 != null:
			_meca_effect_button_0.set_material_icon(effect_option_0.get_icon(player_index))
			_meca_effect_button_0.set_text("+" + str(effect_option_0.value))
			_meca_effect_button_1.set_material_icon(effect_option_1.get_icon(player_index))
			_meca_effect_button_1.set_text("+" + str(effect_option_1.value))

		_meca_effect_container.visible = true
		_meca_effect_button_0.visible = true
		_meca_effect_button_1.visible = true
	else:
		_meca_effect_container.visible = false
		_meca_effect_button_0.visible = false
		_meca_effect_button_1.visible = false

	var stylebox_color = _item_panel_container.get_stylebox("panel").duplicate()
	ItemService.change_panel_stylebox_from_tier(stylebox_color, item_data.tier, false, get_node_or_null("%frame"))
	_item_panel_container.add_stylebox_override("panel", stylebox_color)

	_update_gold_label()
	_items_container.show()
	_upgrades_container.hide()


func is_showing_item() -> bool:
	return _items_container.visible


func refresh_take_button() -> void :
	if _item_data != null and _items_container.visible:
		_update_take_button()


func _update_take_button() -> void :
	var take_disabled: bool = (_item_data is WeaponData and not RunData.can_take_weapon(_item_data, player_index)) or (_needs_meca_effect_choice() and _meca_effect_choice_selected == - 1)
	if take_disabled:
		_take_button.cancel_press_delay()
	_take_button.disabled = take_disabled

	var duplicate_item_icon = ItemService.get_icon_for_duplicate_shop_item(RunData.get_player_character(player_index), RunData.get_player_items(player_index), RunData.get_player_weapons(player_index), _item_data, player_index)

	if duplicate_item_icon != null:
		
		
		
		var texture = ImageTexture.new()
		texture.create_from_image(duplicate_item_icon)
		_take_button.icon = texture
	else:
		_take_button.icon = null


func _needs_meca_effect_choice() -> bool:
	if not _item_data.is_meca:
		return false

	for effect in _item_data.effects:
		if effect is EffectOption:
			return true

	return false


func _is_focus_in_blockers() -> bool:
	var focus_owner = get_focus_owner()

	if focus_owner == null:
		return false

	for blocker in focus_blockers:
		if blocker == focus_owner or blocker.is_a_parent_of(focus_owner):
			return true

	return false


func get_last_item_button() -> Button:
	return _ban_button if _ban_button.visible else _discard_button


func set_bottom_focus_neighbour(control: Control) -> void :
	for button in [_discard_button, _ban_button]:
		button.focus_neighbour_bottom = NodePath("")

	if control != null:
		var last_button: = get_last_item_button()
		last_button.focus_neighbour_bottom = last_button.get_path_to(control)


func set_left_focus_neighbour(control: Control) -> void :
	for button in [_take_button, _discard_button, _ban_button, _upgrade_ui_1.button]:
		button.focus_neighbour_left = button.get_path_to(control) if control != null else NodePath("")


func _update_item_description_scroll_height() -> void :
	_item_description_scroll.rect_min_size.y = min(_item_description.get_combined_minimum_size().y, max_item_description_height)


func _process(delta: float) -> void :
	if _item_description_scroll != null and _items_container.visible:
		_item_description_scroll.scroll_vertical += Utils.get_player_rjoy_vector(player_index).y * ItemDescription.SCROLL_SPEED * delta


func show_remaining_things(upgrades_to_process: Array, consumables_to_process: Array) -> void :
	if _things_to_process_container == null:
		return
	for upgrade_to_process in upgrades_to_process:
		_things_to_process_container.upgrades.add_element(ItemService.get_icon(Keys.icon_upgrade_to_process_hash), upgrade_to_process.level)
	for consumable_to_process in consumables_to_process:
		_things_to_process_container.consumables.add_element(consumable_to_process.consumable_data)


func update_inventory() -> void :
	pass


func update_stats() -> void :
	pass


func finish() -> void :
	pass


func _update_gold_label() -> void :
	pass


func get_item_focus_button() -> Button:
	return _discard_button if _take_button.disabled else _take_button


func get_focus_control() -> Control:
	if _items_container.visible:
		return get_item_focus_button()

	var upgrade_ui = _upgrade_ui_2 if _upgrade_ui_2.visible else _upgrade_ui_1
	return upgrade_ui.button


func focus() -> void :
	get_focus_control().call_deferred("grab_focus")


func _get_upgrade_uis() -> Array:
	return [_upgrade_ui_1, _upgrade_ui_2, _upgrade_ui_3, _upgrade_ui_4]


func _on_RerollButton_pressed() -> void :
	if RunData.get_player_gold(player_index) < _reroll_price or _button_pressed:
		return
	_button_pressed = true
	_button_delay_timer.start()
	RunData.remove_gold(_reroll_price, player_index)
	_update_gold_label()

	var spyglass_count: int = RunData.get_nb_item(Keys.item_spyglass_hash, player_index)
	if spyglass_count > 0:
		var reroll_price_amount: int = RunData.get_player_effect(Keys.reroll_price_hash, player_index)
		var spyglass_item = ItemService.get_item_from_id(Keys.item_spyglass_hash)
		var sypglass_amount: int = spyglass_item.effects[1].value
		var total_spyglass_amount = spyglass_count * sypglass_amount
		var spyglass_factor = float(total_spyglass_amount) / float(reroll_price_amount)
		RunData.add_tracked_value(player_index, Keys.item_spyglass_hash, ceil(_reroll_discount * spyglass_factor) as int)

	_reroll_count += 1
	var result = ItemService.get_reroll_price(RunData.current_wave, _reroll_count, player_index)
	_reroll_price = result[0]
	_reroll_discount = result[1]
	show_upgrades_for_level(_level)


func _on_ButtonDelayTimer_timeout() -> void :
	_button_pressed = false


func _on_choose_button_pressed(upgrade: UpgradeData) -> void :
	if _button_pressed: return
	_button_pressed = true
	_button_delay_timer.start()
	if _things_to_process_container:
		_things_to_process_container.upgrades.remove_element(_level)
	emit_signal("choose_button_pressed", upgrade)


func _on_TakeButton_pressed():
	if _button_pressed: return
	if _item_data is WeaponData and not RunData.can_take_weapon(_item_data, player_index): return
	_button_pressed = true
	_button_delay_timer.start()

	if _item_data.is_meca:
		if _meca_effect_choice_selected != - 1:
			_item_data = DLC2Data.change_effect_option_to_modular_effect(_item_data, _meca_effect_choice_selected)
		else:
			return

	if _things_to_process_container:
		_things_to_process_container.consumables.remove_element(_consumable_data)
	emit_signal("item_take_button_pressed", _item_data)


func _on_DiscardButton_pressed():
	if _button_pressed: return
	_button_pressed = true
	_button_delay_timer.start()
	if _things_to_process_container:
		_things_to_process_container.consumables.remove_element(_consumable_data)
	emit_signal("item_discard_button_pressed", _item_data)


func _on_BanButton_pressed():
	if ProgressData.settings.holding_button:
		is_pressing_b = true

		while true:
			_progress_ban.value += 0.025
			yield(get_tree(), "physics_frame")
			if _button_pressed: return
			if _progress_ban.value >= 1:
				_ban_button_label.modulate = Color(1, 1, 1, 1)
				break
			elif not is_pressing_b:
				_ban_button_label.modulate = Color(1, 1, 1, 1)
				_progress_ban.value = 0
				return
		_progress_ban.value = 0

		yield(UIService._ban_item_control(_item_panel_container), "completed")

	_button_pressed = true
	_button_delay_timer.start()

	if _things_to_process_container:
		if _consumable_data != null:
			_things_to_process_container.consumables.remove_element(_consumable_data)
	emit_signal("item_ban_button_pressed", _item_data)

func _on_BanButton_button_up():
	is_pressing_b = false


func _on_MecaEffectButton0_pressed():
	_meca_effect_choice_selected = 0
	update_effect_choice_buttons_visuals()


func _on_MecaEffectButton1_pressed():
	_meca_effect_choice_selected = 1
	update_effect_choice_buttons_visuals()

func update_effect_choice_buttons_visuals() -> void :
	_meca_effect_button_0.pressed = (_meca_effect_choice_selected == 0)
	_meca_effect_button_1.pressed = (_meca_effect_choice_selected == 1)

	_set_button_state(_meca_effect_button_0, _meca_effect_choice_selected == 0)
	_set_button_state(_meca_effect_button_1, _meca_effect_choice_selected == 1)
	_update_take_button()

func _set_button_state(button, is_active):
	if is_active:
		button.modulate = Color(1, 1, 1, 1)
	else:
		button.modulate = Color(0.35, 0.35, 0.35, 1)

func _reset_effect_choice_buttons_visuals() -> void :
	_meca_effect_button_0.pressed = false
	_meca_effect_button_1.pressed = false
	_meca_effect_button_0.modulate = Color(1, 1, 1, 1)
	_meca_effect_button_1.modulate = Color(1, 1, 1, 1)
