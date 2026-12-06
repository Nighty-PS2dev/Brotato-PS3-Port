extends Container
class_name EffectLine

onready var effect_icon: TextureRect = $"%effect_icon"
onready var text_descr: RichTextLabel = $"%text_descr"

export (Texture) var icon_locked

const STRIKE_THICKNESS: = 3.0
const STRIKE_Y_OFFSET: = 3.0

var effect: Effect
var icon_visible: bool = true

func _ready():
	UIService.connect("icon_effect_in_description_changed", self, "UI_change_icons_visibility")


func UI_change_icons_visibility(value) -> void :
	if value:
		effect_icon.visible = icon_visible
	else:
		effect_icon.visible = false


func _display_effect(player_index: int, _effect: Effect, colored: bool = true, activate_tab: bool = true, removed_by_mutation: bool = false):
	effect = _effect

	var mutation_styled: bool = removed_by_mutation
	var txt: = effect.get_text(player_index, colored)
	if txt == "" or txt == "[EMPTY]":
		queue_free()
		return

	if _effect is ModularEffect:
		txt = txt + " [color=#" + Utils.get_evolution_color(1).to_html(false) + "]MOD[/color]"

	if mutation_styled:
		txt = "[color=#" + Utils.MUTANT_COLOR.to_html(false) + "]" + txt + "[/color]"

	text_descr.bbcode_text = txt

	if removed_by_mutation:
		call_deferred("_draw_strikethrough")

	effect_icon.texture = effect.get_icon(player_index)
	effect_icon.rect_min_size = Vector2(18 * ProgressData.settings.font_size, 18 * ProgressData.settings.font_size)
	if effect_icon.texture == null and not activate_tab:
		icon_visible = false
	if ( not icon_visible) or ( not ProgressData.settings.effects_icons_in_description):
		effect_icon.hide()


func _display_special_text(text: String, icon: Texture = null, locked_item: bool = false):
	if locked_item:
		icon = icon_locked
	text_descr.bbcode_text = text
	effect_icon.texture = icon
	effect_icon.rect_min_size = Vector2(18 * ProgressData.settings.font_size, 18 * ProgressData.settings.font_size)
	if icon == null:
		effect_icon.hide()


func _draw_strikethrough() -> void :
	yield(get_tree(), "idle_frame")

	if not is_instance_valid(self) or is_queued_for_deletion():
		return

	for child in text_descr.get_children():
		if child is ColorRect:
			child.queue_free()

	var font: Font = text_descr.get_font("normal_font")
	var max_width: float = text_descr.rect_size.x

	if font == null or max_width <= 0.0:
		return

	var line_height: float = font.get_height() + text_descr.get_constant("line_separation")
	var strike_y: float = font.get_height() / 2.0 - font.get_descent() + 2.0 + STRIKE_Y_OFFSET

	var line_index: = 0

	for width in _get_line_widths(text_descr.text, font, max_width):
		var rect: = ColorRect.new()
		rect.color = Utils.MUTANT_COLOR
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rect.rect_position = Vector2(0, line_index * line_height + strike_y - STRIKE_THICKNESS / 2.0)
		rect.rect_size = Vector2(min(width, max_width), STRIKE_THICKNESS)
		text_descr.add_child(rect)
		line_index += 1


func _get_line_widths(plain_text: String, font: Font, max_width: float) -> Array:
	var widths: = []
	var current: = ""

	for word in plain_text.split(" ", false):
		var candidate: String = word if current == "" else current + " " + word

		if current != "" and font.get_string_size(candidate).x > max_width:
			widths.append(font.get_string_size(current).x)
			current = word
		else:
			current = candidate

	if current != "":
		widths.append(font.get_string_size(current).x)

	return widths
