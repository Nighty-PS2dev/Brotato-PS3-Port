class_name StayInRangeFromPlayerMovementBehavior
extends MovementBehavior

export (int) var target_range = 300
export (int) var target_range_randomization = 100
export (bool) var should_turn_to_player_side = false

var _actual_target_range: float
var facing_right: = true


func _ready() -> void :
	_actual_target_range = target_range + rand_range( - target_range_randomization, target_range_randomization)



func get_movement() -> Vector2:
	var target_position = get_target_position()
	check_facing()
	if Utils.vectors_approx_equal(target_position, _parent.global_position, EQUALITY_PRECISION):
		return Vector2.ZERO
	else:
		return target_position - _parent.global_position

	return target_position - _parent.global_position

func check_facing():
	if not should_turn_to_player_side:
		return
	facing_right = _parent.sprite.scale.x > 0

	var should_face_right = _parent.current_target.global_position.x > _parent.global_position.x

	if should_face_right != facing_right:
		facing_right = should_face_right
		_parent.sprite.scale.x = abs(_parent.sprite.scale.x) if facing_right else - abs(_parent.sprite.scale.x)


func get_target_position():
	var dir = (_parent.global_position - _parent.current_target.global_position).normalized()
	return _parent.current_target.global_position + _actual_target_range * dir
