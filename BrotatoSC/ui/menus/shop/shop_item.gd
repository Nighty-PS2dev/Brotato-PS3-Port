class_name ShopItem
extends Control

signal buy_button_pressed(shop_item)
signal steal_button_pressed(shop_item)
signal shop_item_deactivated(shop_item)
signal shop_item_focused(shop_item)
signal shop_item_unfocused(shop_item)
signal mouse_hovered_category(shop_item)
signal mouse_exited_category(shop_item)
signal ban_item_pressed(shop_item)
signal dismantle_button_pressed(shop_item)
signal ban_update_remaining_token()

const MECA_PART_ICON = preload("res://items/materials/meca_part_ui.png")

export var player_index: = 0
export (Array, AudioStream) var mechanize_weapons_sounds
export var effect_choice_replaces_category: = false

var item_data: ItemParentData
var active: = true
var value: = 1
var locked = false
var item_steals: = 0
var ban_button_pressed: bool = false

var wave_value: = 1

onready var _panel = $PanelContainer
onready var _button = $"%BuyButton"
onready var _item_description = $"%ItemDescription"
onready var _steal_button = $"%StealButton"
onready var _lock_button = $"%LockButton"
onready var _ban_button = $"%BanButton" as Button
onready var _dismantle_button = $"%DismantleButton" as ButtonWithIcon
onready var _dismantle_parts_label: Label = get_node_or_null("%DismantlePartsLabel")
onready var _progress_ban = $"%progress_ban"
onready var _lock_icon = $"%LockIcon"

onready var _effect_choice_container = $"%EffectChoiceContainer"
onready var _effect_button_0 = $"%EffectButton0"
onready var _effect_button_1 = $"%EffectButton1"
var effect_choice_selected = - 1

func _ready():
	yield(get_tree(), "idle_frame")
	_progress_ban.modulate = Color(ProgressData.settings.color_negative)
	_ban_button.connect("button_up", self, "_release_BanButton")


func disable_focus() -> void :
	_button.focus_mode = FOCUS_NONE


func enable_focus() -> void :
	if active:
		_button.focus_mode = FOCUS_ALL


func disable_lock_focus() -> void :
	_lock_button.focus_mode = FOCUS_NONE


func enable_lock_focus() -> void :
	if active:
		_lock_button.focus_mode = FOCUS_ALL


func get_focus_rows() -> Array:
	if not active:
		return [[], [], [], []]

	var rows: = []
	for row in [[_effect_button_0, _effect_button_1], [_button], [_steal_button, _lock_button], [_ban_button, _dismantle_button]]:
		var controls: = []
		for control in row:
			if control.is_visible_in_tree() and control.active:
				controls.append(control)
		rows.append(controls)
	return rows


func deactivate() -> void :
	modulate = Color(1, 1, 1, 0)
	_button.disable()
	_steal_button.disable()
	_steal_button.pressed = false
	_lock_button.disable()
	_lock_button.pressed = false
	_lock_icon.hide()
	_ban_button.disable()
	_ban_button.pressed = false
	_ban_button.hide()
	_dismantle_button.disable()
	_dismantle_button.hide()
	locked = false
	active = false
	effect_choice_selected = - 1
	_reset_effect_choice_buttons_visuals()
	_effect_choice_container.visible = false
	_effect_button_0.visible = false
	_effect_button_1.visible = false
	emit_signal("shop_item_deactivated", self)


func activate() -> void :
	modulate = Color(1, 1, 1, 1)
	_button.reinitialize_colors(player_index)
	if item_steals > 0:
		_steal_button.activate()
	else:
		_steal_button.disable()
		_steal_button.hide()

	manage_lock_button_visibility()
	manage_ban_button_visibility()
	manage_dismantle_button_visibility()
	manage_effect_choice_button_visibility()

	
	if not _lock_button.visible and not _steal_button.visible and not _ban_button.visible:
		_steal_button.modulate = Color(1, 1, 1, 0)
		_steal_button.show()

	_button.activate()
	active = true


func manage_lock_button_visibility() -> void :
	if RunData.get_player_effect_bool(Keys.disable_item_locking_hash, player_index):
		_lock_button.disable()
		_lock_button.hide()
	else:
		if not RunData.is_coop_run:
			_lock_button.show()
		_lock_button.activate()


func manage_ban_button_visibility() -> void :
	if not ChallengeService.is_challenge_completed(ChallengeService.chal_banned_items_hash) or not RunData.is_ban_active_in_current_run() or item_data is WeaponData:
		_ban_button.disable()
		_ban_button.hide()
		return

	if item_data != null and item_data.my_id_hash == Keys.item_bait_hash:
		if RunData.players_data[player_index].current_character.my_id_hash == Keys.character_fisherman_hash:
			_ban_button.disable()
			_ban_button.hide()
			return

	var remaining_ban_token = RunData.players_data[player_index].remaining_ban_token
	_ban_button.text = Text.text("BAN_SHOP", [str(remaining_ban_token)])
	if remaining_ban_token > 0:
		if not RunData.is_coop_run:
			_ban_button.show()
		_ban_button.activate()
	else:
		_ban_button.disable()
		_ban_button.hide()

func get_dismantle_price(with_price_effect: bool = true) -> int:
	var dlc_data = ItemService.get_dlc_data_by_id("primal_dread")

	if dlc_data == null:
		return max(1, value / 2) as int

	return _to_shop_currency(dlc_data.get_dismantle_price(wave_value, player_index, with_price_effect))


func _get_meca_weapon_markup() -> int:
	if not item_data is WeaponData or not item_data.is_meca:
		return 0

	var dlc_data = ItemService.get_dlc_data_by_id("primal_dread")

	return dlc_data.get_dismantle_price(wave_value, player_index) if dlc_data != null else 0


func _to_shop_currency(price: int) -> int:
	if RunData.get_player_effect_bool(Keys.hp_shop_hash, player_index):
		return ceil(price / 20.0) as int

	return price


func _get_hp_shop_currency_icon() -> Texture:
	var texture: = ImageTexture.new()
	texture.create_from_image(ItemService.get_stat_icon(Keys.stat_max_hp_hash).get_data())
	return texture


func manage_dismantle_button_visibility() -> void :
	if item_data == null or not item_data is WeaponData or not item_data.is_meca:
		_dismantle_button.disable()
		_dismantle_button.hide()
		return

	var dismantle_price: = get_dismantle_price()
	_dismantle_button.reinitialize_colors(player_index)
	_dismantle_button.set_value(dismantle_price, RunData.get_player_currency(player_index))
	_dismantle_button.set_text(Text.text("DISMANTLE_SHOP", [str(dismantle_price)]))
	_update_dismantle_parts_label()

	if RunData.get_player_effect_bool(Keys.hp_shop_hash, player_index):
		_dismantle_button.set_material_icon(_get_hp_shop_currency_icon())

	if not RunData.is_coop_run:
		_dismantle_button.show()

	_dismantle_button.activate()


func _update_dismantle_parts_label() -> void :
	if _dismantle_parts_label == null:
		return

	var dlc_data = ItemService.get_dlc_data_by_id("primal_dread")
	var meca_parts: int = dlc_data.get_dismantle_meca_parts(item_data) if dlc_data != null else 0

	_dismantle_parts_label.visible = meca_parts > 0

	if meca_parts <= 0:
		_dismantle_button.remove_additional_icon()
		return

	var positive_color: = Color(ProgressData.settings.color_positive)
	_dismantle_parts_label.text = "+" + str(meca_parts)
	_dismantle_parts_label.add_color_override("font_color", positive_color)
	_dismantle_parts_label.set_meta(ButtonWithIcon.META_FOCUS_FONT_COLOR_KEY, positive_color.darkened(0.5))
	_dismantle_button.set_additional_icon(MECA_PART_ICON)


func manage_effect_choice_button_visibility() -> void :
	if item_data.is_meca:
		_effect_choice_container.visible = true
		_effect_button_0.visible = true
		_effect_button_1.visible = true

		var effect_choice_height: float = _effect_choice_container.get_combined_minimum_size().y + _effect_choice_container.get_parent().get_constant("separation")
		_item_description.reduce_scroll_min_height(effect_choice_height)

		var effect_option_0 = null
		var effect_option_1 = null

		for effect in item_data.effects:
			if effect is EffectOption:
				if effect_option_0 == null:
					effect_option_0 = effect
				else:
					effect_option_1 = effect

		if effect_option_0 != null and effect_option_1 != null:
			_effect_button_0.set_material_icon(effect_option_0.get_icon(player_index))
			_effect_button_0.set_text("+" + str(effect_option_0.value))
			_effect_button_1.set_material_icon(effect_option_1.get_icon(player_index))
			_effect_button_1.set_text("+" + str(effect_option_1.value))

		effect_choice_selected = - 1
		_reset_effect_choice_buttons_visuals()
	else:
		_item_description.reduce_scroll_min_height(0.0)
		_effect_choice_container.visible = false
		_effect_button_0.visible = false
		_effect_button_1.visible = false

func set_shop_item(p_item_data: ItemParentData, p_wave_value: int = RunData.current_wave) -> void :
	item_data = p_item_data
	wave_value = p_wave_value
	value = ItemService.get_value(wave_value, p_item_data.value, player_index, true, p_item_data is WeaponData, p_item_data.my_id_hash)
	value += _get_meca_weapon_markup()
	activate()

	var item_count: = 1
	var additional_icon: Image

	if RunData.get_player_effect_bool(Keys.hp_shop_hash, player_index):
		value = _to_shop_currency(value)
		_button.set_material_icon(_get_hp_shop_currency_icon())

	var current_character = RunData.get_player_character(player_index)
	var duplicate_item_effects: Array = RunData.get_player_effect(Keys.duplicate_item_hash, player_index)
	var duplicate_item_icon = ItemService.get_icon_for_duplicate_shop_item(current_character, RunData.get_player_items(player_index), RunData.get_player_weapons(player_index), item_data, player_index)

	if duplicate_item_icon != null:
		additional_icon = duplicate_item_icon

	if duplicate_item_effects.size() > 0:

		if item_data.get_category() == Category.ITEM:
			var remaining_item_count: int = RunData.get_remaining_max_nb_item(item_data, player_index)
			var max_clones: = 1
			for effect in duplicate_item_effects:
				max_clones = min(max_clones + effect[1], remaining_item_count) as int
			item_count = max_clones

			if remaining_item_count > 1:
				
				var item_id = duplicate_item_effects[0][0]
				assert (item_id is int)
				var source_item: ItemData = ItemService.get_item_from_id(item_id)
				additional_icon = source_item.icon.get_data()

	_button.remove_additional_icon()

	if additional_icon:
		var texture = ImageTexture.new()
		texture.create_from_image(additional_icon)
		_button.set_additional_icon(texture)

	_button.set_value(value, RunData.get_player_currency(player_index))
	manage_dismantle_button_visibility()

	var steal_spawn_elite_effect = RunData.get_player_effect(Keys.item_steals_spawns_random_elite_hash, player_index)
	var steal_chance = ItemService.get_chance_getting_caught(self, RunData.current_wave, steal_spawn_elite_effect / 100.0)

	var displayed_steal_chance = steal_chance * 100.0

	if displayed_steal_chance < 1.0:
		displayed_steal_chance = stepify(displayed_steal_chance, 0.1)
	else:
		displayed_steal_chance = stepify(displayed_steal_chance, 1.0)

	if not RunData.is_coop_run:
		_steal_button.text = tr("MENU_STEAL") + "  " + str(displayed_steal_chance) + "%"

	_item_description.set_item(p_item_data, player_index, item_count)

	if effect_choice_replaces_category:
		_item_description.set_effect_choice_under_name(p_item_data.is_meca)

	if not p_item_data.is_lockable:
		_lock_button.disable()
		_lock_button.hide()
	else:
		manage_lock_button_visibility()

	_set_panel_lock_style()


func steal_item() -> void :
	_steal_button.emit_signal("pressed")

func ban_item() -> void :
	var player_run_data = RunData.players_data[player_index]
	player_run_data.banned_items.push_back(item_data.my_id_hash)
	player_run_data.remaining_ban_token -= 1
	deactivate()
	emit_signal("ban_update_remaining_token")

func update_color() -> void :
	_button.set_color_from_currency(RunData.get_player_currency(player_index))

	if _dismantle_button.visible:
		_dismantle_button.set_color_from_currency(RunData.get_player_currency(player_index))


func lock_visually() -> void :

	if not item_data: return

	locked = true
	_lock_button.set_pressed_no_signal(true)
	_lock_icon.show()
	_set_panel_lock_style()


func unlock_visually() -> void :

	if not item_data: return
	locked = false
	_lock_button.set_pressed_no_signal(false)
	_lock_icon.hide()
	_set_panel_lock_style()


func _on_LockButton_toggled(button_pressed: bool) -> void :
	change_lock_status(button_pressed)


func change_lock_status(button_pressed: bool) -> void :
	if RunData.get_player_effect_bool(Keys.disable_item_locking_hash, player_index):
		return

	if button_pressed:
		lock_visually()
		RunData.lock_player_shop_item(item_data, wave_value, player_index)
	else:
		unlock_visually()
		RunData.unlock_player_shop_item(item_data, player_index)


func get_category_text_pos() -> Vector2:
	return _item_description._category.rect_global_position


func _set_panel_lock_style() -> void :
	var panel = _item_description.icon_panel if RunData.is_coop_run else _panel
	var stylebox = panel.get_stylebox("panel").duplicate()
	if RunData.is_coop_run:
		var tier_color = ItemService.get_color_from_tier(item_data.tier)
		tier_color.a = stylebox.bg_color.a
		stylebox.bg_color = tier_color
		stylebox.set_border_width_all(3 if locked else 0)
		stylebox.border_blend = true
	else:
		ItemService.change_panel_stylebox_from_tier(stylebox, item_data.tier)
	if locked:
		stylebox.border_color = Color.white
	panel.add_stylebox_override("panel", stylebox)


func _on_BuyButton_focus_entered() -> void :
	emit_signal("shop_item_focused", self)


func _on_BuyButton_focus_exited() -> void :
	emit_signal("shop_item_unfocused", self)


func _on_BuyButton_pressed() -> void :
	emit_signal("buy_button_pressed", self)


func _on_StealButton_pressed() -> void :
	emit_signal("steal_button_pressed", self)


func _on_ItemDescription_mouse_hovered_category() -> void :
	if active:
		emit_signal("mouse_hovered_category", self)


func _on_ItemDescription_mouse_exited_category() -> void :
	emit_signal("mouse_exited_category", self)


func _on_BuyButton_mouse_exited() -> void :
	emit_signal("shop_item_unfocused", self)


func _on_BuyButton_mouse_entered() -> void :
	emit_signal("shop_item_focused", self)


func _on_BanButton_button_down():
	if _ban_button.disabled: return
	if not ProgressData.settings.holding_button:
		
		return

	ban_button_pressed = true
	while true:
		_progress_ban.value += 0.025
		yield(get_tree(), "physics_frame")
		if _progress_ban.value >= 1:
			break
		elif not ban_button_pressed:
			_progress_ban.value = 0
			return
	_progress_ban.value = 0

	yield(UIService._ban_item_control(_panel), "completed")
	emit_signal("ban_item_pressed", self)


func _release_BanButton():
	ban_button_pressed = false
	if _ban_button.disabled: return
	if not ProgressData.settings.holding_button:
		emit_signal("ban_item_pressed", self)
		return


func cancel_ban_hold() -> void :
	ban_button_pressed = false


func _can_be_selected(can_be_selected: bool = true):
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP if can_be_selected else Control.MOUSE_FILTER_IGNORE


func _on_BanButton_pressed():
	if _ban_button.disabled: return
	if not ProgressData.settings.holding_button:
		emit_signal("ban_item_pressed", self)


func _on_DismantleButton_pressed():
	if _dismantle_button.disabled: return
	emit_signal("dismantle_button_pressed", self)


func _on_EffectButton0_pressed():
	SoundManager.play(Utils.get_rand_element(mechanize_weapons_sounds), 0, 0.1, true)
	effect_choice_selected = 0
	update_effect_choice_buttons_visuals()
	focus_buy_button()


func _on_EffectButton1_pressed():
	SoundManager.play(Utils.get_rand_element(mechanize_weapons_sounds), 0, 0.1, true)
	effect_choice_selected = 1
	update_effect_choice_buttons_visuals()
	focus_buy_button()

func focus_mecha_effect_choice() -> void :
	_effect_button_0.focus_mode = FOCUS_ALL
	_effect_button_1.focus_mode = FOCUS_ALL
	_effect_button_0.grab_focus()

func focus_buy_button() -> void :
	if not active:
		return
	_button.focus_mode = FOCUS_ALL
	_effect_button_0.release_focus()
	_effect_button_1.release_focus()
	_button.grab_focus()

func update_effect_choice_buttons_visuals() -> void :
	_effect_button_0.pressed = (effect_choice_selected == 0)
	_effect_button_1.pressed = (effect_choice_selected == 1)

	_set_button_state(_effect_button_0, effect_choice_selected == 0)
	_set_button_state(_effect_button_1, effect_choice_selected == 1)

func _set_button_state(button, is_active):
	if is_active:
		button.modulate = Color(1, 1, 1, 1)
	else:
		button.modulate = Color(0.35, 0.35, 0.35, 1)

func _reset_effect_choice_buttons_visuals() -> void :
	_effect_button_0.pressed = false
	_effect_button_1.pressed = false
	_effect_button_0.modulate = Color(1, 1, 1, 1)
	_effect_button_1.modulate = Color(1, 1, 1, 1)
