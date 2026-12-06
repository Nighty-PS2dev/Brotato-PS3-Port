class_name MolotovProjectile
extends FireballProjectile

var _puddle_spawned_on_hit: = false
export (Array, Resource) var impacts_sounds = []


func shoot() -> void :
	.shoot()
	_puddle_spawned_on_hit = false


func _on_Hitbox_hit_something(thing_hit: Node, damage_dealt: int) -> void :
	_spawn_fire_puddle()
	_puddle_spawned_on_hit = true
	._on_Hitbox_hit_something(thing_hit, damage_dealt)
	_puddle_spawned_on_hit = false


func stop( var _from_screen_border: bool = false) -> void :
	if not _puddle_spawned_on_hit:
		_spawn_fire_puddle()
	.stop(_from_screen_border)


func _get_fire_puddle_effect():
	for effect in _hitbox.effects:
		if effect is FirePuddleOnHitEffect:
			return effect
	return null


func _spawn_fire_puddle() -> void :
	var effect = _get_fire_puddle_effect()
	if effect == null or effect.burning_data == null:
		return

	var from = _hitbox.from
	var player_index: int = from.player_index if (is_instance_valid(from) and from.player_index != - 1) else RunData.DUMMY_PLAYER_INDEX
	var scaled: BurningData = WeaponService.init_burning_data(effect.burning_data, player_index)
	scaled.from = from

	var spawner = Utils.get_scene_node()._gpe_spawner
	var _puddle = spawner.get_new_fire_puddle_at_pos(global_position, scaled, effect.puddle_scale, effect.puddle_lifetime, player_index)

	if impacts_sounds.size() > 0:
		SoundManager2D.play(Utils.get_rand_element(impacts_sounds), global_position, - 2, 0.1)
