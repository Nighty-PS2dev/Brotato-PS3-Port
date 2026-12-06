class_name EntityGroupBirth
extends EntityBirth

signal birth_group_timeout(birth)


func start(p_request: SpawnRequest) -> void :
	request = p_request
	type = p_request.type
	global_position = p_request.position
	show()
	set_physics_process(true)
	_collision_shape.call_deferred("set_disabled", false)

	if p_request.position.x < 1000:
		scale.x = 1
	else:
		scale.x = - 1

	_flicker_cd = get_flicker_cd()
	_sprite.modulate = _color
	SoundManager2D.play(birth_begin_sound, global_position, 0, 0.2)
	_current_time_before_spawn = time_before_spawn



func birth() -> void :
	hide()
	set_physics_process(false)
	_collision_shape.set_disabled(true)

	emit_signal("birth_group_timeout", self)


