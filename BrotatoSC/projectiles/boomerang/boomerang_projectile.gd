class_name BoomerangProjectile
extends PlayerProjectile

signal returned(projectile)

const OUT_DURATION_FACTOR: = 1.6
const APEX_DURATION: = 0.15
const APEX_SPEED_FACTOR: = 0.25
const BACK_MAX_SPEED_FACTOR: = 1.2
const BACK_ACCELERATION_FACTOR: = 2.0
const CATCH_DISTANCE: = 30.0
const MAX_FLIGHT_TIME: = 4.0

enum Phase{NONE, OUT, APEX, BACK}

var _phase: int = Phase.NONE
var _carrier: Node2D = null
var _start: = Vector2.ZERO
var _end: = Vector2.ZERO
var _forward: = Vector2.ZERO
var _out_duration: = 0.0
var _phase_time: = 0.0
var _flight_time: = 0.0
var _speed: = 0.0

export (Array, AudioStream) var woosh_audios


func start_flight(carrier: Node2D, direction: float, distance: float, target_distance: float = - 1.0) -> void :
	_carrier = carrier
	_speed = max(1.0, _weapon_stats.projectile_speed)
	velocity = Vector2.ZERO

	var reach: float = max(distance, target_distance)

	_forward = Vector2.RIGHT.rotated(direction)
	_start = global_position
	_end = _start + _forward * reach
	_out_duration = reach / _speed * OUT_DURATION_FACTOR
	_phase_time = 0.0
	_flight_time = 0.0
	_phase = Phase.OUT


func _set_time_until_max_range() -> void :
	_time_until_max_range = INFINITE_RANGE


func _physics_process(delta: float) -> void :
	if _phase == Phase.NONE:
		if velocity != Vector2.ZERO:
			_start_flight_from_shooter()
		return

	delta *= _get_time_factor()
	_phase_time += delta
	_flight_time += delta

	if _flight_time >= MAX_FLIGHT_TIME or not is_instance_valid(_carrier) or ("dead" in _carrier and _carrier.dead):
		stop()
		return

	match _phase:
		Phase.OUT:
			_update_out()
		Phase.APEX:
			_update_apex(delta)
		Phase.BACK:
			_update_back(delta)


func _start_flight_from_shooter() -> void :
	var shooter = _hitbox.from
	var carrier: Node2D = shooter if is_instance_valid(shooter) and shooter is Node2D else null
	start_flight(carrier, velocity.angle(), _weapon_stats.max_range)


func _update_out() -> void :
	var u: float = min(1.0, _phase_time / _out_duration)
	var t: float = 1.0 - (1.0 - u) * (1.0 - u)
	global_position = _start.linear_interpolate(_end, t)

	if u >= 1.0:
		_phase = Phase.APEX
		_phase_time = 0.0


func _update_apex(delta: float) -> void :
	global_position += _forward * _speed * APEX_SPEED_FACTOR * delta

	if _phase_time >= APEX_DURATION:
		_hitbox.ignored_objects.clear()
		_phase = Phase.BACK
		_phase_time = 0.0


func _update_back(delta: float) -> void :
	var to_carrier: Vector2 = _carrier.global_position - global_position

	if to_carrier.length() <= CATCH_DISTANCE:
		stop()
		return

	var back_speed: float = min(_speed * BACK_MAX_SPEED_FACTOR, _speed * (APEX_SPEED_FACTOR + BACK_ACCELERATION_FACTOR * _phase_time))
	global_position += to_carrier.normalized() * min(back_speed * delta, to_carrier.length())


func _on_Hitbox_hit_something(thing_hit: Node, damage_dealt: int) -> void :
	emit_signal("hit_something", thing_hit, damage_dealt)
	RunData.manage_life_steal(_weapon_stats, _get_player_index())
	_hitbox.ignored_objects.append(thing_hit)


func _return_to_pool() -> void :
	if _phase != Phase.NONE:
		_phase = Phase.NONE
		_carrier = null
		emit_signal("returned", self)

	Utils.disconnect_all_signal_connections(self, "returned")
	._return_to_pool()


func _emit_woosh_audio() -> void :
	$AudioStreamPlayer2D.stream = woosh_audios.pick_random()
	$AudioStreamPlayer2D.pitch_scale = rand_range(0.8, 1.2)
	$AudioStreamPlayer2D.play()
