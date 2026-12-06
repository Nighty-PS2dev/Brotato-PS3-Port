class_name FireTrailEffectBehavior
extends PlayerEffectBehavior

onready var _spawn_timer: Timer = $"%SpawnTimer"

var _gpe_spawner = null


func _ready() -> void :
	_gpe_spawner = Utils.get_scene_node()._gpe_spawner
	_spawn_timer.start()


func should_add_on_spawn() -> bool:
	return RunData.get_player_effect(Keys.fire_trail_hash, _player_index).size() > 0


func on_death(_die_args: Entity.DieArgs) -> void :
	_spawn_timer.stop()


func _on_SpawnTimer_timeout() -> void :
	if _parent.dead or _parent.cleaning_up:
		return

	var effects: Array = RunData.get_player_effect(Keys.fire_trail_hash, _player_index)

	if effects.empty():
		return

	
	var scaled_burning_data: BurningData = WeaponService.get_fire_puddle_burning_data(effects, _player_index)
	var _puddle = _gpe_spawner.get_new_fire_puddle_at_pos(_parent.global_position, scaled_burning_data, _get_puddle_scale(effects), GPESpawner.FIRE_PUDDLE_LIFETIME, _player_index)


func _get_puddle_scale(effects: Array) -> Vector2:
	var puddle_scale: = Vector2.ZERO

	for effect in effects:
		if effect.puddle_scale.x > puddle_scale.x:
			puddle_scale = effect.puddle_scale

	return puddle_scale
