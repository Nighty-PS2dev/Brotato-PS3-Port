class_name Tyranosaurus
extends Boss

export (PackedScene) var pivots_scene

var current_projectiles_cooldown = 0.0
var shoot_on_change_phase_behavior_cd = 99999999
var shoot_on_charge_last_phase_behavior_cd = 2700
var charge_lock = false
var count_crocs = 0
var max_crocs_pattern = 2


onready var _laser_attack_behavior = $AttackBehavior
onready var _shoot_on_change_phase_behavior = $ShootOnChangePhaseBehavior
onready var _shoot_on_change_phase_behavior2 = $ShootOnChangePhaseBehavior2
onready var _shoot_on_charge_last_phase_behavior = $ShootOnChargeLastPhaseBehavior
onready var _TRexAnimationPlayer = $"%TRexAnimationPlayer"

var pivots
var charge_sound = load("res://entities/units/enemies/jungle/bosses/tyrannosaurus/trex_breathing.wav")

func _ready() -> void :

	_laser_attack_behavior.init(self)
	_shoot_on_change_phase_behavior.init(self)
	_shoot_on_change_phase_behavior2.init(self)
	_shoot_on_charge_last_phase_behavior.init(self)

	register_attack_behavior(_laser_attack_behavior)
	register_attack_behavior(_shoot_on_change_phase_behavior)
	register_attack_behavior(_shoot_on_change_phase_behavior2)
	register_attack_behavior(_shoot_on_charge_last_phase_behavior)

	if _is_meca:
		_TRexAnimationPlayer.play("closed_mouth_mecha")
	elif _is_mutant:
		_TRexAnimationPlayer.play("closed_mouth_mutant")
	else:
		_TRexAnimationPlayer.play("closed_mouth_normal")


func _physics_process(delta: float) -> void :

	var target_pos = current_target.global_position
	var dir_x = sign(target_pos.x - global_position.x)

	if dir_x != 0 and _move_locked == false:
		sprite.scale.x = abs(sprite.scale.x) * dir_x
	var distance = abs(target_pos.x - global_position.x) + abs(target_pos.y - global_position.y)

	current_projectiles_cooldown = max(0.0, current_projectiles_cooldown - 60 * delta * get_time_factor())
	shoot_on_change_phase_behavior_cd = max(0.0, shoot_on_change_phase_behavior_cd - 60 * delta * get_time_factor())
	shoot_on_charge_last_phase_behavior_cd = max(0.0, shoot_on_charge_last_phase_behavior_cd - 60 * delta * get_time_factor())

	if shoot_on_change_phase_behavior_cd <= 5.0 and charge_lock == false and not dead:
		_current_attack_behavior = _shoot_on_change_phase_behavior
		_shoot_on_change_phase_behavior.shoot()
		SoundManager.playSingle(charge_sound, 0, 0, false, 0.5)
		charge_lock = true
		_move_locked = false
		return
	if shoot_on_change_phase_behavior_cd <= 0.0 and not dead and distance < _shoot_on_change_phase_behavior2.max_range:
		_shoot_on_change_phase_behavior2.shoot()
		shoot_on_change_phase_behavior_cd = 30.0
		charge_lock = false
		_move_locked = false
		count_crocs += 1
		if count_crocs > max_crocs_pattern:
			count_crocs = 0
			shoot_on_change_phase_behavior_cd = 250
			_current_attack_behavior = _laser_attack_behavior
			_current_attack_behavior.reset()
			return

	if (shoot_on_charge_last_phase_behavior_cd <= 0.0 or current_stats.health <= (max_stats.health * 0.5)) and not dead and _move_locked:
		charge_lock = true
		_current_attack_behavior = _shoot_on_charge_last_phase_behavior
		return


func on_state_changed(new_state: int) -> void :
	.on_state_changed(new_state)

	if new_state == 0:
		reset_speed_stat(50)
		shoot_on_change_phase_behavior_cd = 30.0
	elif new_state == 1:
		reset_speed_stat(0)
		pivots = pivots_scene.instance()
		add_child(pivots)
		for child in pivots.get_bullets():
			register_additional_projectile(child)
		shoot_on_change_phase_behavior_cd = 30.0
		_current_attack_behavior._current_cd = 75.0


func die(args: Entity.DieArgs = Utils.default_die_args) -> void :
	.die(args)

	if pivots:
		pivots.free_pivots()
