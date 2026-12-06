class_name OrbitOwnerMovementBehavior
extends MovementBehavior




export (float) var radius: = 150.0
export (float) var radius_randomization: = 25.0

export (float) var angular_speed: = 0.6




export (float) var anchor_follow_speed: = 2.5


export (float) var wobble_amplitude: = 14.0
export (float) var wobble_speed: = 3.7

var _angle: = 0.0
var _actual_radius: = 0.0
var _wobble_time: = 0.0
var _wobble_phase: = 0.0
var _anchor: = Vector2.ZERO
var _anchor_initialized: = false


func init(parent: Node) -> Node:
	.init(parent)

	
	_angle = rand_range(0, 2 * PI)
	_wobble_phase = rand_range(0, 2 * PI)
	_actual_radius = radius + rand_range( - radius_randomization, radius_randomization)
	return self


func _physics_process(delta: float) -> void :
	_angle += angular_speed * delta
	_wobble_time += delta

	var owner_player = _get_owner_player()
	if owner_player == null:
		return

	if not _anchor_initialized:
		_anchor = owner_player.global_position
		_anchor_initialized = true
		return

	
	
	_anchor = _anchor.linear_interpolate(owner_player.global_position, min(1.0, anchor_follow_speed * delta))





func get_movement() -> Vector2:
	return get_target_position() - _parent.global_position


func get_target_position():
	if not _anchor_initialized:
		return _parent.global_position

	return _anchor + Vector2(cos(_angle), sin(_angle)) * _actual_radius + _get_wobble()




func _get_wobble() -> Vector2:
	return Vector2(
		sin(_wobble_time * wobble_speed + _wobble_phase), 
		cos(_wobble_time * wobble_speed * 1.37 + _wobble_phase)) * wobble_amplitude


func _get_owner_player():
	if _parent.player_index < 0 or _parent.player_index >= _parent.players_ref.size():
		return null

	var owner_player = _parent.players_ref[_parent.player_index]
	return owner_player if is_instance_valid(owner_player) else null
