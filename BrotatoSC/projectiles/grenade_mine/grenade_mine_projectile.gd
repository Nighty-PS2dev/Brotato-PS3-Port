class_name GrenadeMineProjectile
extends PlayerProjectile

enum State{FLYING, FUSING, SPENT}

const FALLBACK_FUSE_DURATION: = 0.75
const STICK_DISTANCE: = 40.0
const WALL_MARGIN: = 16.0
const MAX_WALL_BOUNCES: = 3

var _state = State.FLYING
var _fuse: = 0.0
var _fuse_duration: = FALLBACK_FUSE_DURATION
var _explode_args: = WeaponServiceExplodeArgs.new()
var _spawn_args: = WeaponServiceSpawnProjectileArgs.new()
var _stuck_target: Node2D = null
var _stick_offset: = Vector2.ZERO
var _stuck_targets: = []
var _wall_bounces: = 0


func shoot() -> void :
	.shoot()
	$"%grenade_animation".play("thrown")
	_hitbox.disable()
	_state = State.FLYING
	_fuse_duration = _get_fuse_duration()
	_stuck_target = null
	_stick_offset = Vector2.ZERO
	_stuck_targets.clear()
	_wall_bounces = 0
	destroy_on_leaving_screen = false
	_sprite.modulate.a = ProgressData.settings.projectile_opacity


func _physics_process(delta: float) -> void :
	if _state == State.FLYING:
		_bounce_on_zone_borders()
		_try_stick_to_touched_target()
		return

	if _state != State.FUSING:
		return

	_follow_stuck_target()

	_fuse -= delta
	if _fuse > 0.0:
		return

	_state = State.SPENT
	_stuck_target = null
	_explode()
	.stop()


func stop( var _from_screen_border: bool = false) -> void :
	if _state != State.FLYING:
		return

	_start_fuse()


func _start_fuse() -> void :
	$"%grenade_animation".play("on_ground")
	rotation = 0.0
	_state = State.FUSING
	_fuse = _fuse_duration
	velocity = Vector2.ZERO


func _bounce_on_zone_borders() -> void :
	var rect: Rect2 = ZoneService.get_current_zone_rect().grow( - WALL_MARGIN)

	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return

	var bounced: = false

	if global_position.x < rect.position.x and velocity.x < 0.0:
		global_position.x = rect.position.x
		velocity.x = - velocity.x
		bounced = true
	elif global_position.x > rect.end.x and velocity.x > 0.0:
		global_position.x = rect.end.x
		velocity.x = - velocity.x
		bounced = true

	if global_position.y < rect.position.y and velocity.y < 0.0:
		global_position.y = rect.position.y
		velocity.y = - velocity.y
		bounced = true
	elif global_position.y > rect.end.y and velocity.y > 0.0:
		global_position.y = rect.end.y
		velocity.y = - velocity.y
		bounced = true

	if not bounced:
		return

	_wall_bounces += 1

	if _wall_bounces > MAX_WALL_BOUNCES:
		_start_fuse()
		return

	rotation = velocity.angle()


func _is_target_alive(target: Node2D) -> bool:
	return is_instance_valid(target) and target.is_inside_tree() and not ("dead" in target and target.dead)


func stick_to(target: Node2D, damage: int, attack_id: int) -> void :
	_hitbox.damage = damage
	_hitbox.player_attack_id = attack_id

	if not _is_target_alive(target):
		_start_fuse()
		return

	_stuck_targets.push_back(target)
	_stick_to(target)


func _try_stick_to_touched_target() -> void :
	var target: = _get_touched_target()
	if target == null:
		return

	_stuck_targets.push_back(target)

	if _piercing <= 0:
		_stick_to(target)
		return

	_piercing -= 1
	_spawn_stuck_grenade(target)


func _stick_to(target: Node2D) -> void :
	_stuck_target = target
	_stick_offset = global_position - target.global_position
	_start_fuse()


func _spawn_stuck_grenade(target: Node2D) -> void :
	var from = _hitbox.from

	if not is_instance_valid(from) or not "effects" in from:
		_stick_to(target)
		return

	_spawn_args.effects = from.effects
	_spawn_args.from_player_index = from.player_index if from.player_index != - 1 else RunData.DUMMY_PLAYER_INDEX
	_spawn_args.damage_tracking_key_hash = _hitbox.damage_tracking_key_hash
	_spawn_args.deferred = true

	var grenade = WeaponService.spawn_projectile(global_position, _weapon_stats, rotation, from, _spawn_args)

	if grenade == null or not grenade.has_method("stick_to"):
		_stick_to(target)
		return

	grenade.call_deferred("stick_to", target, _hitbox.damage, _hitbox.player_attack_id)
	_hitbox.damage = max(1, _hitbox.damage - (_hitbox.damage * _weapon_stats.piercing_dmg_reduction))


func _get_touched_target() -> Node2D:
	var main = Utils.get_scene_node()
	if main == null or not "_entity_spawner" in main or main._entity_spawner == null:
		return null

	var closest: Node2D = null
	var closest_distance_squared: = STICK_DISTANCE * STICK_DISTANCE

	for target in main._entity_spawner.get_all_enemies(false) + main._entity_spawner.neutrals:
		if not _is_target_alive(target) or _stuck_targets.has(target):
			continue

		var distance_squared: = global_position.distance_squared_to(target.global_position)
		if distance_squared <= closest_distance_squared:
			closest = target
			closest_distance_squared = distance_squared

	return closest


func _follow_stuck_target() -> void :
	if _stuck_target == null:
		return

	if not _is_target_alive(_stuck_target):
		_stuck_target = null
		return

	global_position = _stuck_target.global_position + _stick_offset


func _get_fuse_duration() -> float:
	var effect = _get_exploding_effect()
	if effect == null or not "fuse_duration" in effect:
		return FALLBACK_FUSE_DURATION
	return effect.fuse_duration


func _get_exploding_effect():
	for effect in _hitbox.effects:
		if effect is ExplodingEffect:
			return effect
	return null


func _explode() -> void :
	var effect = _get_exploding_effect()
	if effect == null or not Utils.get_chance_success(effect.chance):
		return

	var from = _hitbox.from if is_instance_valid(_hitbox.from) else null

	_explode_args.pos = global_position
	_explode_args.damage = _hitbox.damage
	_explode_args.accuracy = _hitbox.accuracy
	_explode_args.crit_chance = _hitbox.crit_chance
	_explode_args.crit_damage = _hitbox.crit_damage
	_explode_args.burning_data = _hitbox.burning_data
	_explode_args.scaling_stats = _hitbox.scaling_stats
	_explode_args.from_player_index = from.player_index if (from != null and from.player_index != - 1) else RunData.DUMMY_PLAYER_INDEX
	_explode_args.is_healing = _hitbox.is_healing
	_explode_args.damage_tracking_key_hash = _hitbox.damage_tracking_key_hash

	var explosion = WeaponService.explode(effect, _explode_args)

	if from != null and from is Weapon:
		if not explosion.is_connected("hit_something", from, "on_weapon_hit_something"):
			explosion.connect("hit_something", from, "on_weapon_hit_something", [explosion._hitbox])
		if not explosion.is_connected("killed_something", from, "on_killed_something"):
			explosion.connect("killed_something", from, "on_killed_something", [explosion._hitbox])
