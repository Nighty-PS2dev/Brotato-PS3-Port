class_name StatContainer
extends Container

signal focused(button, title, value, player_index)
signal unfocused(player_index)
signal hovered(button, title, value, player_index)
signal unhovered(player_index)

export (String) var key
onready var key_hash: int = Keys.generate_hash(key.to_lower())

var color_override: Color = Color.black
var negative_color_override: Color = Color.black
var use_negative_color_override: bool = false
onready var _icon = $VBoxContainer / HBoxContainer / Icon
onready var _label = $VBoxContainer / HBoxContainer / Label
onready var _value = $VBoxContainer / HBoxContainer / Value
onready var _dual_container = $VBoxContainer / dual_container
onready var _bar_left: ProgressBar = $"%bar_left"
onready var _bar_right: ProgressBar = $"%bar_right"

func enable_focus() -> void :
	focus_mode = FOCUS_ALL


func disable_focus() -> void :
	focus_mode = FOCUS_NONE


func init_label_focus() -> void :
	_label.focus_mode = FOCUS_NONE
	_label.mouse_filter = MOUSE_FILTER_PASS


func update_player_stat(player_index: int) -> void :
	assert (key_hash != Keys.empty_hash)
	var stat_value: float = Utils.get_stat(key_hash, player_index)
	var stat = ItemService.get_stat(key_hash)
	var value_text = str(stat_value as int)

	_icon.texture = ItemService.get_stat_small_icon(key_hash)
	_label.text = key

	if key_hash == Keys.stat_dodge_hash:
		var dodge_cap = RunData.get_player_effect(Keys.dodge_cap_hash, player_index)
		if (dodge_cap < stat_value or dodge_cap < 60):
			value_text += " | " + str(dodge_cap as int)
	elif key_hash == Keys.stat_max_hp_hash:
		var hp_cap = RunData.get_player_effect(Keys.hp_cap_hash, player_index)
		if hp_cap < Utils.LARGE_NUMBER:
			value_text += " | " + str(hp_cap as int)
	elif key_hash == Keys.stat_speed_hash:
		var speed_cap = RunData.get_player_effect(Keys.speed_cap_hash, player_index)
		if speed_cap < Utils.LARGE_NUMBER:
			value_text += " | " + str(speed_cap as int)
	elif key_hash == Keys.stat_crit_chance_hash:
		var crit_chance_cap = RunData.get_player_effect(Keys.crit_chance_cap_hash, player_index)
		if crit_chance_cap < Utils.LARGE_NUMBER:
			value_text += " | " + str(crit_chance_cap as int)
	elif key_hash == Keys.stat_curse_hash:
		var curse_cap = RunData.get_player_effect(Keys.curse_cap_hash, player_index)
		if stat_value < 0.0:
			value_text += " | " + str(curse_cap as int)
	elif key_hash == Keys.stat_evolution_hash:
		if stat_value < 0.0:
			value_text = str(abs(stat_value) as int)

	_value.text = value_text

	_dual_container.visible = stat.has_negative_color_override

	if stat.color_override != Color.black and stat.has_negative_color_override:
		_bar_right.modulate = stat.color_override
		_bar_left.modulate = stat.negative_color_override

		if key_hash == Keys.stat_evolution_hash and RunData.is_dual_evolution(player_index):
			_label.add_color_override("font_color", Color.white)
			_value.add_color_override("font_color", Color.white)
			_bar_right.value = stat_value
			_bar_left.value = _bar_left.max_value - stat_value
		elif stat_value > 0:
			_label.add_color_override("font_color", stat.color_override)
			_value.add_color_override("font_color", stat.color_override)
			_bar_right.value = stat_value
			_bar_left.value = _bar_left.max_value
		elif stat_value < 0:
			_label.add_color_override("font_color", stat.negative_color_override)
			_value.add_color_override("font_color", stat.negative_color_override)
			_bar_right.value = 0.0
			_bar_left.value = _bar_left.max_value + stat_value
		else:
			_label.add_color_override("font_color", Color.white)
			_value.add_color_override("font_color", Color.white)
			_bar_right.value = 0.0
			_bar_left.value = _bar_left.max_value
	elif stat.color_override != Color.black:
		_label.add_color_override("font_color", stat.color_override)
		_value.add_color_override("font_color", stat.color_override)
	elif stat_value > 0:
		_label.add_color_override("font_color", ProgressData.settings.color_positive)
		_value.add_color_override("font_color", ProgressData.settings.color_positive)
	elif stat_value < 0:
		_label.add_color_override("font_color", ProgressData.settings.color_negative)
		_value.add_color_override("font_color", ProgressData.settings.color_negative)
	else:
		_label.add_color_override("font_color", Color.white)
		_value.add_color_override("font_color", Color.white)


func _on_StatContainer_focus_entered():
	_on_focused_or_hovered("focused", self)


func _on_StatContainer_focus_exited():
	_on_unfocused_or_unhovered("unfocused", self)


func _on_Label_mouse_entered():
	_on_focused_or_hovered("hovered", _label)


func _on_Label_mouse_exited():
	_on_unfocused_or_unhovered("unhovered", _label)


func _on_Label_focus_entered():
	_on_focused_or_hovered("focused", _label)


func _on_Label_focus_exited():
	_on_unfocused_or_unhovered("unfocused", _label)


func _on_focused_or_hovered(signal_name: String, target: Control):
	var player_index = FocusEmulatorSignal.get_player_index(target)
	if player_index < 0:
		push_error("Focus emulator signal not triggered")
		return

	_apply_focus_theme(player_index)
	emit_signal(signal_name, self, key, Utils.get_stat(key_hash, player_index), player_index)


func _on_unfocused_or_unhovered(signal_name: String, target: Control):
	remove_stylebox_override("panel")

	var player_index = FocusEmulatorSignal.get_player_index(target)
	if player_index < 0:
		push_error("Focus emulator signal not triggered")
		return

	emit_signal(signal_name, player_index)


func _apply_focus_theme(player_index: int) -> void :
	var stylebox_override: = get_stylebox("panel").duplicate()

	if RunData.is_coop_run:
		stylebox_override.draw_center = true
		CoopService.change_stylebox_for_player(stylebox_override, player_index)
	else:
		stylebox_override.border_color = _label.get_color("font_color")

	add_stylebox_override("panel", stylebox_override)
