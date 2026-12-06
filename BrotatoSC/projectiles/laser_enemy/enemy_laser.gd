class_name EnemyLaser
extends Projectile

var delay = 0.5
var delayAfterShot = 0.5
var offset_from_parent = Vector2(0, 0)
onready var _anim_player: AnimationPlayer = $AnimationPlayer
onready var aura_0: Sprite = $aura_0
onready var aura_1: Sprite = $aura_1
onready var aura_2: Sprite = $aura_2

var laser_sound = load("res://projectiles/laser_enemy/laser.wav")

func _ready() -> void :
	shoot()

func shoot() -> void :
	SoundManager.playSingle(laser_sound, 0, 0.2, true, 0.5)
	.shoot()
	delay = 0.5
	delayAfterShot = 0.4
	_anim_player.stop()
	_anim_player.play("Charge")
	_hitbox.disable()
	_sprite.hide()
	aura_0.hide()
	aura_1.hide()
	aura_2.hide()

	if _hitbox.from != null:
		var from = _hitbox.from
		offset_from_parent = global_position - from.global_position

	if not _sprite.material:
		_sprite.material = Utils.projectile_outline_shadermat
	if ProgressData.settings.projectile_highlighting:
		_sprite.material.set_shader_param("texture_size", _sprite.texture.get_size())
		_sprite.material.set_shader_param("outline_color_0", Color.black)
	else:
		_sprite.material.set_shader_param("texture_size", Vector2(0, 0))
		_sprite.material.set_shader_param("outline_color_0", Color(0, 0, 0, 0))

func _on_Hitbox_hit_something(_thing_hit: Node, _damage_dealt: int) -> void :
	stop()

func _get_time_factor() -> float:
	return _get_enemy_time_factor()


func _physics_process(delta: float) -> void :
	delta *= _get_time_factor()

	if _hitbox.from != null:
		var from = _hitbox.from
		if (is_instance_valid(from)):
			global_position = from.global_position + offset_from_parent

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
			_sprite.hide()
			aura_0.hide()
			aura_1.hide()
			aura_2.hide()
			stop()
