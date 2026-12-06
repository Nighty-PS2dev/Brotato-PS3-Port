extends HBoxContainer
class_name UpdateEntryButton

var update: UpdateData

export var texture_on: Texture
export var texture_off: Texture


func _ready():
	UIService.connect("update_positive_color", self, "_update_positive_color")


func _set_entry(_update: UpdateData):
	update = _update
	$Button.icon = update.baner_logo
	if $Button.pressed:
		$TextureRect.texture = texture_on
		$TextureRect.modulate = ProgressData.settings.color_positive
	else:
		$TextureRect.texture = texture_off
		$TextureRect.modulate = Color.white


func _get_update() -> UpdateData:
	return update


func _update_positive_color():
	if $Button.pressed:
		_on_Button_toggled(true)


func _on_Button_toggled(button_pressed):
	if button_pressed:
		$TextureRect.texture = texture_on
		$TextureRect.modulate = lerp(Color.white, Color(ProgressData.settings.color_positive), 0.5)
	else:
		$TextureRect.texture = texture_off
		$TextureRect.modulate = Color.white
