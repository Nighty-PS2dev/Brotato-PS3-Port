class_name Mosquitor
extends Pet




export (Array, Resource) var projectile_effects
export (String) var damage_tracking_id




export (float) var arrival_distance: = 80.0

var _base_weapon_stats: = RangedWeaponStats.new()
var _current_weapon_stats: = RangedWeaponStats.new()
var _cooldown: float = 0.0
var _damage_tracking_id_hash: int = Keys.empty_hash
var _shoot_projectile_args: = WeaponServiceSpawnProjectileArgs.new()


func init(zone_min_pos: Vector2, zone_max_pos: Vector2, p_players_ref: Array = [], entity_spawner_ref = null) -> void :
	.init(zone_min_pos, zone_max_pos, p_players_ref, entity_spawner_ref)

	_damage_tracking_id_hash = Keys.generate_hash(damage_tracking_id)


func update_data(effect: PetEffect) -> void :
	.update_data(effect)
	_base_weapon_stats = effect.weapon_stats

	reload_data()

	
	_cooldown = rand_range(_current_weapon_stats.cooldown / 4, _current_weapon_stats.cooldown)


func should_data_be_reload() -> bool:
	return true


func reload_data():
	var args: = WeaponServiceInitStatsArgs.new()
	_current_weapon_stats = WeaponService.init_ranged_pet_stats(_base_weapon_stats, player_index, false, args)
	_current_weapon_stats.burning_data.from = self


func set_current_stats(stats: Array) -> void :
	_current_weapon_stats = stats[0]
	_current_weapon_stats.burning_data.from = self


func get_stats() -> Array:
	return [_current_weapon_stats]


func _physics_process(delta: float) -> void :
	if _end_of_wave or dead:
		return

	
	
	if _current_target_behavior.should_update_target():
		_current_target_behavior.update_target()

	_cooldown = max(_cooldown - Utils.physics_one(delta), 0)

	if _cooldown <= 0 and can_shoot():
		shoot()
		_cooldown = _current_weapon_stats.cooldown


func can_shoot() -> bool:
	if not is_instance_valid(current_target) or not (current_target is Enemy) or current_target.dead:
		return false

	var dist_squared = global_position.distance_squared_to(Utils.get_target_position(current_target, global_position))
	return dist_squared <= _current_weapon_stats.max_range * _current_weapon_stats.max_range


func shoot() -> void :
	var target_dir = (Utils.get_target_position(current_target, global_position) - global_position).angle()
	var accuracy_factor = rand_range( - 1 + _current_weapon_stats.accuracy, 1 - _current_weapon_stats.accuracy)
	var next_proj_rotation = target_dir + accuracy_factor

	_shoot_projectile_args.effects = projectile_effects
	_shoot_projectile_args.from_player_index = player_index
	_shoot_projectile_args.damage_tracking_key_hash = _damage_tracking_id_hash

	for _i in _current_weapon_stats.nb_projectiles:
		var proj_rotation = rand_range(
			next_proj_rotation - _current_weapon_stats.projectile_spread, 
			next_proj_rotation + _current_weapon_stats.projectile_spread)
		_shoot_projectile_args.knockback_direction = Vector2(cos(proj_rotation), sin(proj_rotation))
		var _projectile = WeaponService.spawn_projectile(
			global_position, _current_weapon_stats, proj_rotation, self, _shoot_projectile_args)




func get_move_input() -> Vector2:
	var distance = _current_movement.length()

	if distance == 0.0:
		return Vector2.ZERO

	var speed_factor = min(1.0, distance / arrival_distance)
	return (_current_movement / distance) * get_move_speed() * speed_factor




func update_animation(movement: Vector2) -> void :
	.update_animation(movement)
	if movement.length() > arrival_distance * 0.5:
		if not (_animation_player.current_animation == "move" or _animation_player.current_animation == "pet"):
			_animation_player.play("move")
	else:
		if not (_animation_player.current_animation == "idle_pet" or _animation_player.current_animation == "pet"):
			_animation_player.play("idle_pet")


func _can_pet():
	if _check_can_be_pet():
		yield(get_tree().create_timer(0.1), "timeout")
		_animation_player.play("pet")
		yield(get_tree().create_timer(2.5), "timeout")
		_animation_player.play("idle_pet")
