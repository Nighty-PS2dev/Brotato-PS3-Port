extends Control

const PLAYER_INDEX: = 0
const VERTICAL_BUTTON_SIZE: = Vector2(72, 72)
const HORIZONTAL_BUTTON_SIZE: = Vector2(56, 56)
const INPUT_ICON_SIZE: = 40.0
const ICON_MARGIN: = 6.0
const DLC_STAT_ICON_MARGIN: = 16.0
const DLC_STAT_LINK_WIDTH: = 2.0
const DLC_STAT_LINK_COLOR: = Color(1, 1, 1, 0.35)
const DLC_STAT_VERTICAL_BUTTON_SIZE: = Vector2(72, 48)
const DLC_STAT_HORIZONTAL_BUTTON_SIZE: = Vector2(40, 56)
const DLC_STAT_LINK_X: = 14.0
const DLC_STAT_LINK_END_MARGIN: = 6.0
const DLC_STAT_VERTICAL_ICON_MARGINS: = Rect2(24, 6, 12, 6)
const DLC_STAT_HORIZONTAL_ICON_MARGINS: = Rect2(6, 14, 4, 14)
const INACTIVE_ICON_COLOR: = Color(0.5, 0.5, 0.5, 0.35)
const LOGO_GAP: = 12.0
const OPEN_ACTION: = "ui_select"

export (NodePath) var fallback_focus_container_path
export (Vector2) var vertical_position: = Vector2(44, 110)
export (Vector2) var horizontal_position: = Vector2(290, 26)

var _buttons: = []
var _updates: = []
var _separators: = []
var _horizontal: = false
var _required_by: = {}
var _required_by_dlc_stat: = {}
var _focus_before_bar: Control = null
var _ignore_next_cancel_release: = false

onready var _panel: Control = $"%Panel"
onready var _content: BoxContainer = $"%Content"
onready var _buttons_container: BoxContainer = $"%Buttons"
onready var _input_icon: Control = $"%InputIcon"
onready var _logo: Control = $"%Logo"
onready var _logo_texture: TextureRect = $"%LogoTexture"
onready var _required_label: Label = $"%RequiredLabel"


func _ready() -> void :
	for update_type in [UpdateData.UpdateType.DLC, UpdateData.UpdateType.UPDATE]:
		var updates: = []
		for update in ItemService.update_data_list:
			if update != null and update.update_type == update_type and ProgressData.is_update_data_available(update):
				updates.push_back(update)

		if updates.empty():
			continue

		if not _buttons.empty():
			_add_separator()

		for update in updates:
			_add_button(update)
			for dlc_stat in ProgressData.DLC_STAT_ITEM_SETS:
				if ProgressData.DLC_STAT_ITEM_SETS[dlc_stat] == update.id:
					_add_dlc_stat_button(dlc_stat)

	visible = not _buttons.empty()
	_apply_layout()

	var _e = ProgressData.connect("item_sets_changed", self, "_on_item_sets_changed")


func set_horizontal(horizontal: bool) -> void :
	if horizontal == _horizontal:
		return

	_horizontal = horizontal
	_content = _replace_box(_content)
	_buttons_container = _replace_box(_buttons_container)
	_apply_layout()


func _apply_layout() -> void :
	var button_size: = HORIZONTAL_BUTTON_SIZE if _horizontal else VERTICAL_BUTTON_SIZE

	for button in _buttons:
		button.rect_min_size = button_size

	for i in _buttons.size():
		if _updates[i] is String:
			_place_dlc_stat_link(_buttons[i])
	for separator in _separators:
		separator.rect_min_size = Vector2(2, button_size.y) if _horizontal else Vector2(button_size.x, 2)

	_input_icon.rect_min_size = Vector2(INPUT_ICON_SIZE, 0) if _horizontal else Vector2(0, INPUT_ICON_SIZE)
	rect_position = horizontal_position if _horizontal else vertical_position
	_panel.rect_size = Vector2.ZERO
	_logo.hide()


func _replace_box(old_box: BoxContainer) -> BoxContainer:
	var new_box: BoxContainer = HBoxContainer.new() if _horizontal else VBoxContainer.new()
	new_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	new_box.add_constant_override("separation", old_box.get_constant("separation"))

	var parent: = old_box.get_parent()
	var index: = old_box.get_index()
	parent.remove_child(old_box)
	parent.add_child(new_box)
	parent.move_child(new_box, index)

	for child in old_box.get_children():
		old_box.remove_child(child)
		new_box.add_child(child)

	old_box.queue_free()
	return new_box


func _input(event: InputEvent) -> void :
	if not is_visible_in_tree():
		return

	var focused_index: = _get_focused_button_index()

	if _is_action_pressed(event, OPEN_ACTION):
		if focused_index >= 0:
			_leave_bar()
		else:
			_enter_bar()
		get_tree().set_input_as_handled()
		return

	if _ignore_next_cancel_release and _is_action_released(event, "ui_cancel"):
		_ignore_next_cancel_release = false
		get_tree().set_input_as_handled()
		return

	if focused_index < 0:
		return

	var previous_action: = "ui_left" if _horizontal else "ui_up"
	var next_action: = "ui_right" if _horizontal else "ui_down"
	var leave_action: = "ui_down" if _horizontal else "ui_right"
	var blocked_action: = "ui_up" if _horizontal else "ui_left"

	if _is_action_pressed(event, "ui_cancel"):
		_ignore_next_cancel_release = true
		_leave_bar()
		get_tree().set_input_as_handled()
	elif _is_action_pressed(event, leave_action):
		_leave_bar()
		get_tree().set_input_as_handled()
	elif _is_action_pressed(event, previous_action):
		_focus_button(max(0, focused_index - 1) as int)
		get_tree().set_input_as_handled()
	elif _is_action_pressed(event, next_action):
		_focus_button(min(_buttons.size() - 1, focused_index + 1) as int)
		get_tree().set_input_as_handled()
	elif _is_action_pressed(event, blocked_action):
		get_tree().set_input_as_handled()


func _add_button(update: UpdateData) -> void :
	var button: = Button.new()
	button.toggle_mode = true
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE

	var icon: = TextureRect.new()
	icon.name = "Icon"
	icon.texture = update.icon
	icon.expand = true
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.anchor_right = 1.0
	icon.anchor_bottom = 1.0
	icon.margin_left = ICON_MARGIN
	icon.margin_top = ICON_MARGIN
	icon.margin_right = - ICON_MARGIN
	icon.margin_bottom = - ICON_MARGIN
	button.add_child(icon)

	button.pressed = ProgressData.is_update_data_selected(update.id)
	_update_icon(button, update)

	var _e = button.connect("toggled", self, "_on_button_toggled", [button, update])
	_e = button.connect("focus_entered", self, "_show_logo", [button, update])
	_e = button.connect("mouse_entered", self, "_show_logo", [button, update])
	_e = button.connect("focus_exited", self, "_on_button_focus_exited")
	_e = button.connect("mouse_exited", self, "_on_button_focus_exited")

	_buttons_container.add_child(button)
	_buttons.push_back(button)
	_updates.push_back(update)


func _add_dlc_stat_button(dlc_stat: String) -> void :
	var button: = Button.new()
	button.toggle_mode = true
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE

	var icon: = TextureRect.new()
	icon.name = "Icon"
	icon.texture = ItemService.get_stat(Keys.generate_hash("stat_" + dlc_stat)).small_icon
	icon.expand = true
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.anchor_right = 1.0
	icon.anchor_bottom = 1.0
	icon.margin_left = DLC_STAT_ICON_MARGIN
	icon.margin_top = DLC_STAT_ICON_MARGIN
	icon.margin_right = - DLC_STAT_ICON_MARGIN
	icon.margin_bottom = - DLC_STAT_ICON_MARGIN
	button.add_child(icon)

	var link: = ColorRect.new()
	link.name = "Link"
	link.color = DLC_STAT_LINK_COLOR
	link.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(link)

	button.pressed = ProgressData.is_dlc_stat_selected(dlc_stat)

	var _e = button.connect("toggled", self, "_on_dlc_stat_button_toggled", [button, dlc_stat])
	_e = button.connect("focus_entered", self, "_show_logo", [button, dlc_stat])
	_e = button.connect("mouse_entered", self, "_show_logo", [button, dlc_stat])
	_e = button.connect("focus_exited", self, "_on_button_focus_exited")
	_e = button.connect("mouse_exited", self, "_on_button_focus_exited")

	_buttons_container.add_child(button)
	_buttons.push_back(button)
	_updates.push_back(dlc_stat)
	_refresh_dlc_stat_button(button, dlc_stat)


func _place_dlc_stat_link(button: Button) -> void :
	var icon: TextureRect = button.get_node("Icon")
	var link: ColorRect = button.get_node("Link")
	var gap: = float(_buttons_container.get_constant("separation"))
	var button_size: = DLC_STAT_HORIZONTAL_BUTTON_SIZE if _horizontal else DLC_STAT_VERTICAL_BUTTON_SIZE
	var icon_margins: = DLC_STAT_HORIZONTAL_ICON_MARGINS if _horizontal else DLC_STAT_VERTICAL_ICON_MARGINS

	button.rect_min_size = button_size
	icon.margin_left = icon_margins.position.x
	icon.margin_top = icon_margins.position.y
	icon.margin_right = - icon_margins.size.x
	icon.margin_bottom = - icon_margins.size.y

	if _horizontal:
		link.rect_position = Vector2( - gap, (button_size.y - DLC_STAT_LINK_WIDTH) / 2.0)
		link.rect_size = Vector2(gap + icon_margins.position.x - 2.0, DLC_STAT_LINK_WIDTH)
	else:
		link.rect_position = Vector2(DLC_STAT_LINK_X, - gap)
		link.rect_size = Vector2(DLC_STAT_LINK_WIDTH, gap + button_size.y - DLC_STAT_LINK_END_MARGIN)


func _is_dlc_stat_item_set_active(dlc_stat: String) -> bool:
	return ProgressData.has_item_set(ProgressData.DLC_STAT_ITEM_SETS[dlc_stat])


func _refresh_dlc_stat_button(button: Button, dlc_stat: String) -> void :
	button.disabled = not _is_dlc_stat_item_set_active(dlc_stat) or _required_by_dlc_stat.has(dlc_stat)
	var is_active = button.pressed and _is_dlc_stat_item_set_active(dlc_stat)
	button.get_node("Icon").modulate = Color.white if is_active else INACTIVE_ICON_COLOR


func _on_dlc_stat_button_toggled(pressed: bool, button: Button, dlc_stat: String) -> void :
	ProgressData.set_dlc_stat_selected(dlc_stat, pressed)
	_refresh_dlc_stat_button(button, dlc_stat)


func _add_separator() -> void :
	var separator: = ColorRect.new()
	separator.color = Color(1, 1, 1, 0.35)
	separator.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_buttons_container.add_child(separator)
	_separators.push_back(separator)


func set_required_item_sets(required_by: Dictionary, required_by_dlc_stat: Dictionary = {}) -> void :
	_required_by = required_by
	_required_by_dlc_stat = required_by_dlc_stat
	for i in _buttons.size():
		if _updates[i] is String:
			_refresh_dlc_stat_button(_buttons[i], _updates[i])
		else:
			_buttons[i].disabled = _required_by.has(_updates[i].id)


func _on_item_sets_changed() -> void :
	for i in _buttons.size():
		if _updates[i] is String:
			_buttons[i].set_pressed_no_signal(ProgressData.is_dlc_stat_selected(_updates[i]))
			_refresh_dlc_stat_button(_buttons[i], _updates[i])
			continue
		_buttons[i].set_pressed_no_signal(ProgressData.is_update_data_selected(_updates[i].id))
		_update_icon(_buttons[i], _updates[i])


func _update_icon(button: Button, update: UpdateData) -> void :
	button.get_node("Icon").modulate = update.color if button.pressed else INACTIVE_ICON_COLOR


func _on_button_toggled(pressed: bool, button: Button, update: UpdateData) -> void :
	ProgressData.set_item_set_selected(update.id, pressed)
	_update_icon(button, update)


func _get_focused_button_index() -> int:
	return _buttons.find(_get_focused_control())


func _set_buttons_focusable(focusable: bool) -> void :
	for button in _buttons:
		button.focus_mode = Control.FOCUS_ALL if focusable else Control.FOCUS_NONE


func _focus_button(index: int) -> void :
	_focus_control(_buttons[index])


func _enter_bar() -> void :
	_focus_before_bar = _get_focused_control()
	_set_buttons_focusable(true)
	_focus_button(0)


func _leave_bar() -> void :
	var target: = _focus_before_bar
	_focus_before_bar = null

	if not is_instance_valid(target) or not target.is_visible_in_tree() or target in _buttons:
		target = _get_fallback_focus()

	_set_buttons_focusable(false)

	if target != null:
		_focus_control(target)
	_logo.hide()


func _get_fallback_focus() -> Control:
	var container: = get_node_or_null(fallback_focus_container_path)
	if container == null or container.get_child_count() == 0 or not container.is_visible_in_tree():
		return null
	return container.get_child(0) as Control


func _show_logo(button: Button, update) -> void :
	if update is String:
		_logo_texture.visible = false
		_required_label.visible = true
		_required_label.text = tr(("stat_" + update).to_upper())
		if _required_by_dlc_stat.has(update):
			_required_label.text += "\n" + Text.text("ITEM_SET_REQUIRED_BY_CHARACTER", [PoolStringArray(_required_by_dlc_stat[update]).join(", ")])
	else:
		_logo_texture.visible = true
		_logo_texture.texture = update.baner_logo
		_required_label.visible = _required_by.has(update.id)
		if _required_label.visible:
			_required_label.text = Text.text("ITEM_SET_REQUIRED_BY_CHARACTER", [PoolStringArray(_required_by[update.id]).join(", ")])
	_logo.rect_size = Vector2.ZERO

	var logo_size: = _logo.get_combined_minimum_size()
	var button_position: = button.rect_global_position - rect_global_position

	if _horizontal:
		_logo.rect_position = Vector2(
			max( - rect_position.x, button_position.x + (button.rect_size.x - logo_size.x) / 2.0), 
			_panel.rect_position.y + _panel.rect_size.y + LOGO_GAP
		)
	else:
		_logo.rect_position = Vector2(
			_panel.rect_position.x + _panel.rect_size.x + LOGO_GAP, 
			button_position.y + (button.rect_size.y - logo_size.y) / 2.0
		)
	_logo.show()


func _on_button_focus_exited() -> void :
	call_deferred("_refresh_after_focus_change")


func _refresh_after_focus_change() -> void :
	var focused_index: = _get_focused_button_index()
	if focused_index >= 0:
		_show_logo(_buttons[focused_index], _updates[focused_index])
		return

	_set_buttons_focusable(false)

	for button in _buttons:
		if button.get_global_rect().has_point(get_global_mouse_position()):
			return

	_logo.hide()


func _is_waiting_for_players() -> bool:
	return RunData.is_coop_run and RunData.get_player_count() == 0


func _is_action_pressed(event: InputEvent, action: String) -> bool:
	if _is_waiting_for_players():
		return event.is_action_pressed(action)
	return Utils.is_player_action_pressed(event, PLAYER_INDEX, action)


func _is_action_released(event: InputEvent, action: String) -> bool:
	if _is_waiting_for_players():
		return event.is_action_released(action)
	return Utils.is_player_action_released(event, PLAYER_INDEX, action)


func _get_focused_control() -> Control:
	if _is_waiting_for_players():
		return get_focus_owner()
	return Utils.get_player_focused_control(self, PLAYER_INDEX)


func _focus_control(control: Control) -> void :
	if _is_waiting_for_players():
		control.call_deferred("grab_focus")
	else:
		Utils.focus_player_control(control, PLAYER_INDEX)
