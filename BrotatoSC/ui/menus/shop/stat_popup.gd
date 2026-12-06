class_name StatPopup
extends BasePopup


export var description_min_width: = 460

var _use_screen_bounds: = false

onready var _icon = $MarginContainer / HBoxContainer / Icon
onready var _title = $MarginContainer / HBoxContainer / VBoxContainer / Title
onready var _description = $MarginContainer / HBoxContainer / VBoxContainer / Description


func _ready() -> void :
	_description.rect_min_size.x = description_min_width


func display_stat(button: Node, title: String, value: int, player_index: int) -> void :
	_use_screen_bounds = false
	_icon.visible = true
	_description.visible = true

	_icon.texture = ItemService.get_stat_icon(Keys.generate_hash(title.to_lower()))
	_title.text = title
	_description.text = ItemService.get_stat_description_text(Keys.generate_hash(title.to_lower()), value, player_index)

	show()
	set_pos_from(button, self)



func display_text(from: Control, title: String, description: String, icon: Texture = null, use_screen_bounds: bool = false) -> void :
	_use_screen_bounds = use_screen_bounds
	_icon.visible = icon != null
	_icon.texture = icon
	_description.visible = true

	_title.text = title
	_description.text = description

	show()
	set_pos_from(from, self)


func _get_parent_rect() -> Rect2:
	if _use_screen_bounds:
		return Rect2(0, 0, Utils.project_width, Utils.project_height)

	return ._get_parent_rect()


func _get_popup_width_factor() -> float:
	return 0.9
