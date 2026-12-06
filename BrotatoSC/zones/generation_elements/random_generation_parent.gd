extends GenerationStructure
class_name RandomGenerationParent

export (float, 0, 1) var density: float = 0.5
export (Vector2) var grid_generation: Vector2 = Vector2(64, 64)
export (Vector2) var random_offset: Vector2 = Vector2(32, 32)
export (bool) var can_ride_border: bool = true
export (bool) var spawn_on_ground: bool = false


func _get_cell_map_generation() -> Array:
	var zone_rect: Rect2 = ZoneService.get_current_zone_rect()
	zone_rect.position += Vector2(16, 0)
	
	
	
	
	var cell_quantity: int = 1 + int(zone_rect.size.x / grid_generation.x) * int(zone_rect.size.y / grid_generation.y)
	if can_ride_border:
		cell_quantity += zone_rect.size.x / grid_generation.x + int(zone_rect.size.y / grid_generation.y)
	var cell_map: Array = []
	cell_map.resize(float(cell_quantity) * density)
	cell_map.fill(true)
	var cell_map_empty: Array = []
	cell_map_empty.resize(cell_quantity - (float(cell_quantity) * density))
	cell_map_empty.fill(false)
	cell_map.append_array(cell_map_empty)
	cell_map.shuffle()

	return cell_map
