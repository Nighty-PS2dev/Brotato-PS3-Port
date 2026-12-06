class_name WhipWeapon
extends MeleeWeapon

const WHIP_WEAPON_ID: = "weapon_whip"
const JUNGLE_ZONE_ID: = 2

var _base_hitbox_length: = 0.0
var _hitbox_offset: = 0.0


func init_stats(at_wave_begin: bool = true) -> void :
	.init_stats(at_wave_begin)

	var collision: CollisionShape2D = _hitbox.get_node("Collision")

	if _base_hitbox_length <= 0.0:
		collision.shape = collision.shape.duplicate()
		_base_hitbox_length = collision.position.x + collision.shape.extents.x
		_hitbox_offset = sprite.position.x + _hitbox.position.x
		_check_attack_duration()

	var hitbox_scale: float = current_stats.max_range / _base_hitbox_length
	_hitbox.scale = Vector2(hitbox_scale, 1)

	var hitbox_start: float = - _hitbox_offset / hitbox_scale
	collision.shape.extents.x = (_base_hitbox_length - hitbox_start) / 2.0
	collision.position.x = (_base_hitbox_length + hitbox_start) / 2.0

	yield(get_tree(), "physics_frame")
	$"%Tail".global_position = $"%Tailposition".global_position


func _check_attack_duration() -> void :
	var behavior = _shooting_behavior
	var played_animation: String = behavior.animation_name
	var length: float = $AnimationPlayer.get_animation(played_animation).length

	if abs(current_stats.attack_duration - length) > 0.001:
		printerr("%s: attack_duration is %s but animation \"%s\" lasts %ss, displayed cooldown is wrong" % [
			name, current_stats.attack_duration, played_animation, length])


func connect_effects() -> void :
	.connect_effects()

	if not _hitbox.is_connected("killed_something", self, "on_killed_something"):
		var _error = _hitbox.connect("killed_something", self, "on_killed_something", [_hitbox])


func on_killed_something(thing_killed: Node, hitbox: Hitbox) -> void :
	.on_killed_something(thing_killed, hitbox)

	if weapon_id != WHIP_WEAPON_ID or RunData.current_zone != JUNGLE_ZONE_ID:
		return

	if not is_instance_valid(thing_killed) or not "enemy_id" in thing_killed:
		return

	ProgressData.increment_stat("whip_jungle_kills")
	ChallengeService.try_complete_challenge(ChallengeService.chal_whip_it_hash, ProgressData.data.whip_jungle_kills)


func get_direction_and_calculate_target() -> float:
	if _targets_in_range.empty():
		return rotation if _is_shooting else _current_idle_angle

	_current_target = _get_farthest_target_in_reach()

	if _current_target[0] == null:
		return .get_direction_and_calculate_target()

	return (Utils.get_target_position(_current_target[0], global_position) - global_position).angle()


func _get_farthest_target_in_reach() -> Array:
	var farthest: = [null, 0.0]
	var min_distance_squared: = float(current_stats.min_range * current_stats.min_range)
	var max_distance_squared: = float(current_stats.max_range * current_stats.max_range)

	for target in _targets_in_range:
		if not is_instance_valid(target):
			continue

		var distance_squared: float = Utils.get_target_position(target, global_position).distance_squared_to(global_position)

		if distance_squared <= min_distance_squared or distance_squared > max_distance_squared:
			continue

		if distance_squared > farthest[1]:
			farthest = [target, distance_squared]

	if farthest[0] != null:
		farthest[1] = sqrt(farthest[1])

	return farthest
