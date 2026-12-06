class_name FlailWeapon
extends WhipWeapon


func is_target_at_tip(target: Node2D, tip_radius: float) -> bool:
	if not is_instance_valid(target):
		return false

	var collision: CollisionShape2D = _hitbox.get_node("Collision")
	var tip: Vector2 = _hitbox.to_global(Vector2(collision.position.x + collision.shape.extents.x, 0))

	return Utils.get_target_position(target, tip).distance_to(tip) <= tip_radius
