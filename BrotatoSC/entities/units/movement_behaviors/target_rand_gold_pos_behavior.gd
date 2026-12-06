class_name TargetRandGoldPosBehavior
extends MovementBehavior

var _current_target: Vector2 = Vector2.ZERO

var init: = false
var main: Main
var golds

func get_movement() -> Vector2:
	if _current_target == Vector2.ZERO or Utils.vectors_approx_equal(_current_target, _parent.global_position, EQUALITY_PRECISION):
		_current_target = get_new_target()

	return _current_target - _parent.global_position


func get_target_position():
	return _current_target


func picks_random_targets() -> bool:
	return true

func init_main():
	if not init:

		main = get_tree().current_scene
		init = true

func get_new_target() -> Vector2:
	init_main()
	if (main._active_golds.size() <= 0):
		return Vector2(
					rand_range(_parent._min_pos.x, _parent._max_pos.x), 
					rand_range(_parent._min_pos.y, _parent._max_pos.y)
				)

	return Utils.get_rand_element(main._active_golds).position
