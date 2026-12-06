extends HBoxContainer

const ARG_PLACEHOLDER: = "{0}"

var _forced_color = null

onready var _text_label: Label = $TextLabel
onready var _meca_parts_icon: TextureRect = $MecaPartsIcon
onready var _end_label: Label = $EndLabel


func _ready() -> void :
	hide()


func update_button(text: String, cost: int, forced_color = null) -> void :
	var button: Button = get_parent()
	var split_text: = text.split(ARG_PLACEHOLDER)

	button.text = ""
	_text_label.text = split_text[0] + str(cost)
	_end_label.text = split_text[1] if split_text.size() > 1 else ""
	_forced_color = forced_color

	var font: Font = button.get_font("font")

	for label in [_text_label, _end_label]:
		label.add_font_override("font", font)

	_meca_parts_icon.rect_min_size = Vector2(font.get_height(), font.get_height())

	show()
	_update_font_color()


func _process(_delta: float) -> void :
	if visible:
		_update_font_color()


func _update_font_color() -> void :
	var button: Button = get_parent()
	var color: Color

	if _forced_color != null:
		color = _forced_color
	else:
		var color_name: = "font_color"

		if button.disabled:
			color_name = "font_color_disabled"
		elif button.pressed:
			color_name = "font_color_pressed"
		elif button.has_focus():
			color_name = "font_color_focus"
		elif button.is_hovered():
			color_name = "font_color_hover"

		color = button.get_color(color_name)

	for label in [_text_label, _end_label]:
		label.add_color_override("font_color", color)
