class_name Hole
extends Node2D

const RADIUS_SIZE: float = 130.0



func _ready():
	ZoneService.set_forbidden_circles([
			{
				"center": global_position, 
				"radius": RADIUS_SIZE, 
				"radius_sq": RADIUS_SIZE * RADIUS_SIZE
			}
		])

