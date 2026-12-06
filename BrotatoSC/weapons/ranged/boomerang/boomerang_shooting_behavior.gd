class_name BoomerangShootingBehavior
extends RangedWeaponShootingBehavior

var _projectiles_in_flight: = []


func shoot(_distance: float) -> void :
	SoundManager.play(Utils.get_rand_element(_parent.current_stats.shooting_sounds), _parent.current_stats.sound_db_mod, 0.2)

	_parent.set_shooting(true)

	var attack_id: = _get_next_attack_id()
	var target_distance: = _get_target_distance()

	for i in _parent.current_stats.nb_projectiles:
		var proj_rotation = rand_range(_parent.rotation - _parent.current_stats.projectile_spread, _parent.rotation + _parent.current_stats.projectile_spread)
		var projectile = shoot_projectile(proj_rotation, Vector2(cos(proj_rotation), sin(proj_rotation)))

		if not is_instance_valid(projectile):
			continue

		projectile._hitbox.player_attack_id = attack_id
		projectile.start_flight(_parent._parent, proj_rotation, _parent.current_stats.max_range, target_distance)
		_projectiles_in_flight.push_back(projectile)
		var _error = projectile.connect("returned", self, "_on_projectile_returned", [], CONNECT_ONESHOT)

	if _projectiles_in_flight.empty():
		_parent.set_shooting(false)


func _get_target_distance() -> float:
	if _parent._current_target.size() == 0 or not is_instance_valid(_parent._current_target[0]):
		return - 1.0

	return _parent.muzzle.global_position.distance_to(Utils.get_target_position(_parent._current_target[0], _parent.muzzle.global_position))


func _on_projectile_returned(projectile: Node) -> void :
	_projectiles_in_flight.erase(projectile)

	if _projectiles_in_flight.empty():
		_parent.set_shooting(false)
