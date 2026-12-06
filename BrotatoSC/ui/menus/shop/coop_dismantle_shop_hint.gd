class_name CoopDismantleShopHint
extends CoopShopHint
func _ready() -> void :
	set_text(text)
	_update_key_icon()
	_progress.modulate = Color(ProgressData.settings.color_negative)
	_progress.modulate.a = 0.4

func set_text(new_text: String, shop_item: ShopItem = null) -> void :
	text = new_text
	var split = Text.text(text, ["{0}", ""])
	if shop_item != null:
		split = Text.text(text, ["{0}", str(shop_item.get_dismantle_price())]).split("{0}")
	_label1.text = split[0].strip_edges()
	_label2.text = split[1].strip_edges()

	if _label1.get_total_character_count() + _label2.get_total_character_count() >= 30:
		rect_min_size.x = 350
		scroll_horizontal_enabled = true
		_label1.add_font_override("font", small_font)
		_label2.add_font_override("font", small_font)
	else:
		rect_min_size.x = 0
		scroll_horizontal_enabled = false
		_label1.add_font_override("font", normal_font)
		_label2.add_font_override("font", normal_font)

func update_text(shop_item: ShopItem = null) -> void :
	set_text(text, shop_item)
