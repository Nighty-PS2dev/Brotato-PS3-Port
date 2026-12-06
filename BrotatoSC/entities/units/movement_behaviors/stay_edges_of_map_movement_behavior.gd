class_name StayEdgesOfMapMovementBehavior
extends MovementBehavior

export (int) var corner_margin = 100
export (int) var border_offset = - 800
export (float) var appear_distance = 800
export (float) var appear_duration = 0.75
export (float) var disappear_distance = 800
export (float) var disappear_duration = 0.75
export (bool) var should_follow_player = false

var is_appearing = false
var is_disappearing = false
var is_at_edge = false
var should_respawn = false
var _spawn_position = Vector2.ZERO
var _spawned_on_left = false
var _init_done = false



func init(parent: Node) -> Node:
	if _init_done == false:
		var _init = .init(parent)
		_parent.hide()
		_parent._hitbox.disable()
		_parent._hurtbox.disable()
		_parent._move_locked = true
		_init_done = true
	return self


func move_to_new_edge():
	if is_appearing:
		return
	if is_at_edge:
		should_respawn = true
		move_away()
		return
	is_appearing = true
	_spawn_position = get_edge_near_player()

	var start_position = _spawn_position

	if _spawned_on_left:
		start_position.x -= appear_distance
	else:
		start_position.x += appear_distance

	_parent.global_position = start_position

	var tween = Tween.new()
	_parent.add_child(tween)

	tween.interpolate_property(
		_parent, 
		"global_position", 
		start_position, 
		_spawn_position, 
		appear_duration, 
		Tween.TRANS_LINEAR, 
		Tween.EASE_OUT
	)

	tween.start()
	tween.connect("tween_all_completed", self, "_on_tween_finished")

func _on_tween_finished():
	is_appearing = false
	is_at_edge = true
	_parent._prevent_targeting = false
	_parent._prevent_contact_damage = false
	_parent._collision.disabled = false
	_parent._hitbox.enable()
	_parent._hurtbox.enable()
func move_away():

	if is_disappearing:
		return
	_parent._hitbox.disable()
	_parent._hurtbox.disable()
	is_disappearing = true
	_parent._collision.disabled = true

	var end_position = _parent.global_position

	if _spawned_on_left:
		end_position.x -= disappear_distance
	else:
		end_position.x += disappear_distance

	var tween = Tween.new()
	_parent.add_child(tween)

	tween.interpolate_property(
		_parent, 
		"global_position", 
		_parent.global_position, 
		end_position, 
		disappear_duration, 
		Tween.TRANS_LINEAR, 
		Tween.EASE_IN
	)

	tween.start()
	tween.connect("tween_all_completed", self, "_on_disappear_finished")


func _on_disappear_finished():
	is_disappearing = false
	is_at_edge = false

	if should_respawn:
		move_to_new_edge()




func get_movement() -> Vector2:

	if should_follow_player and is_disappearing == false and _parent.current_target:

		_parent._can_move = true
		var player_pos = _parent.current_target.global_position

		var diff = player_pos.y - _parent.global_position.y

		if abs(diff) > 10:
			return Vector2(0, sign(diff) * 1000)

	return Vector2.ZERO


func get_target_position() -> Vector2:
	return _spawn_position


func get_edge_position() -> Vector2:
	var spawn_on_left = randi() % 2 == 0

	var y = rand_range(
		_parent._min_pos.y + corner_margin, 
		_parent._max_pos.y - corner_margin
	)

	if spawn_on_left:
		_spawned_on_left = true
		_parent.sprite.scale.x = abs(_parent.sprite.scale.x)

		return Vector2(
			_parent._min_pos.x + border_offset, 
			y
		)
	else:
		_spawned_on_left = false
		_parent.sprite.scale.x = - abs(_parent.sprite.scale.x)

		return Vector2(
			_parent._max_pos.x - border_offset, 
			y
		)


func get_edge_near_player() -> Vector2:
	if _parent.current_target == null:
		return get_edge_position()

	var player_pos = _parent.current_target.global_position

	var left_edge = Vector2(
		_parent._min_pos.x + border_offset, 
		clamp(
			player_pos.y, 
			_parent._min_pos.y + corner_margin, 
			_parent._max_pos.y - corner_margin
		)
	)

	var right_edge = Vector2(
		_parent._max_pos.x - border_offset, 
		clamp(
			player_pos.y, 
			_parent._min_pos.y + corner_margin, 
			_parent._max_pos.y - corner_margin
		)
	)

	if player_pos.distance_squared_to(left_edge) < player_pos.distance_squared_to(right_edge):
		_spawned_on_left = true
		_parent.sprite.scale.x = abs(_parent.sprite.scale.x)
		return left_edge
	else:
		_spawned_on_left = false
		_parent.sprite.scale.x = - abs(_parent.sprite.scale.x)
		return right_edge
