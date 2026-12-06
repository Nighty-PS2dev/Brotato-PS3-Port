class_name DigSite
extends Node2D

signal dug_up(dig_site)

export (Resource) var crate_data
export (float) var dig_time_min: = 5.0
export (float) var dig_time_max: = 6.0
export (Array, Texture) var textures
export (Array, AudioStream) var dig_sounds
export (float) var digging_pulse_amount: = 0.12
export (float) var digging_pulse_speed: = 6.0
export (Array, Resource) var dug_up_sounds
export (float) var dug_up_sound_db_mod: = 0.0

var dig_time: = 12.0
var progress: = 0.0
var dug_up: = false

var _digging_players: = []

onready var _area: Area2D = $"%Area"
onready var _sprite: Sprite = $"%Sprite"
onready var _dig_particles: CPUParticles2D = $"%dig_particles"
onready var _dig_audio: AudioStreamPlayer2D = $"%AudioStreamPlayer2D"


func _ready() -> void :
	dig_time = rand_range(dig_time_min, dig_time_max)
	var _error = _area.connect("body_entered", self, "_on_body_entered")
	_error = _area.connect("body_exited", self, "_on_body_exited")
	update()


func _physics_process(delta: float) -> void :
	if dug_up or not is_being_dug():
		return

	progress = min(dig_time, progress + delta)
	update()

	if not _dig_audio.playing:
		_dig_audio.stream = dig_sounds.pick_random()
		_dig_audio.pitch_scale = rand_range(0.9, 1.1)
		_dig_audio.play(0)

	if progress >= dig_time:
		_complete()


func is_being_dug() -> bool:
	for player in _digging_players:
		if is_instance_valid(player) and not player.dead and not player.cleaning_up:
			return true

	return false


func can_player_dig(body) -> bool:
	return body is Player


func get_progress_ratio() -> float:
	return clamp(progress / dig_time, 0.0, 1.0)


func _on_body_entered(body) -> void :
	if dug_up or not can_player_dig(body):
		return

	if not _digging_players.has(body):
		_digging_players.append(body)

	if _dig_particles.emitting == false:
		_dig_particles.emitting = true
		$"%AnimationPlayer".play("body_enter")
	update()


func _on_body_exited(body) -> void :
	_digging_players.erase(body)
	_dig_particles.emitting = false
	update()


func _complete() -> void :
	dug_up = true
	_dig_particles.emitting = false
	_digging_players.clear()
	_area.set_deferred("monitoring", false)
	update()

	ProgressData.increment_stat("dig_sites_dug_up")
	ChallengeService.try_complete_challenge(ChallengeService.chal_dig_site_hash, ProgressData.data.dig_sites_dug_up)

	var main = Utils.get_scene_node()

	if crate_data != null and main != null and main.has_method("spawn_consumable"):
		main.spawn_consumable(_get_crate(), global_position, global_position)

	if dug_up_sounds.size() > 0:
		SoundManager2D.play(Utils.get_rand_element(dug_up_sounds), global_position, dug_up_sound_db_mod, 0.1)

	emit_signal("dug_up", self)


func _get_crate() -> ConsumableData:
	var crate: ConsumableData = crate_data.duplicate()
	crate.icon = RunData.current_background.get_zone_consumable_sprite(crate)

	return crate


func _draw() -> void :
	if dug_up:
		_sprite.texture = textures[textures.size() - 1]
	else:
		_sprite.texture = textures[floor((textures.size() - 1) * get_progress_ratio())]
