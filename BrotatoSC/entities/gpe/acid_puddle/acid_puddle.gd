class_name AcidPuddle
extends Area2D

signal returned_to_pool(puddle)

onready var sprite: Sprite = $"%Sprite"
onready var sprite_outline: Sprite = $"%outline_sprite"
onready var tween: Tween = $Tween
onready var _lifetime_timer: Timer = $"%LifetimeTimer"
onready var _despawn_timer: Timer = $"%DespawnTimer"
onready var collision: CollisionShape2D = $CollisionShape2D

export (Array, Texture) var puddle_sprites: Array
export (Array, Texture) var puddle_sprites_outline: Array

export var damage_per_tick: float = 2.0
export var damage_increase_each_wave: float = 0.1
export var tick_interval: float = 0.5
export var dot_duration_after_exit: float = 3.0

export var spawn_duration: float = 0.3
export var despawn_duration: float = 0.5

export var lifetime: float = 5.0

var _target_scale: Vector2 = Vector2.ONE
var _is_dying: bool = false
onready var _default_lifetime: float = lifetime
onready var _base_scale: Vector2 = scale


func _ready():
	connect("body_entered", self, "_on_body_entered")
	connect("body_exited", self, "_on_body_exited")


func _on_body_entered(body):
	if _is_dying:
		return

	if body is Player:
		body.apply_acid_dot(get_tick_damage(), tick_interval, dot_duration_after_exit, true)

func get_tick_damage() -> int:
	return EntityService.get_final_enemy_damage(damage_per_tick + damage_increase_each_wave * (RunData.current_wave - 1))

func _on_body_exited(body):
	if body is Player:
		body.notify_acid_exit(dot_duration_after_exit)


func init(size: Vector2 = Vector2(1, 1)):
	var rand_sprite: int = int(rand_range(0, puddle_sprites.size() - 1))
	sprite.texture = puddle_sprites[rand_sprite]
	sprite_outline.texture = puddle_sprites_outline[rand_sprite]
	sprite.rotation_degrees = rand_range(0, 360)
	_target_scale = size * _base_scale
	_play_spawn_tween()
	_start_lifetime()

func _start_lifetime():
	if lifetime == - 1:
		return
	_lifetime_timer.start(lifetime)


func _on_LifetimeTimer_timeout() -> void :
	if not _is_dying:
		despawn()

func _play_spawn_tween():
	
	scale = Vector2.ZERO
	modulate.a = 0.0

	tween.stop_all()
	tween.interpolate_property(self, "scale", 
		Vector2.ZERO, _target_scale, spawn_duration, 
		Tween.TRANS_BACK, Tween.EASE_OUT)
	tween.interpolate_property(self, "modulate:a", 
		0.0, 1.0, spawn_duration * 0.5, 
		Tween.TRANS_LINEAR, Tween.EASE_OUT)
	tween.start()


func despawn():
	if _is_dying:
		return
	_is_dying = true
	_lifetime_timer.stop()

	
	if collision:
		collision.set_deferred("disabled", true)

	tween.stop_all()
	tween.interpolate_property(self, "scale", 
		scale, scale * 0.3, despawn_duration, 
		Tween.TRANS_QUAD, Tween.EASE_IN)
	tween.interpolate_property(self, "modulate:a", 
		1.0, 0.0, despawn_duration, 
		Tween.TRANS_LINEAR, Tween.EASE_IN)
	tween.start()

	_despawn_timer.start(despawn_duration)


func _on_DespawnTimer_timeout() -> void :
	_return_to_pool()




func is_active() -> bool:
	return is_inside_tree() and not _is_dying




func get_remaining_lifetime() -> float:
	if lifetime == - 1 or _lifetime_timer.is_stopped():
		return INF
	return _lifetime_timer.time_left

func _return_to_pool() -> void :
	
	
	emit_signal("returned_to_pool", self)
	Utils.disconnect_all_signal_connections(self, "returned_to_pool")

	_is_dying = false
	lifetime = _default_lifetime
	_lifetime_timer.stop()
	_despawn_timer.stop()
	
	tween.remove_all()
	modulate.a = 1.0
	scale = _base_scale
	if collision:
		collision.set_deferred("disabled", false)

	if get_parent() != null and has_meta("pool_id"):
		Utils.get_scene_node().add_node_to_pool(self, get_meta("pool_id"))
	else:
		queue_free()
