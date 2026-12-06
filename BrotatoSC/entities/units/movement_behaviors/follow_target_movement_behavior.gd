class_name FollowTargetMovementBehavior
extends MovementBehavior

export (bool) var stop_close_to_target: = false
export (bool) var should_target_vertically: = false
export (bool) var should_turn_to_player_side: = false
export (float) var distance_to_target: = 30

var _target_player: = false
var facing_right: = false

func get_movement() -> Vector2:
	if stop_close_to_target and _target_player and _parent.global_position.distance_squared_to(_parent.current_target.global_position) < distance_to_target * distance_to_target:
		return Vector2.ZERO
	check_facing()
	var value = get_target_position() - _parent.global_position
	return value

func check_facing():
	if not should_turn_to_player_side:
		return
	facing_right = _parent.sprite.scale.x > 0

	var should_face_right = _parent.current_target.global_position.x > _parent.global_position.x

	if should_face_right != facing_right:
		facing_right = should_face_right
		_parent.sprite.scale.x = abs(_parent.sprite.scale.x) if facing_right else - abs(_parent.sprite.scale.x)

func get_target_position():
	if not is_instance_valid(_parent.current_target):
		return global_position
	if should_target_vertically:
		return Vector2(_parent.global_position.x + ((_parent.current_target.global_position.x - _parent.global_position.x) / 2), _parent.current_target.global_position.y)
	return _parent.current_target.global_position


func _on_TargetBehavior_target_found(node: Node2D):
	_target_player = false


func _on_TargetBehavior_target_player(node: Node2D):
	_target_player = true
