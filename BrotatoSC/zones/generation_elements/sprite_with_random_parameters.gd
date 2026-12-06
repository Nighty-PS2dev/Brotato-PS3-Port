extends Resource
class_name SpritesWithRandomParameters

export (Array, Texture) var all_sprites: Array
export (bool) var can_be_flip_horizontally: bool = true
export (bool) var can_be_flip_vertically: bool = false
export (Material) var custom_material: Material
export (Color) var modulate_color: Color = Color.white
export (Vector2) var pivot: Vector2 = Vector2(0.5, 0.5)
export (float) var noise_material_random_wave_size: float = 0
export (float) var noise_material_random_wave_speed: float = 0

func _generate_a_random_sprite() -> Sprite:
	var sp = Sprite.new()
	sp.texture = all_sprites.pick_random()
	if can_be_flip_horizontally:
		sp.flip_h = [true, false].pick_random()
	if can_be_flip_vertically:
		sp.flip_v = [true, false].pick_random()
	sp.material = custom_material
	if noise_material_random_wave_size != 0 and sp.material != null:
		var wave_size = sp.material.get("shader_param/wave_size")
		sp.material.set("shader_param/wave_size", wave_size + rand_range( - noise_material_random_wave_size, noise_material_random_wave_size))
	if noise_material_random_wave_speed != 0 and sp.material != null:
		var wave_size = sp.material.get("shader_param/wave_speed")
		sp.material.set("shader_param/wave_speed", wave_size + rand_range( - noise_material_random_wave_speed, noise_material_random_wave_speed))
	sp.modulate = modulate_color
	sp.centered = false
	sp.offset = - pivot * Vector2(sp.texture.get_width(), sp.texture.get_height())
	return sp
