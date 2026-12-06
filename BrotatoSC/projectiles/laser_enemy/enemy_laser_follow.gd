class_name EnemyLaserFollow
extends Projectile

export (float) var tracking_speed: = 0.5

var delay: = 0.5
var delayAfterShot: = 0.4

var target: Node2D
var current_angle: = 0.0
var origin_position

onready var _anim_player: AnimationPlayer = $AnimationPlayer
onready var aura_0: Sprite = $aura_0
onready var aura_1: Sprite = $aura_1
onready var aura_2: Sprite = $aura_2
var laser_sound = load("res://projectiles/laser_enemy/laser.wav")
func _ready() -> void :
	shoot()


func shoot() -> void :
	.shoot()
	SoundManager.playSingle(laser_sound, 0, 0, true, 0.5)
	delay = 0.5
	delayAfterShot = 0.4

	_anim_player.stop()
	_anim_player.play("Charge")

	_hitbox.disable()
	_sprite.hide()
	aura_0.hide()
	aura_1.hide()
	aura_2.hide()
	origin_position = global_position
	if not _sprite.material:
		_sprite.material = Utils.projectile_outline_shadermat

	if ProgressData.settings.projectile_highlighting:
		_sprite.material.set_shader_param(
			"texture_size", 
			_sprite.texture.get_size()
		)
		_sprite.material.set_shader_param("outline_color_0", Color.black)
	else:
		_sprite.material.set_shader_param(
			"texture_size", 
			Vector2.ZERO
		)
		_sprite.material.set_shader_param("outline_color_0", Color(0, 0, 0, 0))

	if _hitbox.from != null:
		target = _hitbox.from.current_target


	if is_instance_valid(target):
		current_angle = global_position.direction_to(
			target.global_position
		).angle()

	rotation = current_angle


func _get_time_factor() -> float:
	return _get_enemy_time_factor()


func _physics_process(delta: float) -> void :
	delta *= _get_time_factor()

	
	if is_instance_valid(target):

		var desired_angle = global_position.direction_to(
			target.global_position
		).angle()

		current_angle = lerp_angle(
			current_angle, 
			desired_angle, 
			tracking_speed * delta
		)

		rotation = current_angle
	global_position = origin_position
	
	if _hitbox.is_disabled():

		delay -= delta

		if delay <= 0:
			_hitbox.enable()
			_sprite.show()
			aura_0.show()
			aura_1.show()
			aura_2.show()

	if delay <= 0:

		delayAfterShot -= delta

		if delayAfterShot <= 0:
			_hitbox.disable()
			_sprite.hide()
			aura_0.hide()
			aura_1.hide()
			aura_2.hide()


func _on_Hitbox_hit_something(
	_thing_hit: Node, 
	_damage_dealt: int
) -> void :
	stop()
