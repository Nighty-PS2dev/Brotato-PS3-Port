extends HBoxContainer

signal focused(player_index)
signal unfocused(player_index)

const FOCUS_STYLEBOX = preload("res://resources/themes/panel/stat_panel.tres")

var _focus_stylebox: StyleBox = null

onready var _icon: Control = $MecaPartsIcon
onready var _label: Label = $MecaPartsLabel


func _ready() -> void :
	mouse_filter = MOUSE_FILTER_STOP

	for child in get_children():
		if child is Control:
			child.mouse_filter = MOUSE_FILTER_IGNORE

	var _error = connect("focus_entered", self, "_on_focus_entered")
	_error = connect("focus_exited", self, "_on_focus_exited")


func _on_focus_entered() -> void :
	var player_index = FocusEmulatorSignal.get_player_index(self)
	if player_index < 0:
		return

	_focus_stylebox = FOCUS_STYLEBOX.duplicate()

	if RunData.is_coop_run:
		_focus_stylebox.draw_center = true
		CoopService.change_stylebox_for_player(_focus_stylebox, player_index)
	else:
		_focus_stylebox.border_color = _label.get_color("font_color")

	update()
	emit_signal("focused", player_index)


func _on_focus_exited() -> void :
	_focus_stylebox = null
	update()

	var player_index = FocusEmulatorSignal.get_player_index(self)
	if player_index < 0:
		return

	emit_signal("unfocused", player_index)


func _draw() -> void :
	if _focus_stylebox == null:
		return

	var left: float = _icon.rect_position.x
	draw_style_box(_focus_stylebox, Rect2(left, 0, rect_size.x - left, rect_size.y))
