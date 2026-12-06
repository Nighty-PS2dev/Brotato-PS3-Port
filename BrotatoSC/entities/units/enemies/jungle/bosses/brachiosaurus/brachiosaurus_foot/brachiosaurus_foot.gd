class_name BrachiosaurusFoot
extends Enemy

var chase_time: = 1.9
var lock_time: = 0.3
var delay_after_shot: = 1.5

var timer: = 0.0
var follow_speed: = 350.0

enum State{CHASE, LOCKED, STOMP}
var state = State.CHASE
var frozen_position: = Vector2.ZERO
var is_frozen: = false
var is_hidden: = true
var stomp_end_bool: = false
var prevent_damage: = true
onready var _sprite_foot: Sprite = $Sprite2
onready var _sprite_release: Sprite = $Sprite3
onready var _audiostream: AudioStreamPlayer2D = $"%audio_stream"
var dino_mom = null
var _foot_non_flash_material: ShaderMaterial = null
onready var landShootNormal: ShootingAttackBehavior = $AttackBehaviorNormal
onready var landShootMutant: ShootingAttackBehavior = $AttackBehaviorMutant
onready var landShootMeca: ShootingAttackBehavior = $AttackBehaviorMeca

func _ready() -> void :
	dino_mom = get_tree().current_scene.find_node("Brachiosaurus", true, false)
	shoot()
	landShootNormal.init(self)
	landShootMutant.init(self)
	landShootMeca.init(self)
	if is_instance_valid(dino_mom):
		dino_mom._current_movement_behavior.move_away()
		_is_meca = dino_mom._is_meca
		_is_mutant = dino_mom._is_mutant
	is_hidden = true
	_move_locked = false
	stomp_end_bool = false
	_can_move = true
	_prevent_contact_damage = true
	_prevent_targeting = true
	_hitbox.disable()
	_collision.disabled = true
	_sprite_foot.hide()
	sprite.scale = Vector2(2, 2)
	sprite.show()

func respawn() -> void :
	.respawn()

	timer = chase_time + lock_time
	sprite.scale = Vector2(2, 2)
	sprite.show()
	_sprite_foot.hide()
	_sprite_release.hide()
	set_foot_state_chase()
	is_frozen = false
	_prevent_targeting = true
	stomp_end_bool = false
	_move_locked = false
	_can_move = true
	_collision.disabled = true
	shoot()

func hide_parent() -> void :
	if not is_instance_valid(dino_mom):
		return
	dino_mom.hide()
	dino_mom._hitbox.disable()
	dino_mom._hurtbox.disable()
	is_hidden = true

func take_damage(value: int, args: TakeDamageArgs) -> Array:
	if prevent_damage:
		return [0, 0, false]
	var damage_taken: = .take_damage(value, args)
	args.hide_feedback = true
	if is_instance_valid(dino_mom):
		dino_mom.take_damage(value, args)
	args.hide_feedback = false
	return damage_taken

func shoot() -> void :
	if is_frozen:
		return
	if is_instance_valid(dino_mom):
		if dino_mom.current_state == 0:
			hide_parent()

	timer = chase_time + lock_time
	set_foot_state_chase()
	delay_after_shot = 1.5

	_animation_player.stop()
	var anim_list = _animation_player.get_animation_list()

	_animation_player.play("stomp_charge")
	_animation_player.playback_speed = 1

	_sprite_release.hide()

func flash() -> void :
	.flash()
	var is_already_flashing = _sprite_foot.material == flash_mat
	if not is_already_flashing:
		_foot_non_flash_material = _sprite_foot.material
		_sprite_foot.material = flash_mat

func _on_FlashTimer_timeout() -> void :
	._on_FlashTimer_timeout()
	if _sprite_foot.material == flash_mat:
		_sprite_foot.material = _foot_non_flash_material

func _physics_process(delta: float) -> void :

	if cleaning_up or dead:
		return
	if not is_instance_valid(dino_mom) or dino_mom.dead:
		despawn()
		return

	delta *= get_time_factor()

	if state == State.STOMP:
		delay_after_shot -= delta
		if delay_after_shot <= 0.25 and stomp_end_bool == false:
			stomp_end_bool = true
			_sprite_release.hide()
			_animation_player.play("stomp_end")
			_animation_player.playback_speed = 1
		if delay_after_shot <= 0:
			is_hidden = true
			sprite.hide()
			_sprite_foot.hide()
			is_frozen = false
			_move_locked = true
			_can_move = false
			despawn()
			return

	if is_frozen:
		global_position = frozen_position
		return
	if is_hidden:
		timer -= delta

		if timer <= lock_time * 2 and state == State.CHASE:
			_sprite_foot.show()
		if timer <= lock_time and state == State.CHASE:
			state = State.LOCKED
		_hitbox.disable()

		if timer <= 0.1 and stomp_end_bool == false:
			if not _sprite_release.is_visible_in_tree():
				if _is_meca:
					landShootMeca.shoot()
				elif _is_mutant:
					landShootMutant.shoot()
				else:
					landShootNormal.shoot()
			_sprite_release.show()
		if timer <= 0.25 and stomp_end_bool == false:
			_hitbox.enable()

		if timer <= 0.4 and state != State.STOMP and not _audiostream.playing:
			_audiostream.pitch_scale = rand_range(0.8, 1.2)
			_audiostream.volume_db = linear2db(ProgressData.settings.volume.sound)
			_audiostream.play()

		if timer <= 0 and state != State.STOMP:
			_hitbox.enable()
			set_foot_state_stomp()
			_stomp()
			return

		if state == State.CHASE:
			var target_pos = current_target.global_position
			var dir_x = sign(target_pos.x - global_position.x)

			if dir_x != 0:
				_sprite_foot.flip_h = (abs(_sprite_foot.scale.x) * dir_x) < 0

			global_position = global_position.move_toward(
				target_pos, 
				follow_speed * delta
			)
func set_foot_state_chase() -> void :
	state = State.CHASE
	_hitbox.disable()
	prevent_damage = true
	_prevent_contact_damage = true

func set_foot_state_stomp() -> void :
	state = State.STOMP
	_hitbox.enable()
	prevent_damage = false
	_prevent_contact_damage = false
	_prevent_targeting = false

func _stomp() -> void :

	_collision.disabled = false
	
	frozen_position = global_position
	is_frozen = true
	Utils.get_scene_node()._gpe_spawner.spawn_single_hole_at_position(frozen_position)

	_hitbox.enable()
	_sprite_foot.show()
	_sprite_release.show()


func can_target_pet(pet: Node) -> bool:
	return pet.can_be_targeted_by_bosses
