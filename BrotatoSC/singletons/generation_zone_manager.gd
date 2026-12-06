extends Node2D
class_name GenerationStructureZoneManager

var _zone_sprites = []

func _generate_all_structures() -> void :
	_zone_sprites.clear()
	for structure in RunData.get_background().structures_generation:
		if structure is SpritesAroundTheZone:
			_generate_sprites_around_the_zone(structure)
		if structure is RandomGenerationParent:
			_generate_random(structure)
		if structure is ParticlesAbove:
			get_parent().add_child(structure._init_particles())
		if structure is FullScreenTexture:
			_create_full_screen_texture(structure)


func _create_full_screen_texture(fullscreen_texture: FullScreenTexture):
	var text: TextureRect = fullscreen_texture.create_texture()
	get_parent().get_node("UI").add_child(text)
	get_parent().get_node("UI").move_child(text, 0)
	text.anchor_right = 1
	text.anchor_bottom = 1


func _generate_random(structure: RandomGenerationParent) -> void :
	var zone_rect: Rect2 = ZoneService.get_current_zone_rect()
	zone_rect.position += Vector2(16, 0)
	var cell_map: Array = structure._get_cell_map_generation()
	var container: Node = get_parent()._tile_map if structure.spawn_on_ground else get_parent()._entities_container

	var generated: = []
	var _position: = Vector2(0, 0)
	for _generate_structure in cell_map:
		if _generate_structure:
			var structure_generated = structure._generate_element()
			container.add_child(structure_generated)
			structure_generated.global_position = _position + Vector2(rand_range( - structure.random_offset.x, structure.random_offset.x), rand_range( - structure.random_offset.y, structure.random_offset.y))
			generated.append(structure_generated)

		if (_position.x < zone_rect.size.x and not structure.can_ride_border) or (structure.can_ride_border and _position.x < zone_rect.size.x + structure.grid_generation.x):
			_position.x += structure.grid_generation.x
		else:
			_position.x = 0
			_position.y += structure.grid_generation.y

	if structure.spawn_on_ground:
		_group_by_texture(container, generated)


func _group_by_texture(container: Node, nodes: Array) -> void :
	nodes.sort_custom(self, "_sort_by_texture")
	var first_index: = container.get_child_count() - nodes.size()

	for i in nodes.size():
		container.move_child(nodes[i], first_index + i)


func _sort_by_texture(a: Node, b: Node) -> bool:
	var id_a: int = a.texture.get_instance_id() if "texture" in a and a.texture != null else 0
	var id_b: int = b.texture.get_instance_id() if "texture" in b and b.texture != null else 0
	return id_a < id_b


func _generate_sprites_around_the_zone(structure: SpritesAroundTheZone) -> void :
	var zone_rect: Rect2 = ZoneService.get_current_zone_rect()
	zone_rect.position += Vector2(16, 0)

	var next_position: Vector2 = ZoneService.get_anchor_position(ZoneService.anchor_preset.TOP_LEFT)
	next_position -= Vector2(structure.margin_left, structure.margin_top)
	var side: int = 0

	while true:
		var new_sprite: Sprite = structure.sprite_with_random_parameter._generate_a_random_sprite()
		get_parent()._entities_container.add_child(new_sprite)
		new_sprite.global_position = next_position + Vector2(rand_range( - structure.random_offset, structure.random_offset), rand_range( - structure.random_offset, structure.random_offset))
		_zone_sprites.append(new_sprite)
		match side:
			0:
				next_position.x += rand_range(structure.spacing_min, structure.spacing_max)
				var max_pos_x: float = zone_rect.position.x + zone_rect.size.x + structure.margin_right
				if next_position.x > max_pos_x:
					next_position.y += next_position.x - max_pos_x
					next_position.x -= next_position.x - max_pos_x
					side = 1
			1:
				next_position.y += rand_range(structure.spacing_min, structure.spacing_max)
				var max_pos_y: float = zone_rect.position.y + zone_rect.size.y + structure.margin_bottom
				if next_position.y > max_pos_y:
					next_position.x -= next_position.y - max_pos_y
					next_position.y -= next_position.y - max_pos_y
					side = 2
			2:
				next_position.x -= rand_range(structure.spacing_min, structure.spacing_max)
				var max_pos_x: float = zone_rect.position.x - structure.margin_left
				if next_position.x < max_pos_x:
					next_position.y -= max_pos_x - next_position.x
					next_position.x += max_pos_x - next_position.x
					side = 3
			3:
				next_position.y -= rand_range(structure.spacing_min, structure.spacing_max)
				var max_pos_y: float = zone_rect.position.y - structure.margin_top
				if next_position.y < max_pos_y:
					return


func shake_zone_sprites(position: Vector2 = Vector2.ZERO, intensity: float = 8.0, duration: float = 0.65) -> void :
	for sprite in _zone_sprites:
		if not is_instance_valid(sprite):
			continue

		var distance = sprite.global_position.distance_to(position)

		if distance > 300.0:
			continue

		_shake_sprite(sprite, intensity, duration)


func _shake_sprite(sprite: Node2D, intensity: float, duration: float) -> void :
	var original_pos: = sprite.position

	var tween: = create_tween()

	var shake_steps: = 8
	var step_duration: = duration / (shake_steps * 2 + 1)

	for i in range(shake_steps):
		var offset: = Vector2(
			rand_range( - intensity, intensity), 
			rand_range( - intensity, intensity)
		)

		tween.tween_property(
			sprite, 
			"position", 
			original_pos + offset, 
			step_duration
		)

		tween.tween_property(
			sprite, 
			"position", 
			original_pos, 
			step_duration
		)

	
	tween.tween_property(
		sprite, 
		"position", 
		original_pos, 
		step_duration
	)
