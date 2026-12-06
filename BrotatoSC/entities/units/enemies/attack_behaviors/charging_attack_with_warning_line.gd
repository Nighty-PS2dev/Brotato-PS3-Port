class_name WarningChargingAttackBehavior
extends ChargingAttackBehavior

export (float) var warning_duration = 0.75

export (float) var warning_line_width = 15.0
export (float) var warning_line_length = 2000.0
export (float) var warning_line_forward_offset = - 50.0
export (float) var warning_line_alpha = 0.8

var _warning_timer: Timer
var _warning_line: Line2D
var _warning_active: = false

func _ready() -> void :
	._ready()

	
	_warning_timer = Timer.new()
	add_child(_warning_timer)
	_warning_timer.one_shot = true
	_warning_timer.autostart = false
	_warning_timer.wait_time = warning_duration

	_warning_timer.connect(
		"timeout", 
		self, 
		"_on_warning_finished"
	)

	
	_warning_line = Line2D.new()
	_warning_line.width = warning_line_width
	_warning_line.visible = false

	_warning_line.show_behind_parent = true

	_warning_line.z_index = 0

	_warning_line.default_color = Color(
		1.0, 
		0.15, 
		0.1, 
		warning_line_alpha
	)

func init(parent: Node) -> Node:
	.init(parent)

	if is_instance_valid(_warning_line):
		if _warning_line.get_parent() != _parent:
			if _warning_line.get_parent():
				_warning_line.get_parent().remove_child(_warning_line)

			_parent.add_child(_warning_line)

	return self

func reset() -> void :
	.reset()

	_warning_active = false

	if is_instance_valid(_warning_timer):
		_warning_timer.stop()

	hide_warning()

func physics_process(delta: float) -> void :

	if _warning_active:

		if target_calculation_timing == Timing.SHOOT:
			set_target()
			show_warning()

		return
	if _parent.dead:
		hide_warning()

	_current_cd = max(_current_cd - 60 * delta, 0)

	_frame_counter += 1

	if _parent._move_locked and _frame_counter % 30 == 0:
		_parent.spawn_evolution_puddle_at(
			_parent.global_position, 
			false
		)

	if _unlock_move_timer.time_left > 0:
		return

	if _current_cd > 0:
		return

	if range_X != - 1:
		if _parent.global_position.distance_to(
			Vector2(
				_parent.current_target.global_position.x, 
				_parent.global_position.y
			)
		) < range_X:
			start_warning()

		return

	
	if range_Y != - 1:
		if _parent.global_position.distance_to(
			Vector2(
				_parent.global_position.x, 
				_parent.current_target.global_position.y
			)
		) < range_Y:
			start_warning()

		return

	
	if Utils.is_between(
		_parent.global_position.distance_to(
			_parent.current_target.global_position
		), 
		min_range, 
		max_range
	):
		start_warning()

func start_warning() -> void :
	if _warning_active:
		return

	_warning_active = true

	emit_signal("started_shooting")

	if target_calculation_timing == Timing.START_SHOOT:
		set_target()

	_parent._can_move = false
	_parent.mass = _original_mass * _mass_multiplier

	show_warning()

	_parent._animation_player.playback_speed = attack_anim_speed
	_parent._animation_player.play(
		_parent.shoot_animation_name
	)

	_warning_timer.wait_time = warning_duration
	_warning_timer.start()

func _on_warning_finished() -> void :
	_warning_active = false

	hide_warning()

	if target_calculation_timing == Timing.SHOOT:
		set_target()

	shoot()

func show_warning() -> void :
	if not is_instance_valid(_warning_line):
		return

	var direction: = _charge_direction.normalized()

	if direction == Vector2.ZERO:
		return

	direction = _parent.global_transform.basis_xform_inv(
		direction
	).normalized()

	_warning_line.visible = true

	_warning_line.points = PoolVector2Array([
		direction * 50.0, 
		direction * (warning_line_length + warning_line_forward_offset)
	])

func hide_warning() -> void :
	if is_instance_valid(_warning_line):
		_warning_line.visible = false
