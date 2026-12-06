class_name CarbonBowShootingBehavior
extends RangedWeaponShootingBehavior


func shoot_projectile(rotation: float = _parent.rotation, knockback: Vector2 = Vector2.ZERO) -> Node:
	var stat_hash: int = _parent.take_next_projectile_stat()

	_ranged_spawn_projectile_args.knockback_direction = knockback
	_ranged_spawn_projectile_args.effects = _parent.effects
	_ranged_spawn_projectile_args.from_player_index = _parent.player_index

	var projectile = WeaponService.spawn_projectile(
		_parent.muzzle.global_position, 
		_parent.get_projectile_stats(stat_hash), 
		rotation, 
		_parent, 
		_ranged_spawn_projectile_args
	)

	if is_instance_valid(projectile):
		projectile.set_meta(_parent.PROJECTILE_STAT_META, stat_hash)
		_parent.apply_projectile_texture(projectile, stat_hash)

	emit_signal("projectile_shot", projectile)
	return projectile
