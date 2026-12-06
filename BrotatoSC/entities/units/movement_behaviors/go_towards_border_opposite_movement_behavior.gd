class_name GoTowardsBorderOppositeMovementBehavior
extends MovementBehavior

export var max_Y_diff = 6.0
export var warning_time = 0.35

var vector_done = false
var saved_vector = Vector2.ZERO
var target_pos = Vector2.ZERO

var movement_started = false
var warning_spawned = false
var init: = false
var main: Main

var grass_sound = load("res://entities/units/enemies/jungle/basic/oviraptor/grass_rustling.wav")
var oviraptor_charge_sound = load("res://entities/units/enemies/jungle/basic/oviraptor/oviraptor_charge.wav")
var iguanodon_charge_sound = load("res://entities/units/enemies/jungle/basic/iguanodon/iguanodon_charge.wav")

func init_main():
	if not init:
		main = get_tree().current_scene
		init = true

func init(parent: Node) -> Node:
	_parent = parent
	_parent.visible = false
	warning_spawned = false
	vector_done = false
	saved_vector = Vector2.ZERO
	target_pos = Vector2.ZERO
	movement_started = false

	if _parent._hurtbox:
		_parent._hurtbox.disable()
	if _parent._hitbox:
		_parent._hitbox.disable()
	if _parent._collision:
		_parent._collision.disabled = true
	init_main()
	return self

func get_movement() -> Vector2:

	if not warning_spawned:
		warning_spawned = true


		start_warning_timer()
		main._shake_zone_sprites(_parent.global_position, 1.2)

	if not movement_started:
		return Vector2.ZERO

	_parent.visible = true
	if _parent._hurtbox:
		_parent._hurtbox.enable()
	if _parent._hitbox:
		_parent._hitbox.enable()
	if _parent._collision:
		_parent._collision.disabled = false

	if not vector_done:
		_parent.global_position = Vector2(_parent.global_position.x, _parent.global_position.y + rand_range( - 100, 100))
		target_pos = get_target_position()
		saved_vector = target_pos - _parent.global_position
		vector_done = true

	if saved_vector.x < 0:
		_parent.rotation = saved_vector.angle() + deg2rad(180)
	else:
		_parent.rotation = saved_vector.angle()

	if saved_vector.x < 0:
		if _parent.global_position.x < target_pos.x - 150:
			despawn_mob()
	else:
		if _parent.global_position.x > target_pos.x + 150:
			despawn_mob()

	return saved_vector

func despawn_mob():
	_parent._hitbox.disable()
	warning_spawned = false
	saved_vector = Vector2.ZERO
	target_pos = Vector2.ZERO
	movement_started = false
	vector_done = false
	_parent.despawn()

func start_warning_timer():

	SoundManager.playSingle(grass_sound, 0, 0, false, 0.5)
	var timer = Timer.new()
	timer.one_shot = true
	timer.wait_time = warning_time
	timer.connect("timeout", self, "_on_warning_finished")
	_parent.add_child(timer)
	timer.start()


func _on_warning_finished():

	if _parent.enemy_id == "iguanodon":
		SoundManager.playSingle(iguanodon_charge_sound, 0, 0, false, 0.5)
	elif _parent.enemy_id == "oviraptor":
		SoundManager.playSingle(oviraptor_charge_sound, 0, 0, false, 0.5)

	movement_started = true

	if is_instance_valid(_parent):
		_parent.visible = true
		if _parent._hurtbox:
			_parent._hurtbox.enable()
		if _parent._hitbox:
			_parent._hitbox.enable()
		if _parent._collision:
			_parent._collision.disabled = false


func show_warning_arrow():

	var arrow = Sprite.new()
	arrow.texture = preload("res://ui/warning_arrow.png")
	if get_tree().current_scene:
		get_tree().current_scene.add_child(arrow)
	else:
		add_child(arrow)

	arrow.global_position = _parent.global_position

	var future_target = get_target_position()
	var dir = (future_target - _parent.global_position).normalized()

	arrow.global_position += dir * 64
	arrow.rotation = dir.angle()
	arrow.scale = Vector2(0.75, 0.75)
	var tween = Tween.new()
	arrow.add_child(tween)
	tween.interpolate_property(
		arrow, 
		"modulate:a", 
		1.0, 
		0.2, 
		0.15, 
		Tween.TRANS_LINEAR, 
		Tween.EASE_IN_OUT
	)
	tween.interpolate_property(
		arrow, 
		"modulate:a", 
		0.2, 
		1.0, 
		0.15, 
		Tween.TRANS_LINEAR, 
		Tween.EASE_IN_OUT, 
		0.15
	)
	tween.repeat = true
	tween.start()
	yield(get_tree().create_timer(warning_time), "timeout")
	if is_instance_valid(arrow):
		arrow.queue_free()


func show_warning_line():

	var line = ColorRect.new()
	line.color = Color.red
	line.rect_min_size = Vector2(4000, 6)
	line.rect_global_position = Vector2(
		- 2000, 
		_parent.global_position.y
	)
	line.raise()
	get_tree().current_scene.add_child(line)
	var tween = Tween.new()
	line.add_child(tween)

	tween.interpolate_property(
		line, 
		"modulate:a", 
		1.0, 
		0.0, 
		warning_time, 
		Tween.TRANS_LINEAR, 
		Tween.EASE_IN_OUT
	)
	tween.start()
	yield(tween, "tween_all_completed")
	if is_instance_valid(line):
		line.queue_free()

func get_target_position():

	return ZoneService.get_map_opposite_direction(
		_parent.global_position, 
		max_Y_diff
	)
