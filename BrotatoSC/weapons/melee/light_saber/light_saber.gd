class_name LightSaberWeapon
extends MeleeWeapon

var _projectiles_in_range: = []
var _deflect_stats: RangedWeaponStats = null
var _deflect_args: = WeaponServiceSpawnProjectileArgs.new()
var _pending_deflects: = []


func init_stats(at_wave_begin: bool = true) -> void :
	.init_stats(at_wave_begin)

	_deflect_stats = null

	for effect in effects:
		if effect is DeflectProjectilesEffect and effect.weapon_stats != null:
			_deflect_stats = WeaponService.init_ranged_stats(effect.weapon_stats, player_index, true)


func get_direction_and_calculate_target() -> float:
	var targets: = _get_live_projectiles()
	targets.append_array(_targets_in_range)

	if targets.empty():
		return rotation if _is_shooting else _current_idle_angle

	_current_target = Utils.get_nearest_no_max(targets, global_position, current_stats.min_range)

	if _current_target[0] == null:
		return rotation if _is_shooting else _current_idle_angle

	return (Utils.get_target_position(_current_target[0], global_position) - global_position).angle()


func get_direction() -> float:
	_drop_stale_projectile_target()
	return .get_direction()


func should_shoot() -> bool:
	_drop_stale_projectile_target()
	return .should_shoot()


func is_deflectable(projectile: Node) -> bool:
	return (
		is_instance_valid(projectile)
		and projectile is EnemyProjectile
		and not projectile is EnemyProjectileRotating
		and projectile.is_inside_tree()
		and projectile.has_meta("pool_id")
		and projectile.velocity != Vector2.ZERO
		and projectile._hitbox.active
	)


func _drop_stale_projectile_target() -> void :
	if _current_target.empty():
		return

	var target = _current_target[0]

	if is_instance_valid(target) and target is Projectile and not is_deflectable(target):
		_current_target.clear()


func _get_live_projectiles() -> Array:
	var live: = []

	for projectile in _projectiles_in_range:
		if is_deflectable(projectile):
			live.push_back(projectile)

	_projectiles_in_range = live
	return live.duplicate()


func _on_Range_area_entered(area: Area2D) -> void :
	var projectile = area.get_parent()

	if is_deflectable(projectile) and not _projectiles_in_range.has(projectile):
		_projectiles_in_range.push_back(projectile)


func _on_Range_area_exited(area: Area2D) -> void :
	var projectile = area.get_parent()
	_projectiles_in_range.erase(projectile)

	if not _current_target.empty() and _current_target[0] == projectile:
		_current_target.clear()


func _on_Hitbox_area_entered(area: Area2D) -> void :
	var projectile = area.get_parent()

	if is_deflectable(projectile) and not _pending_deflects.has(projectile):
		_pending_deflects.push_back(projectile)
		call_deferred("_deflect", projectile)


func _deflect(projectile: Node2D) -> void :
	_pending_deflects.erase(projectile)

	if not is_deflectable(projectile):
		return

	var pos: = projectile.global_position
	_projectiles_in_range.erase(projectile)

	if not _current_target.empty() and _current_target[0] == projectile:
		_current_target.clear()

	projectile.stop(true)

	if _deflect_stats == null:
		return

	var target = _get_nearest_enemy(pos)

	if target == null:
		return

	var direction: float = (Utils.get_target_position(target, pos) - pos).angle()
	_deflect_args.deferred = true
	_deflect_args.effects = []
	_deflect_args.from_player_index = player_index
	_deflect_args.knockback_direction = Vector2(cos(direction), sin(direction))

	var deflected = WeaponService.spawn_projectile(pos, _deflect_stats, direction, self, _deflect_args)

	if is_instance_valid(deflected) and not deflected.hit_something_connected:
		var _error = deflected.connect("hit_something", self, "on_weapon_hit_something", [deflected._hitbox])
		deflected.hit_something_connected = true


func _get_nearest_enemy(pos: Vector2) -> Node2D:
	var main = Utils.get_scene_node()

	if main == null or not "_entity_spawner" in main or main._entity_spawner == null:
		return null

	var enemies: = []

	for enemy in main._entity_spawner.get_all_enemies(false):
		if is_instance_valid(enemy) and not enemy.dead:
			enemies.push_back(enemy)

	return Utils.get_nearest_no_max(enemies, pos)[0]
