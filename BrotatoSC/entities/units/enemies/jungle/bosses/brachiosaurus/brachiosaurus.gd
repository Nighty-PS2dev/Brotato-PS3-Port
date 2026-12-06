class_name Brachiosaurus
extends Boss

export (PackedScene) var pivots_scene
export (Array, AudioStream) var attack_sounds

var current_projectiles_cooldown = 0.0
var shoot_on_change_phase_behavior_cd = 99999999
var shoot_on_charge_last_phase_behavior_cd = 1800
var laser_cd = 200

onready var _charging_shoot_projectiles_behavior = $ChargingShootProjectilesBehavior
onready var _shoot_on_charge_last_phase_behavior = $ShootOnChargeLastPhaseBehavior
onready var _laser_phase_behavior = $LaserPhaseBehavior
onready var _brachiosaurus_animation_player: AnimationPlayer = $"%BrachiosaurusAnimationPlayer"
onready var _audiostream: AudioStreamPlayer2D = $"%audio_stream"

var pivots
var current_state = 0
var is_laser_attack = false
var did_move_edge = false
var first_attack_done = false
var nb_move_done = 0
var death_sound = load("res://entities/units/enemies/jungle/bosses/brachiosaurus/brachiosaurus_death.wav")

func _ready() -> void :
	_charging_shoot_projectiles_behavior.init(self)
	_shoot_on_charge_last_phase_behavior.init(self)
	_laser_phase_behavior.init(self)
	register_attack_behavior(_charging_shoot_projectiles_behavior)
	register_attack_behavior(_shoot_on_charge_last_phase_behavior)
	register_attack_behavior(_laser_phase_behavior)
	_move_locked = true
	_prevent_targeting = true
	_prevent_contact_damage = true
	_idle_playback_speed = 1.0
	if _is_mutant:
		_brachiosaurus_animation_player._closed_mouth_animation_mutant()
	elif _is_meca:
		_brachiosaurus_animation_player._closed_mouth_animation_mecha()
	else:
		_brachiosaurus_animation_player._closed_mouth_animation_base()

func _physics_process(delta: float) -> void :

	if cleaning_up or dead:
		return

	_brachiosaurus_animation_player.playback_speed = get_time_factor()

	if _current_attack_behavior != null and first_attack_done == false:
		first_attack_done = true
		_current_attack_behavior.shoot()

	current_projectiles_cooldown = max(0.0, current_projectiles_cooldown - 60 * delta * get_time_factor())
	shoot_on_change_phase_behavior_cd = max(0.0, shoot_on_change_phase_behavior_cd - 60 * delta * get_time_factor())
	shoot_on_charge_last_phase_behavior_cd = max(0.0, shoot_on_charge_last_phase_behavior_cd - 60 * delta * get_time_factor())
	laser_cd = max(0.0, laser_cd - 60 * delta * get_time_factor())



	if shoot_on_change_phase_behavior_cd <= 0.0 and not dead:

		shoot_on_change_phase_behavior_cd = Utils.LARGE_NUMBER


	if is_laser_attack and laser_cd <= 50.0 and did_move_edge == false:
		did_move_edge = true

		nb_move_done += 1
		if nb_move_done > 2:

			current_projectiles_cooldown = _charging_shoot_projectiles_behavior.cooldown
			_charging_shoot_projectiles_behavior.shoot()
			nb_move_done = 0

	if is_laser_attack and laser_cd <= 0.0:
		_current_movement_behavior.should_follow_player = true
		_current_movement_behavior.get_movement()
		_laser_phase_behavior.force_evolution()
		_current_attack_behavior.shoot()
		laser_cd = 200
		did_move_edge = false


func _on_CheckStateTimer_timeout() -> void :

	on_state_changed(current_state)
	current_state += 1


func _on_AttackBehavior_wanted_to_spawn_an_enemy(enemy_scene: PackedScene, at_position: Vector2) -> void :
	emit_signal("wanted_to_spawn_an_enemy", enemy_scene, at_position, self, get_charmed_by_player_index())

func on_state_changed(new_state: int) -> void :
	show()
	_hitbox.enable()
	_hurtbox.enable()
	_current_movement_behavior.move_to_new_edge()
	if new_state == 0:
		is_laser_attack = true
		reset_speed_stat(50)
		shoot_on_change_phase_behavior_cd = 30.0
		did_move_edge = false
		_laser_phase_behavior.force_evolution()
		_current_attack_behavior.shoot()
		laser_cd = 200
	elif new_state == 1:
		is_laser_attack = false
		did_move_edge = false
		reset_speed_stat(0)
		pivots = pivots_scene.instance()
		add_child(pivots)
		for child in pivots.get_bullets():
			register_additional_projectile(child)
		shoot_on_change_phase_behavior_cd = 30.0
		_current_attack_behavior._current_cd = 75.0


func _on_AnimationPlayer_animation_finished(anim_name: String) -> void :
	if anim_name != "idle" and anim_name != "death_boss":
		_animation_player.play("idle")
		_animation_player.playback_speed = _idle_playback_speed

	_current_attack_behavior.animation_finished(anim_name)


func die(args: Entity.DieArgs = Utils.default_die_args) -> void :
	.die(args)

	_animation_player.play("death_boss")
	_audiostream.stream = death_sound
	_audiostream.volume_db = linear2db(ProgressData.settings.volume.sound)
	_audiostream.play()

	if pivots:
		pivots.free_pivots()


func _on_MovementBehavior_start_moving():
	if _audiostream.stream != death_sound:
		_audiostream.stream = attack_sounds.pick_random()
		_audiostream.volume_db = linear2db(ProgressData.settings.volume.sound)
		_audiostream.pitch_scale = rand_range(0.8, 1.2)
		_audiostream.play()
