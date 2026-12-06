class_name ItemDescription
extends VBoxContainer

const SCROLL_SPEED: = 600.0
const MOUSE_SCROLL_STEP: = 70.0

signal mouse_hovered_category
signal mouse_exited_category

export (PackedScene) var effect_line
export (bool) var expand_indefinitely = true
export (bool) var show_details = true
export (bool) var show_player_stats = false
export (bool) var hide_description_if_locked_in_codex: = false
export (bool) var silhouette_locked_items: = false
export (bool) var allow_scroll_when_crowded: = false
export (int) var max_effects_before_scroll: = 6
export (int) var max_lines_before_scroll: = 0

var item: ItemParentData
onready var icon_panel: Panel = get_node_or_null("%IconPanel")

onready var _icon: TextureRect = get_node_or_null("HBoxContainer/IconPanel/Icon")
onready var _name = get_node_or_null("%Name")
onready var _category = get_node_or_null("%Category")
onready var _name_scroll_container: ScrollContainer = get_node_or_null("HBoxContainer/ScrollContainer")

onready var _vbox_container = $"%VBoxContainer" as VBoxContainer
onready var _effects = $"%Effects" as VBoxContainer
onready var _weapon_stats: RichTextLabel = get_node_or_null("%WeaponStats")
onready var _player_stat_descr_l: RichTextLabel = get_node_or_null("%PlayerStatsDescr_left")
onready var _player_stat_descr_r: RichTextLabel = get_node_or_null("%PlayerStatsDescr_right")

onready var _scroll_container = $"%ScrollContainer"
onready var _default_scroll_min_height: float = _scroll_container.rect_min_size.y
onready var _effects_scrolled = $"%Effects_scrolled" as VBoxContainer
onready var _weapon_stats_scrolled: RichTextLabel = get_node_or_null("%WeaponStats_scrolled")
onready var _player_stat_descr_scrolled_l: RichTextLabel = get_node_or_null("%PlayerStatsDescr_scrolled_left")
onready var _player_stat_descr_scrolled_r: RichTextLabel = get_node_or_null("%PlayerStatsDescr_scrolled_right")

onready var _icon_item_set: TextureRect = get_node_or_null("%icon_item_set")

var _player_index: = 0


func _ready() -> void :
	_vbox_container.visible = show_details and expand_indefinitely
	_scroll_container.visible = show_details and not expand_indefinitely
	set_process_input(false)

func _process(delta: float) -> void :
	_scroll_container.scroll_vertical += Utils.get_player_rjoy_vector(_player_index).y * SCROLL_SPEED * delta

func _notification(what):
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		if is_instance_valid(_scroll_container):
			_set_scroll_input_enabled(_scroll_container.visible)


func get_scroll_container() -> ScrollContainer:
	return _scroll_container


func reduce_scroll_min_height(amount: float) -> void :
	_scroll_container.rect_min_size.y = max(0.0, _default_scroll_min_height - amount)


func _set_scroll_input_enabled(enabled: bool) -> void :
	set_process(enabled)
	set_process_input(enabled)


func _input(event: InputEvent) -> void :
	if not allow_scroll_when_crowded or not is_visible_in_tree() or not _scroll_container.visible:
		return

	if not event is InputEventMouseButton or not event.pressed:
		return

	var direction: = 0.0

	if event.button_index == BUTTON_WHEEL_UP:
		direction = - 1.0
	elif event.button_index == BUTTON_WHEEL_DOWN:
		direction = 1.0
	else:
		return

	if _scroll_container.get_v_scrollbar().max_value <= _scroll_container.rect_size.y:
		return

	if not get_global_rect().has_point(get_global_mouse_position()) and not _owns_mouse_wheel():
		return

	_scroll_container.scroll_vertical += direction * MOUSE_SCROLL_STEP
	get_viewport().set_input_as_handled()


func _owns_mouse_wheel() -> bool:
	if not RunData.is_coop_run or RunData.get_player_count() <= 1:
		return true

	return not CoopService.is_player_using_gamepad(_player_index)


func set_item(item_data: ItemParentData, player_index: int, item_count: = 1) -> void :
	item = item_data
	_player_index = player_index

	_update_scroll_mode(item_data)

	icon_panel.set_count(item_count)

	_category.show()

	_name.text = item_data.get_name_text()
	_icon.texture = item_data.get_icon()
	_name.modulate = ItemService.get_color_from_tier(item_data.tier)

	icon_panel._update_stylebox(item_data.is_cursed, item_data.tier, item_data.is_meca, item_data.is_mutant)

	get_player_stats( - 1).visible = show_player_stats
	get_player_stats(1).visible = show_player_stats

	if show_player_stats:
		get_player_stats( - 1).bbcode_text = item_data._get_item_player_stats_description( - 1)
		get_player_stats(1).bbcode_text = item_data._get_item_player_stats_description(1)

	var update_data: UpdateData = ItemService.get_update_data_from_item(item_data)
	if update_data == null:
		_icon_item_set.visible = false
	else:
		_icon_item_set.visible = true
		_icon_item_set.texture = update_data.icon

	if item_data is DifficultyData and item_data.effects.size() == 0:
		get_effects().bbcode_text = item_data.description
	else:
		if item_data._is_locked_in_codex() and hide_description_if_locked_in_codex:
			var quantity_needed: int = item_data.unlock_codex_descr_after_get_it - item_data._get_bought_times()
			_generate_special_description_effects(Text.text("CODEX_NEED_TO_BUY_MORE", [str(quantity_needed)], [Sign.NEGATIVE]), null, true)
		else:
			_generate_description_effects(player_index, item_data.effects, true, true, item_data.mutation_removed_effects)
	get_effects().visible = get_effects().get_child_count() > 0

	if item_data is WeaponData:
		if not (hide_description_if_locked_in_codex and item_data._is_locked_in_codex()):
			get_weapon_stats().show()
			get_weapon_stats().bbcode_text = item_data.get_weapon_stats_text(player_index)
			if get_weapon_stats().bbcode_text == "":
				get_weapon_stats().hide()
			_category.text = tr(ItemService.get_weapon_sets_text(item_data.sets))
		else:
			get_weapon_stats().hide()
	else:
		get_weapon_stats().hide()
		if item_data is CharacterData:
			_category.text = tr("CHARACTER")
		elif item_data is UpgradeData:
			_category.text = tr("UPGRADE")
			icon_panel._replace_with_positive_color()
		elif item_data is DifficultyData:
			_category.text = tr("DIFFICULTY")
		else:
			var is_pet = item_data.is_pet_item()
			var is_structure = item_data.is_structure_item()
			if item_data.max_nb == 1:
				if is_pet:
					if is_structure:
						_category.text = tr("PET") + ", " + tr("STRUCTURE") + ", " + tr("UNIQUE")
					else:
						_category.text = tr("PET") + ", " + tr("UNIQUE")
				elif is_structure:
					_category.text = tr("STRUCTURE") + ", " + tr("UNIQUE")
				else:
					_category.text = tr("UNIQUE")
			elif item_data.max_nb != - 1 and item_data.max_nb != 0:
				if is_pet:
					if is_structure:
						_category.text = tr("PET") + ", " + tr("STRUCTURE") + ", " + Text.text("LIMITED", [str(RunData.get_nb_item(item_data.my_id_hash, player_index)), str(item_data.max_nb)])
					else:
						_category.text = tr("PET") + ", " + Text.text("LIMITED", [str(RunData.get_nb_item(item_data.my_id_hash, player_index)), str(item_data.max_nb)])
				elif is_structure:
					_category.text = tr("STRUCTURE") + ", " + Text.text("LIMITED", [str(RunData.get_nb_item(item_data.my_id_hash, player_index)), str(item_data.max_nb)])
				else:
					_category.text = Text.text("LIMITED", [str(RunData.get_nb_item(item_data.my_id_hash, player_index)), str(item_data.max_nb)])
			else:
				if is_pet:
					if is_structure:
						_category.text = tr("PET") + ", " + tr("STRUCTURE")
					else:
						_category.text = tr("PET")
				elif is_structure:
					_category.text = tr("STRUCTURE")
				else:
					_category.text = tr("ITEM")

	if silhouette_locked_items and item_data._is_silhouette_in_codex():
		_icon.modulate = Color(0, 0, 0, 1)
		_name.text = "???"
		_category.text = ""
	else:
		_icon.modulate = Color(1, 1, 1, 1)

func _update_scroll_mode(item_data: ItemParentData) -> void :
	if not allow_scroll_when_crowded:
		return

	var should_expand: bool = not _is_crowded_evolved_item(item_data) and not _is_too_long(item_data)
	should_expand = false
	if should_expand != expand_indefinitely:
		var leaving: VBoxContainer = get_effects()
		expand_indefinitely = should_expand

		for child in leaving.get_children():
			child.queue_free()

		_vbox_container.visible = show_details and expand_indefinitely
		_scroll_container.visible = show_details and not expand_indefinitely

	_set_scroll_input_enabled(_scroll_container.visible)


func _is_crowded_evolved_item(item_data: ItemParentData) -> bool:
	var is_meca_weapon: bool = item_data is WeaponData and item_data.is_meca

	if not is_meca_weapon and not item_data.is_mutant:
		return false

	var nb_lines: int = item_data.mutation_removed_effects.size()

	for effect in item_data.effects:
		if not effect is EffectOption:
			nb_lines += 1

	return nb_lines > max_effects_before_scroll


func _is_too_long(item_data: ItemParentData) -> bool:
	if max_lines_before_scroll <= 0:
		return false

	var nb_lines: = 0

	for effect in item_data.effects:
		if not effect is EffectOption:
			nb_lines += 2

	if item_data is WeaponData:
		nb_lines += item_data.get_weapon_stats_text(_player_index).split("\n").size()

	return nb_lines > max_lines_before_scroll


func _generate_description_effects(player_index, effects: Array, colored: bool = true, activate_tab: bool = true, removed_effects: Array = []):
	var _effect = get_effects()

	for child in _effect.get_children():
		child.queue_free()

	for effect in effects:
		if not effect is EffectOption:
			var line: EffectLine = effect_line.instance()
			_effect.add_child(line)
			line._display_effect(player_index, effect, colored, activate_tab)

	for effect in removed_effects:
		var line: EffectLine = effect_line.instance()
		_effect.add_child(line)
		line._display_effect(player_index, effect, colored, activate_tab, true)

	if item.tracking_text != "[EMPTY]":
		var line: EffectLine = effect_line.instance()
		_effect.add_child(line)
		line._display_special_text(item._get_tracking_text(player_index), null)



func _generate_special_description_effects(text: String, icon: Texture = null, locked_item: bool = false):
	var _effect = get_effects()

	for child in _effect.get_children():
		child.queue_free()

	var line: EffectLine = effect_line.instance()
	_effect.add_child(line)
	line._display_special_text(text, icon, locked_item)


func set_custom_data(name: String, icon: Resource) -> void :
	_name.text = name
	_name.modulate = Color.white
	_icon.texture = icon
	_category.hide()

	get_weapon_stats().hide()
	get_effects().hide()
	item = null


func set_effect_choice_under_name(enabled: bool) -> void :
	_category.visible = not enabled
	_name_scroll_container.scroll_vertical_enabled = not enabled


func get_weapon_stats() -> RichTextLabel:
	return _weapon_stats if expand_indefinitely else _weapon_stats_scrolled


func get_player_stats(side: int = 0) -> RichTextLabel:
	if side <= 0:
		return _player_stat_descr_l if expand_indefinitely else _player_stat_descr_scrolled_l
	else:
		return _player_stat_descr_r if expand_indefinitely else _player_stat_descr_scrolled_r


func get_effects() -> VBoxContainer:
	return _effects if expand_indefinitely else _effects_scrolled


func _on_Category_mouse_entered() -> void :
	emit_signal("mouse_hovered_category")


func _on_Category_mouse_exited() -> void :
	emit_signal("mouse_exited_category")
