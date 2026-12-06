class_name BackgroundData
extends Resource

export (String) var name = ""
export (Resource) var icon = null
export (Color) var outline_color = Color.white
export (Resource) var tiles_sprite = null
export (Array, Resource) var structures_generation
export (AudioStream) var ambient_stream
export (float) var ambient_volume_db: = 0.0
export (Texture) var fruit_sprite
export (Texture) var item_box_sprite
export (Texture) var legendary_box_sprite


func get_tiles_sprite() -> Resource:
	return SkinManager.get_skin(tiles_sprite)

func get_zone_consumable_sprite(consumable: ConsumableData) -> Texture:
	var sprite: Texture

	match consumable.my_id_hash:
		Keys.consumable_fruit_hash:
			sprite = fruit_sprite
		Keys.consumable_item_box_hash:
			sprite = item_box_sprite
		Keys.consumable_legendary_item_box_hash:
			sprite = legendary_box_sprite
		_:
			sprite = consumable.icon

	return sprite if sprite != null else consumable.icon
