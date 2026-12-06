class_name SoundManagerParent
extends Node

enum {SOUND, VOLUME, PITCH_RAND, POSITION}

const MAX_SOUNDS = 16

var num_players = 12
var bus = "Sound"

var players_available = []
var sounds_to_play = []

var _last_played: = {}


func _ready() -> void :

	pause_mode = PAUSE_MODE_PROCESS

	for i in num_players:
		var p = instance_player()
		add_child(p)
		players_available.append(p)
		p.connect("finished", self, "_on_stream_finished", [p])
		p.bus = bus


func clear_queue() -> void :
	sounds_to_play.clear()


func instance_player() -> Node:
	return AudioStreamPlayer.new()


func _on_stream_finished(stream: Object) -> void :
	if not players_available.has(stream):
		players_available.append(stream)


func _process(_delta) -> void :
	if players_available.empty():
		return

	var sound_to_play = _pop_next_playable_sound()
	if sound_to_play == null:
		return

	var player = players_available.pop_front()

	set_additional_properties_if_needed(sound_to_play, player)

	player.stream = sound_to_play[SOUND]
	player.volume_db = sound_to_play[VOLUME]
	player.pitch_scale = 1.0 + rand_range(
		- sound_to_play[PITCH_RAND], 
		sound_to_play[PITCH_RAND]
	)

	player.play()






func _pop_next_playable_sound():
	while not sounds_to_play.empty():
		var sound_to_play = sounds_to_play.pop_front()
		if sound_to_play[SOUND] != null:
			return sound_to_play

	return null


func can_play_sound(sound: Resource, cooldown: float) -> bool:
	if cooldown <= 0.0:
		return true

	var now: = OS.get_ticks_msec() / 1000.0

	if _last_played.has(sound):
		if now - _last_played[sound] < cooldown:
			return false

	_last_played[sound] = now
	return true

func set_additional_properties_if_needed(_sound_to_play: Array, player: Node) -> void :
	pass
