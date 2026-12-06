class_name AnticipateTargetMovementBehavior
extends MovementBehavior

export (bool) var stop_close_to_target: = false
export (bool) var should_target_vertically: = false
export (float) var distance_to_target: = 30.0
export (float) var anticipation_time: = 0.3

var _target_player: = false


func get_movement() -> Vector2:
	if not is_instance_valid(_parent.current_target):
		return Vector2.ZERO

	var target_position: = get_target_position()

	if stop_close_to_target and _target_player:
		if _parent.global_position.distance_squared_to(target_position) < distance_to_target * distance_to_target:
			return Vector2.ZERO

	return target_position - _parent.global_position


func get_target_position() -> Vector2:
	if not is_instance_valid(_parent.current_target):
		return _parent.global_position

	var player = _parent.current_target
	var player_position = player.global_position

	var move_input = player.get_move_input_without_bonus_speed()

	if move_input.length_squared() == 0:
		return player_position

	var anticipated_position = (
		player_position
		+ move_input * anticipation_time
	)

	if should_target_vertically:
		anticipated_position.y = player_position.y

	return anticipated_position


func _on_TargetBehavior_target_found(node: Node2D):
	_target_player = false


func _on_TargetBehavior_target_player(node: Node2D):
	_target_player = true
