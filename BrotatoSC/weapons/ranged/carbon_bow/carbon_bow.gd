class_name CarbonBowWeapon
extends RangedWeapon

const SCALING_STAT_NAMES: = CarbonBowStatEffect.SCALING_STAT_NAMES
const PROJECTILE_STAT_META: = "carbon_bow_stat"
const PROJECTILE_REFERENCE_WIDTH: = 120.0
const ARROW_TEXTURES: = {
	"stat_melee_damage": preload("res://weapons/ranged/carbon_bow/carbon_bow_arrow_melee.png"), 
	"stat_ranged_damage": preload("res://weapons/ranged/carbon_bow/carbon_bow_arrow_range.png"), 
	"stat_elemental_damage": preload("res://weapons/ranged/carbon_bow/carbon_bow_arrow_elemental.png"), 
	"stat_engineering": preload("res://weapons/ranged/carbon_bow/carbon_bow_arrow_enginering.png"), 
}
const PROJECTILE_TEXTURES: = {
	"stat_melee_damage": preload("res://weapons/ranged/carbon_bow/carbon_bow_projectile_melee.png"), 
	"stat_ranged_damage": preload("res://weapons/ranged/carbon_bow/carbon_bow_projectile_range.png"), 
	"stat_elemental_damage": preload("res://weapons/ranged/carbon_bow/carbon_bow_projectile_elemental.png"), 
	"stat_engineering": preload("res://weapons/ranged/carbon_bow/carbon_bow_projectile_enginering.png"), 
}

var _scaling_stat_hashes: = []
var _variants: = {}
var _stat_effects: = {}
var _arrow_textures: = {}
var _projectile_textures: = {}
var _next_stat_hash: int = Keys.empty_hash


func init_stats(at_wave_begin: bool = true) -> void :
	.init_stats(at_wave_begin)
	_build_variants()

	if _next_stat_hash == Keys.empty_hash:
		_next_stat_hash = pick_projectile_stat()
		_show_next_arrow()


func update_sprite(new_sprite: Texture) -> void :
	if new_sprite == _original_sprite and _arrow_textures.has(_next_stat_hash):
		new_sprite = _arrow_textures[_next_stat_hash]

	.update_sprite(new_sprite)


func take_next_projectile_stat() -> int:
	var stat_hash: int = _next_stat_hash if _next_stat_hash != Keys.empty_hash else pick_projectile_stat()
	_next_stat_hash = pick_projectile_stat()
	_show_next_arrow()
	return stat_hash


func apply_projectile_texture(projectile: Node2D, stat_hash: int) -> void :
	var texture: Texture = _projectile_textures.get(stat_hash)

	if texture == null or not "_sprite" in projectile or projectile._sprite == null:
		return

	projectile._sprite.texture = texture
	projectile._sprite.scale = Vector2.ONE * PROJECTILE_REFERENCE_WIDTH / texture.get_width()


func _show_next_arrow() -> void :
	if sprite.texture != stats.custom_on_cooldown_sprite:
		update_sprite(_original_sprite)


func _build_variants() -> void :
	if _scaling_stat_hashes.empty():
		for stat_name in SCALING_STAT_NAMES:
			var stat_hash: int = Keys.generate_hash(stat_name)
			_scaling_stat_hashes.push_back(stat_hash)
			_arrow_textures[stat_hash] = ARROW_TEXTURES[stat_name]
			_projectile_textures[stat_hash] = PROJECTILE_TEXTURES[stat_name]

	_variants.clear()
	_stat_effects.clear()

	for effect in effects:
		if effect is CarbonBowStatEffect and effect.stat_name != "":
			_stat_effects[Keys.generate_hash(effect.stat_name)] = effect

	var coefficient: float = stats.scaling_stats[0][1] if not stats.scaling_stats.empty() else 1.0
	var args: = WeaponServiceInitStatsArgs.new()
	args.sets = weapon_sets
	args.effects = effects

	for i in SCALING_STAT_NAMES.size():
		var stat_hash: int = _scaling_stat_hashes[i]
		var effect = _stat_effects.get(stat_hash)
		var base_stats = stats.duplicate()
		base_stats.scaling_stats = [[SCALING_STAT_NAMES[i], coefficient]]

		if stat_hash == Keys.stat_ranged_damage_hash and effect != null:
			base_stats.piercing += int(effect.value)
		elif stat_hash == Keys.stat_elemental_damage_hash and effect != null and effect.burning_data != null:
			base_stats.burning_data = effect.burning_data

		var variant = WeaponService.init_ranged_stats(base_stats, player_index, false, args)
		variant.burning_data.from = self
		_variants[stat_hash] = variant


func pick_projectile_stat() -> int:
	var weights: = []
	var total: = 0.0

	for stat_hash in _scaling_stat_hashes:
		var weight: float = max(0.0, Utils.get_stat(stat_hash, player_index))
		weights.push_back(weight)
		total += weight

	if total <= 0.0:
		return Utils.get_rand_element(_scaling_stat_hashes)

	var roll: = rand_range(0.0, total)

	for i in weights.size():
		roll -= weights[i]
		if roll < 0.0:
			return _scaling_stat_hashes[i]

	return _scaling_stat_hashes.back()


func get_projectile_stats(stat_hash: int) -> RangedWeaponStats:
	return _variants.get(stat_hash, current_stats)


func on_projectile_shot(projectile: Node2D) -> void :
	if is_instance_valid(projectile) and not projectile.is_connected("hit_something", self, "_on_projectile_hit"):
		var _error = projectile.connect("hit_something", self, "_on_projectile_hit", [projectile])

	.on_projectile_shot(projectile)


func _on_projectile_hit(thing_hit: Node, _damage_dealt: int, projectile: Node2D) -> void :
	if not is_instance_valid(projectile) or not projectile.has_meta(PROJECTILE_STAT_META) or not is_instance_valid(thing_hit):
		return

	var stat_hash: int = projectile.get_meta(PROJECTILE_STAT_META)
	var effect = _stat_effects.get(stat_hash)

	if effect == null:
		return

	if stat_hash == Keys.stat_melee_damage_hash:
		if thing_hit.has_method("add_decaying_speed") and not thing_hit.dead:
			thing_hit.add_decaying_speed( - (thing_hit.current_stats.speed * effect.value / 100.0) as int, true, effect.duration)
	elif stat_hash == Keys.stat_engineering_hash:
		if effect.structure_effect != null and Utils.get_chance_success(effect.value / 100.0):
			_drop_mine(effect.structure_effect, thing_hit.global_position)


func _drop_mine(structure_effect: Resource, pos: Vector2) -> void :
	if not "_entity_spawner_ref" in _parent or _parent._entity_spawner_ref == null or structure_effect.scene == null:
		return

	var request: = SpawnRequest.new(EntityType.STRUCTURE, structure_effect.scene, pos)
	request.data = structure_effect
	_parent._entity_spawner_ref.queues_to_spawn_structures[player_index].push_back(request)
