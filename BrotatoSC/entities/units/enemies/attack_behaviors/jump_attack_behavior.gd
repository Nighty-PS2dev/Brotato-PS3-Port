class_name JumpAttackBehavior
extends AttackBehavior

export (float) var cooldown: = 0.5
export (float) var jump_duration: = 1.2
export (float) var jump_height: = 250.0
export (float) var jump_delay: = 0.6
export (float) var landing_radius: = 250.0
export (float) var landing_cooldown: = 1.0
export (int) var damage: = 50
export (int) var min_range = 0
export (int) var max_range = 500

var _timer: = 0.0
var _landing_timer: = 0.0
var _jump_timer: = 0.0

var _is_jumping: = false
var _has_landed: = false

var _start_position: = Vector2.ZERO
var _target_position: = Vector2.ZERO

var _target = null
onready var _shadow: Node2D = $"%Shadow"
onready var _land_shadow_warning: Node2D = $"%Land_shadow_warning"
var _ground_position: = Vector2.ZERO
var _initial_position: = Vector2.ZERO
var land_sound = load("res://entities/units/enemies/jungle/elites/carnotaurus/carnotaurus_land.wav")


func init(parent):
	_parent = parent
	_initial_position = _parent.global_position
	if _shadow != null:
		_shadow.visible = true
		_shadow.show_behind_parent = true
	if _land_shadow_warning != null:
		_land_shadow_warning.show_behind_parent = true
		_land_shadow_warning.visible = false

func reset() -> void :
	_timer = cooldown
	_landing_timer = landing_cooldown
	_jump_timer = 0.0
	_is_jumping = false
	_has_landed = false
	_target = null

	_parent._prevent_contact_damage = false
	_parent._hitbox.enable()
	_parent._collision.disabled = false

	if _shadow != null:
		_shadow.position = _ground_position
		_shadow.visible = true

	if _land_shadow_warning != null:
		_land_shadow_warning.visible = false

	_parent._move_locked = false
	_parent._can_move = true

func physics_process(delta: float) -> void :

	if _parent == null:
		return

	if _is_jumping:
		_process_jump(delta)
		return

	_timer -= delta
	if _has_landed:
		_landing_timer -= delta
		if _landing_timer <= 0.0:
			_can_move_again()

	if _timer <= 0.0 and Utils.is_between(_parent.global_position.distance_to(_parent.current_target.global_position), min_range, max_range):
		_try_start_jump()

func _try_start_jump():

	_target = _parent.current_target
	_has_landed = false
	if _target == null:
		return



	_parent._move_locked = true
	_parent._can_move = false
	_parent._hitbox.disable()
	_parent._prevent_contact_damage = true
	_parent._collision.disabled = true
	if _shadow != null:
		_ground_position = _shadow.position

	_start_position = _parent.global_position
	_target_position = _target.global_position
	if _land_shadow_warning != null:
		_land_shadow_warning.global_position = _target_position
		_land_shadow_warning.visible = true

	if _target_position.x < _parent.global_position.x:
		_parent.sprite.scale.x = - 1
	else:
		_parent.sprite.scale.x = 1

	_is_jumping = true
	_jump_timer = 0.0

	_parent._animation_player.play("jump_prepare")

func _process_jump(delta):

	_jump_timer += delta

	if _jump_timer < jump_delay:
		return

	var jump_progress = (_jump_timer - jump_delay) / jump_duration

	if jump_progress >= 1.0:
		_land()
		return

	if _target_position.x < _parent.global_position.x:
		_parent.sprite.scale.x = - 1
	else:
		_parent.sprite.scale.x = 1

	var vertical_t

	if jump_progress < 0.5:
		vertical_t = jump_progress
	else:
		var t = (jump_progress - 0.5) * 2.0
		vertical_t = 0.5 + ease(t, - 3.0) * 0.5

	var height = sin(vertical_t * PI) * jump_height

	var pos = _start_position.linear_interpolate(
		_target_position, 
		jump_progress
	)

	_parent.global_position = pos
	_parent.global_position.y -= height

	_update_shadow(height)

	if _land_shadow_warning != null:
		_land_shadow_warning.global_position = _target_position

func _update_shadow(height):

	if _shadow == null:
		return
	_shadow.position.y = _ground_position.y + height

	var scale_factor = 1.0 - clamp(
		height / jump_height, 
		0.0, 
		1.0
	) * 0.5

	_shadow.scale = Vector2.ONE * 2.0 * scale_factor

func _land():
	SoundManager.playSingle(land_sound, 0, 0, true, 0.5)
	_parent.global_position = _target_position
	_parent._hitbox.enable()
	_parent._prevent_contact_damage = false
	_parent._collision.disabled = false
	if _shadow != null:
		_shadow.position.y = _ground_position.y

	_is_jumping = false
	_timer = cooldown
	if _land_shadow_warning != null:
		_land_shadow_warning.visible = false
	_parent._move_locked = true
	_parent._can_move = false

	_has_landed = true
	_parent._animation_player.play("jump_land")

	_parent.landShoot.shoot()
	if _land_shadow_warning != null:
		_land_shadow_warning.global_position = _target_position

func _can_move_again():
	_parent._move_locked = false
	_parent._can_move = true
	_landing_timer = landing_cooldown
	_has_landed = false


