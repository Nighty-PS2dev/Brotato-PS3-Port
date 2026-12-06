class_name GoBehindTargetMovementBehavior
extends MovementBehavior

export (bool) var should_target_vertically: = false
export (float) var distance_to_target: = 30

var _target_player: = false

func get_movement() -> Vector2:

	var value = get_target_position() - _parent.global_position
	return value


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
