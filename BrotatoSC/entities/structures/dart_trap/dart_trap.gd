class_name DartTrap
extends Structure

export (int) var nb_projectiles = 6
export (Resource) var pressed_sprite = null
export (Array, Resource) var pressed_sounds

onready var _sprite = $Animation / Sprite
onready var _original_texture = _sprite.texture

var _damage_tracking_key_hash: int = Keys.empty_hash
var _spawn_projectile_args_trap: = WeaponServiceSpawnProjectileArgs.new()


func respawn() -> void :
	.respawn()
	_sprite.texture = _original_texture


func _on_Area2D_body_entered(_body: Node) -> void :

	if dead or _sprite.texture == pressed_sprite: return

	SoundManager2D.play(Utils.get_rand_element(pressed_sounds), global_position, 5, 0.2)
	_sprite.texture = pressed_sprite


func _on_Area2D_body_exited(_body: Node) -> void :
	call_deferred("shoot_darts")


func shoot_darts() -> void :
	if dead: return

	for i in nb_projectiles:
		var direction = (2 * PI / nb_projectiles) * i

		_spawn_projectile_args_trap.effects = effects
		_spawn_projectile_args_trap.from_player_index = player_index
		_spawn_projectile_args_trap.damage_tracking_key_hash = _damage_tracking_key_hash

		var _projectile = WeaponService.manage_special_spawn_projectile(
			self, 
			stats, 
			direction, 
			false, 
			null, 
			self, 
			_spawn_projectile_args_trap
		)

	die()


func die(args: Entity.DieArgs = Utils.default_die_args) -> void :
	assert ( not dead)
	if is_instance_valid(curse_particle_instance):
		curse_particle_instance.queue_free()

	_collision.disabled = true

	cleaning_up = args.cleaning_up
	_animation_player.playback_speed = 1
	dead = true
	_animation_player.play("death")
	emit_signal("died", self, args)


func set_data(data: Resource) -> void :
	.set_data(data)

	if "nb_darts" in data and data.nb_darts > 0:
		nb_projectiles = data.nb_darts

	
	_damage_tracking_key_hash = data.tracking_key_hash if data.tracking_key_hash != Keys.empty_hash else Keys.generate_hash(data.tracking_key)

	if data.is_cursed:
		curse_particle_instance = curse_particles.instance()
		add_child(curse_particle_instance)
		add_outline(Utils.CURSE_COLOR)
