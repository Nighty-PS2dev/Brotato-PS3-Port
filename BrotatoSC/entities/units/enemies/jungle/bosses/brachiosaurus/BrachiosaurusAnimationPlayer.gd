extends AnimationPlayer

onready var _audio_shoot: AudioStreamPlayer2D = $"%audio_shoot"

func _open_mouth_animation_base():
	_audio_shoot.pitch_scale = rand_range(0.8, 1.2)
	_audio_shoot.volume_db = linear2db(ProgressData.settings.volume.sound)
	_audio_shoot.play()
	play("open_mouth_base")

func _closed_mouth_animation_base():
	play("closed_mouth_base")

func _open_mouth_animation_mecha():
	_audio_shoot.pitch_scale = rand_range(0.8, 1.2)
	_audio_shoot.volume_db = linear2db(ProgressData.settings.volume.sound)
	_audio_shoot.play()
	play("open_mouth_mecha")

func _closed_mouth_animation_mecha():
	play("closed_mouth_mecha")

func _open_mouth_animation_mutant():
	_audio_shoot.pitch_scale = rand_range(0.8, 1.2)
	_audio_shoot.volume_db = linear2db(ProgressData.settings.volume.sound)
	_audio_shoot.play()
	play("open_mouth_mutant")

func _closed_mouth_animation_mutant():
	play("closed_mouth_mutant")
