class_name Projectile
extends Node2D

signal hit_something(thing_hit, damage_dealt)
signal critically_hit_something(thing_hit, damage_dealt)

export (bool) var destroy_on_leaving_screen = true
export (float) var stop_delay = 0.0

export (Vector2) var sinusoidal_motion = Vector2(0, 0)
export (Vector2) var sinusoidal_motion_speed = Vector2(5, 5)

var sinusoidal_time: Vector2 = Vector2(0, 0)
var sinusoidal_offset: Vector2 = Vector2(0, 0)

var velocity = Vector2.ZERO

var _enable_stop_delay: = false
var _elapsed_delay: = 0.0
var _original_collision_layer: int
var _original_sprite_material: Material
var _original_hitbox_disabled: bool

var killed_something_connected: = false
var hit_something_connected: = false
var critically_hit_something_connected: = false

var _hitbox_args: = Hitbox.HitboxArgs.new()

const EVOLUTION_PUDDLE_NONE: = 0
const EVOLUTION_PUDDLE_ACID: = 1
const EVOLUTION_PUDDLE_PETROL: = 2

var evolution_puddle_type: = EVOLUTION_PUDDLE_NONE
var _animation_time_factor: = 1.0

onready var _sprite: = $"%Sprite" as Sprite
export (bool) var clear_material_when_pooled: = true
onready var _hitbox: = $"%Hitbox" as Area2D
onready var _animation_player: = $"%AnimationPlayer"


func _ready() -> void :
	z_index = 1
	_original_collision_layer = _hitbox.collision_layer
	_original_sprite_material = _sprite.material
	_original_hitbox_disabled = _hitbox.is_disabled()


func _physics_process(delta: float) -> void :
	var time_factor: = _get_time_factor()

	if time_factor != _animation_time_factor:
		_animation_player.playback_speed *= time_factor / _animation_time_factor
		_animation_time_factor = time_factor

	delta *= time_factor

	if sinusoidal_motion.x != 0 or sinusoidal_motion.y != 0:
		sinusoidal_time += Vector2(delta * sinusoidal_motion_speed.x, delta * sinusoidal_motion_speed.y)
		sinusoidal_offset = Vector2(sin(sinusoidal_time.x), sin(sinusoidal_time.y)) * sinusoidal_motion * 0.5
	position += (velocity + sinusoidal_offset) * delta

	if _enable_stop_delay:
		_elapsed_delay += 60 * delta

		if _elapsed_delay >= stop_delay:
			_return_to_pool()
		return

	if destroy_on_leaving_screen and not ZoneService.current_zone_max_camera_rect.has_point(position):
		stop(true)

func deflect(enemy_position: Vector2, deflect_angle_deg: float):
	var dir = velocity.normalized()
	var side = 1 if randf() < 0.5 else - 1
	dir = dir.rotated(deg2rad(deflect_angle_deg * side))
	velocity = dir * velocity.length()
	rotation = velocity.angle()

func shoot() -> void :
	_hitbox.active = true
	if not _original_hitbox_disabled:
		_hitbox.enable()

	if _animation_player.assigned_animation != "":
		_animation_player.play()


func stop( var from_screen_border: bool = false) -> void :
	if _enable_stop_delay:
		return

	_hitbox.active = false
	_hitbox.disable()
	_hitbox.ignored_objects.clear()

	if stop_delay > 0:
		_enable_stop_delay = true
	else:
		_return_to_pool()



func _return_to_pool() -> void :
	velocity = Vector2.ZERO
	_hitbox.collision_layer = _original_collision_layer
	_enable_stop_delay = false
	_elapsed_delay = 0
	sinusoidal_time = Vector2.ZERO
	sinusoidal_offset = Vector2.ZERO
	if clear_material_when_pooled:
		_sprite.material = null
	else:
		_sprite.material = _original_sprite_material
	_animation_player.stop()

	if _animation_time_factor != 1.0:
		_animation_player.playback_speed /= _animation_time_factor
		_animation_time_factor = 1.0

	killed_something_connected = false;
	hit_something_connected = false;
	critically_hit_something_connected = false;

	Utils.disconnect_all_signal_connections(self, "hit_something")
	Utils.disconnect_all_signal_connections(self._hitbox, "killed_something")
	Utils.disconnect_all_signal_connections(self, "critically_hit_something")

	if is_instance_valid(_hitbox.from) and _hitbox.from.has_signal("died") and _hitbox.from.is_connected("died", self, "on_entity_died"):
		_hitbox.from.disconnect("died", self, "on_entity_died")

	if get_parent() != null:
		Utils.get_scene_node().add_node_to_pool(self, get_meta("pool_id"))


func get_damage() -> int:
	return _hitbox.damage


func set_damage(value: float, hitbox_args: Hitbox.HitboxArgs = _hitbox_args) -> void :
	assert (_hitbox)
	_hitbox.set_damage(value, hitbox_args)


func set_damage_tracking_key(damage_tracking_key: int) -> void :
	assert (_hitbox)
	_hitbox.damage_tracking_key_hash = damage_tracking_key


func set_knockback_vector(knockback_direction: Vector2, knockback_amount: float, knockback_piercing: float) -> void :
	assert (_hitbox)
	_hitbox.set_knockback(knockback_direction, knockback_amount, knockback_piercing)


func set_effect_scale(effect_scale: float) -> void :
	assert (_hitbox)
	_hitbox.effect_scale = effect_scale


func set_speed_percent_modifier(speed_percent_modifier: float) -> void :
	assert (_hitbox)
	_hitbox.speed_percent_modifier = speed_percent_modifier


func set_ignored_objects(objects: Array) -> void :
	_hitbox.ignored_objects = objects


func _get_time_factor() -> float:
	return 1.0


func _get_enemy_time_factor() -> float:
	var from = _hitbox.from if _hitbox != null else null

	if is_instance_valid(from) and "_is_charmed" in from and from._is_charmed:
		return 1.0

	return EntityService.enemy_time_factor


func set_from(from: Node) -> void :
	if _hitbox != null and is_instance_valid(_hitbox):
		_hitbox.from = from

	evolution_puddle_type = _read_evolution_puddle_type(from)

func _read_evolution_puddle_type(from: Node) -> int:
	if from == null or not is_instance_valid(from) or not "_is_charmed" in from:
		return EVOLUTION_PUDDLE_NONE

	if from._is_charmed:
		return EVOLUTION_PUDDLE_NONE

	if from._is_mutant:
		return EVOLUTION_PUDDLE_ACID

	if from._is_meca:
		return EVOLUTION_PUDDLE_PETROL

	return EVOLUTION_PUDDLE_NONE


func spawn_evolution_puddle(pos: Vector2, is_small: bool = true) -> void :
	if evolution_puddle_type == EVOLUTION_PUDDLE_NONE:
		return

	var spawner = Utils.get_scene_node()._gpe_spawner

	if evolution_puddle_type == EVOLUTION_PUDDLE_ACID:
		var _acid = spawner.get_new_acid_puddle_at_pos(pos, false, is_small)
	else:
		var _petrol = spawner.get_new_petrol_puddle_at_pos(pos, false, is_small)


func set_collision_layer(value: int) -> void :
	_hitbox.collision_layer = value


func set_sprite_material(material: ShaderMaterial) -> void :
	_sprite.material = material


func disable_hitbox() -> void :
	_hitbox.disable()


func enable_hitbox() -> void :
	_hitbox.enable()



func on_entity_died(_entity: Entity, _args: Entity.DieArgs) -> void :
	stop()
