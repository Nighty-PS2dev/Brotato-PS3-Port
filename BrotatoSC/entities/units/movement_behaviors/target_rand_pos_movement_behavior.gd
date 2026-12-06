class_name TargetRandPosMovementBehavior
extends MovementBehavior

const MAX_TARGET_TRIES: = 8

var _current_target: Vector2 = Vector2.ZERO


func get_movement() -> Vector2:
	if _current_target == Vector2.ZERO or Utils.vectors_approx_equal(_current_target, _parent.global_position, EQUALITY_PRECISION):
		_current_target = get_new_target()

	return _current_target - _parent.global_position


func get_target_position():
	return _current_target


func picks_random_targets() -> bool:
	return true


func get_new_target() -> Vector2:
	var new_target: = _get_rand_pos()

	for i in MAX_TARGET_TRIES:
		if not ZoneService.is_in_forbidden_zone(new_target):
			return new_target

		new_target = _get_rand_pos()

	return ZoneService.push_out_of_forbidden(new_target)


func _get_rand_pos() -> Vector2:
	return Vector2(
		rand_range(_parent._min_pos.x, _parent._max_pos.x), 
		rand_range(_parent._min_pos.y, _parent._max_pos.y)
	)
