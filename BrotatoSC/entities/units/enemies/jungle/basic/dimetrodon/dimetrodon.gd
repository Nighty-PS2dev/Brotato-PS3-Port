class_name Dimetrodon
extends Enemy


export (Resource) var pop_single_sound
onready var _death_shoot_projectiles_behavior = $DeathShootProjectilesBehavior
onready var landShoot = $Land_shoot_behavior

var shoot_projs_on_death = true


func _ready() -> void :
	_death_shoot_projectiles_behavior.init(self)
	landShoot.init(self)
	register_attack_behavior(landShoot)
	register_attack_behavior(_death_shoot_projectiles_behavior)


func respawn() -> void :
	.respawn()
	shoot_projs_on_death = true
	_attack_behavior.reset()
	_attack_behavior.init(self)


func _on_Hurtbox_area_entered(hitbox: Area2D) -> void :

	if hitbox.from != null and is_instance_valid(hitbox.from):
		if hitbox.from is RangedWeapon:
			shoot_projs_on_death = true
		elif hitbox.from is MeleeWeapon:
			shoot_projs_on_death = false
		elif hitbox.from is Pet:
			shoot_projs_on_death = hitbox.from.shoot_projectiles

	._on_Hurtbox_area_entered(hitbox)


func die(args: Entity.DieArgs = Utils.default_die_args) -> void :
	if _current_attack_behavior is JumpAttackBehavior:
		if _current_attack_behavior._shadow != null:
			_current_attack_behavior._shadow.visible = false
		if _current_attack_behavior._land_shadow_warning != null:
			_current_attack_behavior._land_shadow_warning.visible = false
	if Utils.get_scene_node()._wave_timer.time_left > 0.5:
		cleaning_up = args.cleaning_up
		if not cleaning_up:
			if shoot_projs_on_death:
				SoundManager2D.play(pop_single_sound, global_position, 5, 0.3, true)
				if _is_charmed:
					_death_shoot_projectiles_behavior.charm(get_charmed_by_player_index())
				_death_shoot_projectiles_behavior.force_evolution()
				set_attack_behavior_damage(_current_attack_behavior)
				_current_attack_behavior.shoot()
	.die(args)

