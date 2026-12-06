class_name GPESpawner
extends Node

export (PackedScene) var acid_puddle: PackedScene
export (PackedScene) var petrol_puddle: PackedScene
export (PackedScene) var fire_puddle: PackedScene
export (PackedScene) var hole: PackedScene
export (Array, PackedScene) var holes_scene
export (Array, PackedScene) var holes_old_scene
export (Array, PackedScene) var holes_explorer_scene



export (int) var max_acid_puddles: = 40
export (int) var max_petrol_puddles: = 40
export (int) var max_fire_puddles: = 40


var _active_puddles: = {}

var _main
var _gpe_container
const NORMAL_ACID_SCALE = Vector2(2, 2)
const SMALL_ACID_SCALE = Vector2(1, 1)
const NORMAL_PETROL_SCALE = Vector2(3, 3)
const SMALL_PETROL_SCALE = Vector2(1.5, 1.5)
const FIRE_PUDDLE_SCALE = Vector2(0.8, 0.8)
const FIRE_PUDDLE_LIFETIME = 2.0

func init() -> void :
	_main = Utils.get_scene_node()
	_gpe_container = _main._gpe_container



func _get_pooled_puddle(scene: PackedScene, max_count: int, container: Node) -> Node2D:
	var pool_id: int = scene.get_instance_id()
	var active: = _get_active_puddles(pool_id)

	if active.size() >= max_count:
		var evicted = _get_puddle_closest_to_timeout(active)
		if evicted == null:
			
			return null
		evicted.despawn()
		active.erase(evicted)

	var puddle = _main.get_node_from_pool(pool_id, container)

	if puddle == null:
		puddle = scene.instance()
		puddle.set_meta("pool_id", pool_id)
		container.add_child(puddle)

	active.push_back(puddle)
	_active_puddles[pool_id] = active
	return puddle




func _get_active_puddles(pool_id: int) -> Array:
	var active: = []
	for puddle in _active_puddles.get(pool_id, []):
		if is_instance_valid(puddle) and puddle.is_active():
			active.push_back(puddle)
	return active


func _get_puddle_closest_to_timeout(puddles: Array) -> Node2D:
	var closest = null
	var shortest_lifetime: = INF

	for puddle in puddles:
		var remaining: float = puddle.get_remaining_lifetime()
		if remaining < shortest_lifetime:
			shortest_lifetime = remaining
			closest = puddle

	return closest


func get_new_acid_puddle_at_pos(pos: Vector2, no_lifeTime: bool, small_acid: bool) -> Node2D:
	var acid_puddle_instance = _get_pooled_puddle(acid_puddle, max_acid_puddles, _gpe_container)
	if acid_puddle_instance == null:
		return null

	acid_puddle_instance.global_position = pos

	if no_lifeTime:
		acid_puddle_instance.lifetime = - 1
	if small_acid:
		acid_puddle_instance.init(SMALL_ACID_SCALE)
	else:
		acid_puddle_instance.init(NORMAL_ACID_SCALE)
	return acid_puddle_instance

func get_new_petrol_puddle_at_pos(pos: Vector2, no_lifeTime: bool, small_petrol: bool) -> Node2D:
	var petrol_puddle_instance = _get_pooled_puddle(petrol_puddle, max_petrol_puddles, _gpe_container)
	if petrol_puddle_instance == null:
		return null

	petrol_puddle_instance.global_position = pos
	if no_lifeTime:
		petrol_puddle_instance.lifetime = - 1
	if small_petrol:
		petrol_puddle_instance.init(SMALL_PETROL_SCALE)
	else:
		petrol_puddle_instance.init(NORMAL_PETROL_SCALE)
	return petrol_puddle_instance

func get_new_fire_puddle_at_pos(pos: Vector2, burning_data: BurningData, size: Vector2 = FIRE_PUDDLE_SCALE, puddle_lifetime: float = FIRE_PUDDLE_LIFETIME, player_index: = - 1) -> Node2D:
	var fire_puddle_instance = _get_pooled_puddle(fire_puddle, max_fire_puddles, _main._fire_puddles_container)
	if fire_puddle_instance == null:
		return null

	fire_puddle_instance.global_position = pos
	fire_puddle_instance.lifetime = puddle_lifetime
	fire_puddle_instance.init(burning_data, size, player_index)
	ChallengeService.try_complete_challenge(ChallengeService.chal_floor_is_lava_hash, _active_puddles.get(fire_puddle.get_instance_id(), []).size())
	return fire_puddle_instance


func spawn_holes() -> Array:
	var result = []
	for i in range(10):
		var valid_pos = false
		var pos
		var radius
		while not valid_pos:
			pos = ZoneService.get_rand_pos()
			var temp_hole = hole.instance()
			radius = temp_hole.get_node("CollisionShape2D").shape.radius * 1.3
			temp_hole.queue_free()
			valid_pos = true
			for existing in result:
				var min_dist = radius + existing.radius
				if pos.distance_squared_to(existing.center) < min_dist * min_dist:
					valid_pos = false
					break

		var hole_instance = hole.instance()
		hole_instance.global_position = pos
		result.append({
			"center": pos, 
			"radius": radius
		})
		_gpe_container.add_child(hole_instance)

	return result
func spawn_holes_full_scene() -> void :
	var result = []
	var pos = Vector2.ONE
	var map_size = RunData.sum_all_player_effects(Keys.map_size_hash)
	var hole_instance
	if map_size == 33:
		hole_instance = holes_explorer_scene.pick_random().instance()
	elif map_size != 0:
		hole_instance = holes_old_scene.pick_random().instance()
	else:
		hole_instance = holes_scene.pick_random().instance()
	hole_instance.global_position = pos
	_gpe_container.add_child(hole_instance)
func spawn_single_hole_at_position(position: Vector2) -> void :
	var hole_instance = hole.instance()
	hole_instance.global_position = position
	_gpe_container.add_child(hole_instance)

