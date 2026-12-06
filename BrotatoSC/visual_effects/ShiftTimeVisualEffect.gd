extends TextureRect

onready var _audio_player: AudioStreamPlayer = $"%AudioStreamPlayer"


func _ready() -> void :
	var _error = EntityService.connect("enemy_time_slow_changed", self, "_on_enemy_time_slow_changed")


func _on_enemy_time_slow_changed(active: bool) -> void :
	if active:
		start()
	else:
		stop()


func start() -> void :
	if not _audio_player.playing:
		_audio_player.play()

	if not ProgressData.settings.visual_effects:
		return

	visible = true
	modulate = Color(2, 2, 2)
	var tween = create_tween()
	tween.tween_property(self, "modulate", Color(1, 1, 1), 0.2)
	tween.play()


func stop() -> void :
	_audio_player.stop()
	visible = false
