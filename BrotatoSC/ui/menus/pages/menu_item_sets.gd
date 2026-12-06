extends Control
class_name MenuItemSets

signal back_button_pressed

onready var update_entry_container: Container = $"%UpdateEntryContainer"
onready var update_logo_text: TextureRect = $"%update_logo_texture"
onready var update_banner_text: TextureRect = $"%update_banner_texture"
onready var update_icon_text: TextureRect = $"%update_icon_texture"
onready var inventory_characters: InventoryContainer = $"%Inventory_characters"
onready var inventory_weapons: InventoryContainer = $"%Inventory_weapons"
onready var inventory_items: InventoryContainer = $"%Inventory_items"
onready var inventory_meca_items: InventoryContainer = $"%Inventory_meca_items"
onready var inventory_mutant_items: InventoryContainer = $"%Inventory_mutant_items"
onready var _popup_manager = $"%PopupManager"
onready var _item_popup = $ItemPopup
onready var _stat_popup = $StatPopup
onready var _animation_player: AnimationPlayer = $"%menu_animation"

export var update_entry_button_scene: PackedScene

const DLC_STAT_ENTRY_HEIGHT: = 80.0
const DLC_STAT_INDENT: = 48.0
const DLC_STAT_CONNECTOR_X: = 18.0
const DLC_STAT_CONNECTOR_WIDTH: = 6.0
const DLC_STAT_CONNECTOR_OVERLAP: = 12.0
const DLC_STAT_CONNECTOR_GAP: = 6.0
const DLC_STAT_CONNECTOR_COLOR: = Color(0.12, 0.11, 0.1)

var _popup_manager_initialized: = false
var _dlc_stat_entries: = {}

onready var focus_before_created: Control = get_focus_owner()

func _ready():
	var has_dlc_entry: = false

	for update in ItemService.update_data_list:
		if not ProgressData.is_update_data_available(update):
			continue

		var button: UpdateEntryButton = update_entry_button_scene.instance()
		button._set_entry(update)
		update_entry_container.add_child(button)
		if update.update_type == UpdateData.UpdateType.DLC:
			has_dlc_entry = true
			update_entry_container.move_child(button, 1)

		button.get_node("Button").set_pressed(ProgressData.is_update_data_selected(update.id))
		button.get_node("Button").connect("focus_entered", self, "_focus", [button])
		button.get_node("Button").connect("toggled", self, "_toggle_update_button", [button])

	update_entry_container.get_node("extensions_containers").visible = has_dlc_entry
	_add_dlc_stat_entries()
	var _e = ProgressData.connect("item_sets_changed", self, "_refresh_dlc_stat_entries")

	var first_button: = _get_first_entry_button()
	if first_button != null:
		_focus(first_button)

	if not _popup_manager_initialized:
		_popup_manager_initialized = true
		_popup_manager.connect_inventory_container(inventory_weapons)
		_popup_manager.connect_inventory_container(inventory_characters)
		_popup_manager.connect_inventory_container(inventory_items)
		_popup_manager.connect_inventory_container(inventory_meca_items)
		_popup_manager.connect_inventory_container(inventory_mutant_items)
		for popup_player_index in RunData.get_player_count():
			
			_popup_manager.add_item_popup(_item_popup, popup_player_index)
			_popup_manager.add_stat_popup(_stat_popup, popup_player_index)
		_item_popup.ignore_mouse_outside_card()
		for inventory in [inventory_weapons, inventory_characters, inventory_items, inventory_meca_items, inventory_mutant_items]:
			var _err = inventory._elements.connect("element_hovered", self, "_on_element_focused")
			_err = inventory._elements.connect("element_focused", self, "_on_element_focused")
			_err = inventory._elements.connect("element_unhovered", self, "_on_element_unfocused")
			_err = inventory._elements.connect("element_unfocused", self, "_on_element_unfocused")

func init() -> void :
	_animation_player.play("opening")
	focus_before_created = get_focus_owner()

	for child in update_entry_container.get_children():
		if child is UpdateEntryButton:
			child.get_node("Button").set_pressed_no_signal(ProgressData.is_update_data_selected(child._get_update().id))
			child._set_entry(child._get_update())

	_refresh_dlc_stat_entries()

	var first_button: = _get_first_entry_button()
	if first_button != null:
		_focus(first_button)
		first_button.get_node("Button").grab_focus()


func _add_dlc_stat_entries() -> void :
	for dlc_stat in ProgressData.DLC_STAT_ITEM_SETS:
		var dlc_entry: = _get_entry_button(ProgressData.DLC_STAT_ITEM_SETS[dlc_stat])
		if dlc_entry == null:
			continue

		var row: = HBoxContainer.new()
		row.name = dlc_stat + "_stat_row"
		row.add_constant_override("separation", 0)
		row.add_child(_create_dlc_stat_connector())

		var entry = update_entry_button_scene.instance()
		entry.rect_min_size = Vector2(0, DLC_STAT_ENTRY_HEIGHT)
		row.add_child(entry)

		update_entry_container.add_child(row)
		update_entry_container.move_child(row, dlc_entry.get_index() + 1)

		var button: Button = entry.get_node("Button")
		button.expand_icon = false
		button.icon_align = Button.ALIGN_LEFT
		button.icon = ItemService.get_stat(Keys.generate_hash("stat_" + dlc_stat)).small_icon
		button.text = ("stat_" + dlc_stat).to_upper()
		button.set_pressed(ProgressData.is_dlc_stat_selected(dlc_stat))
		button.connect("toggled", self, "_toggle_dlc_stat_button", [dlc_stat])
		_dlc_stat_entries[dlc_stat] = entry

	_refresh_dlc_stat_entries()


func _get_entry_button(update_id: String) -> UpdateEntryButton:
	for child in update_entry_container.get_children():
		if child is UpdateEntryButton and child._get_update().id == update_id:
			return child
	return null


func _create_dlc_stat_connector() -> Control:
	var connector: = Control.new()
	connector.rect_min_size = Vector2(DLC_STAT_INDENT, 0)
	connector.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var vertical: = ColorRect.new()
	vertical.color = DLC_STAT_CONNECTOR_COLOR
	vertical.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vertical.anchor_bottom = 0.5
	vertical.margin_left = DLC_STAT_CONNECTOR_X
	vertical.margin_right = DLC_STAT_CONNECTOR_X + DLC_STAT_CONNECTOR_WIDTH
	vertical.margin_top = - DLC_STAT_CONNECTOR_OVERLAP
	vertical.margin_bottom = DLC_STAT_CONNECTOR_WIDTH / 2.0
	connector.add_child(vertical)

	var horizontal: = ColorRect.new()
	horizontal.color = DLC_STAT_CONNECTOR_COLOR
	horizontal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	horizontal.anchor_top = 0.5
	horizontal.anchor_bottom = 0.5
	horizontal.anchor_right = 1.0
	horizontal.margin_left = DLC_STAT_CONNECTOR_X
	horizontal.margin_top = - DLC_STAT_CONNECTOR_WIDTH / 2.0
	horizontal.margin_bottom = DLC_STAT_CONNECTOR_WIDTH / 2.0
	horizontal.margin_right = - DLC_STAT_CONNECTOR_GAP
	connector.add_child(horizontal)

	return connector


func _refresh_dlc_stat_entries() -> void :
	for dlc_stat in _dlc_stat_entries:
		var entry = _dlc_stat_entries[dlc_stat]
		var button: Button = entry.get_node("Button")
		var item_set_active = ProgressData.has_item_set(ProgressData.DLC_STAT_ITEM_SETS[dlc_stat])

		button.disabled = not item_set_active
		button.set_pressed_no_signal(ProgressData.is_dlc_stat_selected(dlc_stat))
		var is_lit = button.pressed and item_set_active
		var light: TextureRect = entry.get_node("TextureRect")
		light.texture = entry.texture_on if is_lit else entry.texture_off
		light.modulate = ProgressData.settings.color_positive if is_lit else Color.white
		entry.modulate.a = 1.0 if item_set_active else 0.5


func _toggle_dlc_stat_button(button_pressed: bool, dlc_stat: String) -> void :
	ProgressData.set_dlc_stat_selected(dlc_stat, button_pressed)


func _get_first_entry_button() -> UpdateEntryButton:
	for child in update_entry_container.get_children():
		if child is UpdateEntryButton:
			return child
	return null

func _input(event):
	if not self.visible:
		return

	if event.is_action_released("ui_cancel"):
		_on_BackButton_pressed()

func _on_BackButton_pressed() -> void :
	_animation_player.play("close")
	yield(_animation_player, "animation_finished")
	focus_before_created.grab_focus()
	emit_signal("back_button_pressed")

func _toggle_update_button(button_pressed: bool, _button: UpdateEntryButton) -> void :
	ProgressData.set_item_set_selected(_button._get_update().id, button_pressed)

func _focus(_button: UpdateEntryButton) -> void :
	var update: UpdateData = _button._get_update()

	update_logo_text.texture = update.baner_logo
	update_banner_text.texture = update.baner_illu
	update_icon_text.texture = update.icon
	update_icon_text.modulate = update.color

	var character_items: Array = []
	for character in update.item_set.characters:
		character_items.append(_with_lock_state(character, DebugService.unlock_all_chars or ProgressData.characters_unlocked.has(character.my_id_hash)))

	var replacement_ids: = _get_replacement_ids(update.item_set.items)
	var normal_items: Array = []
	for item in update.item_set.items:
		if not _is_hidden_in_item_set(item) and not replacement_ids.has(item.my_id):
			normal_items.append(_with_item_lock_state(item))

	_fill_inventory(inventory_characters, "CHARACTERS", character_items)
	_fill_inventory(inventory_items, "ITEM", normal_items)

	
	
	var meca_items: Array = []
	var mutant_items: Array = []
	if update.item_set is PrimalDreadItemSetData:
		for item in update.item_set.meca_items:
			meca_items.append(_with_item_lock_state(item))
		for item in update.item_set.mutant_items:
			mutant_items.append(_with_item_lock_state(item))
		for item in update.item_set.evolution_items:
			meca_items.append(_with_item_lock_state(item))
			mutant_items.append(_with_item_lock_state(item))

	_fill_evolution_inventory(inventory_meca_items, "MECA_ITEMS", meca_items)
	_fill_evolution_inventory(inventory_mutant_items, "MUTANT_ITEMS", mutant_items)

	var weapons: Array
	for weapon in update.item_set.weapons:
		if weapon.previous_upgrade == null:
			weapons.append(_with_lock_state(weapon, ProgressData.weapons_unlocked.has(weapon.weapon_id_hash)))
	_fill_inventory(inventory_weapons, "WEAPONS", weapons)


func _with_item_lock_state(item: ItemParentData) -> ItemParentData:
	return _with_lock_state(item, ProgressData.items_unlocked.has(item.my_id_hash))


func _with_lock_state(element: ItemParentData, is_unlocked: bool) -> ItemParentData:
	var copy: ItemParentData = element.duplicate()
	copy.is_locked = not is_unlocked
	return copy


func _on_element_focused(element: InventoryElement) -> void :
	if element.item != null and element.item.is_locked:
		call_deferred("_show_locked_popup", element)


func _show_locked_popup(element: InventoryElement) -> void :
	if not is_instance_valid(element):
		return

	_item_popup.hide()
	_stat_popup.display_text(element, "???", _get_unlock_description(element.item))


func _on_element_unfocused(element: InventoryElement) -> void :
	if element.item != null and element.item.is_locked:
		_stat_popup.hide()


func _get_unlock_description(element: ItemParentData) -> String:
	var reward_type: int = RewardType.ITEM
	if element is CharacterData:
		reward_type = RewardType.CHARACTER
	elif element is WeaponData:
		reward_type = RewardType.WEAPON

	var challenge = ChallengeService.find_challenge_from_reward(reward_type, element)
	return challenge.get_description_text() if challenge != null else "???"


func _get_replacement_ids(items: Array) -> Array:
	var ids: = []
	for item in items:
		if item is ItemData and item.replaced_by != null:
			ids.append(item.replaced_by.my_id)
	return ids


func _is_hidden_in_item_set(item: ItemParentData) -> bool:
	var dlc_data = ItemService.get_dlc_data_by_id("primal_dread")
	return dlc_data != null and dlc_data.is_tumor(item)




func _fill_inventory(inventory: InventoryContainer, label: String, elements: Array) -> void :
	inventory.visible = elements.size() > 0
	if inventory.visible:
		inventory.set_data(label, 0, elements)




func _fill_evolution_inventory(inventory: InventoryContainer, label: String, elements: Array) -> void :
	_fill_inventory(inventory, label, elements)

	if not inventory.visible:
		return

	var title: Label = inventory.get_label()
	title.mouse_filter = Control.MOUSE_FILTER_STOP

	if not title.is_connected("mouse_entered", self, "_on_section_title_hovered"):
		title.connect("mouse_entered", self, "_on_section_title_hovered", [title, label])
		title.connect("mouse_exited", self, "_on_section_title_unhovered")


func _on_section_title_hovered(title: Label, label: String) -> void :
	_stat_popup.display_text(title, tr(label), tr(label + "_DESCRIPTION"))


func _on_section_title_unhovered() -> void :
	_stat_popup.hide()
