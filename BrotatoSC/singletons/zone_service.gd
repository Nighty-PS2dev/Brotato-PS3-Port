extends Node

const DIST_TO_EDGE_MAX_FACTOR: float = 0.2

enum anchor_preset{NO_ANCHOR, TOP_LEFT, TOP_CENTER, TOP_RIGHT, CENTER_LEFT, CENTER, CENTER_RIGHT, BOTTOM_LEFT, BOTTOM_CENTER, BOTTOM_RIGHT}

export (Array, Resource) var zones = null
export (Array, Resource) var bosses
export (Array, Resource) var endless_groups
export (Array, Resource) var endless_unit_groups
export (Array, Resource) var extra_enemy_scenes
export (Array, PackedScene) var bullets_hell

var current_zone: ZoneData
var current_zone_min_position: Vector2 = Vector2.ZERO
var current_zone_max_position: Vector2 = Vector2.ZERO
var current_zone_rect: Rect2
var current_zone_max_camera_rect: Rect2


var forbidden_circles: Array = []
var _valid_cells: PoolVector2Array = PoolVector2Array()
var _valid_cells_cumulative_weights: PoolRealArray = PoolRealArray()
var _valid_cells_dirty: bool = true
var _total_weight: float = 0.0
const SAMPLING_CELL_SIZE: float = 64.0
const MAX_CELL_TRIES: int = 10
export (int) var time_shifter_max_swap_distance: = 3
export (int) var time_shifter_swap_count: = 4

func get_zone_data(id: int) -> Resource:
	for zone in zones:
		if zone.my_id == id:
			return zone
	printerr("id " + str(id) + " is missing in zones")
	return zones[0]


func set_current_zone(p_current_zone: ZoneData) -> void :
	current_zone = p_current_zone
	current_zone_max_position = Vector2(current_zone.width * Utils.TILE_SIZE, current_zone.height * Utils.TILE_SIZE)
	var position: = current_zone_min_position
	var size: = current_zone_max_position - current_zone_min_position
	current_zone_rect = Rect2(position, size)
	forbidden_circles.clear()
	_valid_cells_dirty = true


func set_forbidden_circles(circles: Array) -> void :
	forbidden_circles.push_back(circles[0])
	_valid_cells_dirty = true


func _ensure_valid_cells() -> void :
	if _valid_cells_dirty:
		_rebuild_valid_cells()


func _rebuild_valid_cells() -> void :
	_valid_cells_dirty = false
	_valid_cells = PoolVector2Array()
	_valid_cells_cumulative_weights = PoolRealArray()
	_total_weight = 0.0

	var min_x = current_zone_min_position.x
	var max_x = current_zone_max_position.x
	var min_y = current_zone_min_position.y
	var max_y = current_zone_max_position.y

	var x = min_x
	while x < max_x:
		var y = min_y
		while y < max_y:
			var cell_center = Vector2(x + SAMPLING_CELL_SIZE * 0.5, y + SAMPLING_CELL_SIZE * 0.5)
			if not is_in_forbidden_zone(cell_center):
				_valid_cells.append(Vector2(x, y))
				_total_weight += 1.0
				_valid_cells_cumulative_weights.append(_total_weight)
			y += SAMPLING_CELL_SIZE
		x += SAMPLING_CELL_SIZE


func is_in_forbidden_zone(pos: Vector2) -> bool:
	for c in forbidden_circles:
		var dist = pos.distance_squared_to(c.center)
		if dist <= c.radius_sq:
			return true
	return false

func init_time_shifter_wave_mapping() -> void :
	var mapping: = {}
	var wave_count: int = get_zone_data(RunData.current_zone).waves_data.size()

	for i in range(1, wave_count + 1):
		mapping[i] = i

	var available_waves: = []

	for i in range(2, min(wave_count, RunData.nb_of_waves)):
		available_waves.append(i)

	var nb_swaps: = 0

	while nb_swaps < time_shifter_swap_count and available_waves.size() >= 2:
		var wave_a: int = Utils.get_rand_element(available_waves)
		available_waves.erase(wave_a)

		var candidates: = []

		for wave in available_waves:
			if abs(wave - wave_a) <= time_shifter_max_swap_distance:
				candidates.append(wave)

		if candidates.empty():
			continue

		var wave_b: int = Utils.get_rand_element(candidates)
		available_waves.erase(wave_b)

		mapping[wave_a] = wave_b
		mapping[wave_b] = wave_a
		nb_swaps += 1

	RunData.time_shifter_wave_mapping = mapping

func get_wave_data(my_id: int, index: int) -> Resource:
	var zone = get_zone_data(my_id).duplicate()
	var wave = 0

	if RunData.get_players_effect_bool(Keys.effect_mixing_up_wave_hash):
		if RunData.time_shifter_wave_mapping.empty():
			init_time_shifter_wave_mapping()

		index = RunData.time_shifter_wave_mapping.get(index, index)

	if index > zone.waves_data.size():

		if not current_zone:
			current_zone = get_zone_data(RunData.current_zone)

		var wave_index = (index - 1) % zone.waves_data.size()

		if wave_index < 10:
			wave_index += 10

		wave = zone.waves_data[wave_index].duplicate()
		wave.max_enemies *= 1.25 + (wave_index * 0.01)
		wave.wave_duration = 60

		var nb = int((index / 10.0) * 2)
		var endless_enemy = current_zone.endless_enemy_scenes
		if (RunData.current_difficulty > 5):
			endless_enemy = current_zone.endless_nightmare_enemy_scenes
		var additional_groups = get_additional_groups(nb, 60, nb / 5.0, endless_enemy)

		wave.groups_data.append_array(additional_groups)

	else:
		wave = zone.waves_data[index - 1].duplicate()

	for player_index in RunData.get_player_count():
		if RunData.get_player_effect_bool(Keys.upgraded_baits_hash, player_index):
			var nb_baits = RunData.get_nb_item(Keys.item_bait_hash, player_index)
			if nb_baits > 0:
				var nb_additional_groups: = max(1, (nb_baits / 10.0) as int) as int
				var wave_duration: = 60
				var bonus_enemies_per_group: = max(0, (nb_baits / 15.0) as int) as int
				var min_spawn_timing: = 15
				var additional_groups = get_additional_groups(nb_additional_groups, wave_duration, bonus_enemies_per_group, extra_enemy_scenes, min_spawn_timing)
				wave.groups_data.append_array(additional_groups)

	return wave


func get_additional_groups(nb_additional_groups: int, wave_duration: int = 60, bonus_enemies_per_group: int = 1, enemy_scenes: Array = current_zone.endless_enemy_scenes, min_spawn_timing: int = 0) -> Array:
	var groups = []

	for i in nb_additional_groups:
		var group_to_add = Utils.get_rand_element(endless_groups).duplicate()

		group_to_add.spawn_timing = max(min_spawn_timing, ((i * ((wave_duration - 10.0) / nb_additional_groups)) + 1.0)) as int

		var spawn_edge_of_map_rand = randf()
		var area_rand = randf()

		group_to_add.spawn_edge_of_map = spawn_edge_of_map_rand > 0.5
		group_to_add.area = - 1 if area_rand > 0.5 else int(rand_range(200, 300))
		group_to_add.repeating_interval = int(round(rand_range(6, 8)))

		var unit_group = Utils.get_rand_element(endless_unit_groups).duplicate()

		unit_group.unit_scene = Utils.get_rand_element(enemy_scenes)
		unit_group.min_number = int(1 + bonus_enemies_per_group)
		unit_group.max_number = int(round(rand_range(unit_group.min_number, unit_group.min_number + 1)) + bonus_enemies_per_group)

		group_to_add.wave_units_data.push_back(unit_group)
		groups.push_back(group_to_add)


	return groups

func get_rand_pos(edge: int = Utils.EDGE_MAP_DIST) -> Vector2:
	_ensure_valid_cells()

	if _valid_cells.size() == 0:
		return get_map_center()

	var bounds: = get_zone_rect_away_from_edges(edge)

	for _i in MAX_CELL_TRIES:
		var cell_origin: Vector2 = _valid_cells[randi() % _valid_cells.size()]
		var cell: = Rect2(cell_origin, Vector2(SAMPLING_CELL_SIZE, SAMPLING_CELL_SIZE)).clip(bounds)

		if cell.size.x <= 0.0 or cell.size.y <= 0.0:
			continue

		if randf() * SAMPLING_CELL_SIZE * SAMPLING_CELL_SIZE > cell.size.x * cell.size.y:
			continue

		return _resample_in_cell(cell, 3)

	return push_out_of_forbidden(Vector2(
		rand_range(bounds.position.x, bounds.end.x), 
		rand_range(bounds.position.y, bounds.end.y)
	))


func get_zone_rect_away_from_edges(edge: int) -> Rect2:
	var d: = _limit_dist_to_edge(edge) as float
	return Rect2(
		current_zone_min_position + Vector2(d, d), 
		(current_zone_max_position - current_zone_min_position) - Vector2(d, d) * 2.0
	)


func _resample_in_cell(cell: Rect2, max_tries: int) -> Vector2:
	for i in max_tries:
		var pos = Vector2(
			cell.position.x + randf() * cell.size.x, 
			cell.position.y + randf() * cell.size.y
		)
		if not is_in_forbidden_zone(pos):
			return pos
	return cell.position + cell.size * 0.5

func get_rand_pos_in_area_around_center(area: int) -> Vector2:
	var pos = get_map_center()
	return get_rand_pos_in_area(pos, area)


func get_map_center() -> Vector2:
	return Vector2(current_zone_max_position.x / 2.0, current_zone_max_position.y / 2.0)

func get_map_opposite_direction(base_pos: Vector2, max_Y_diff: float) -> Vector2:
	var target_pos = base_pos
	var rand_Y = rand_range(base_pos.y - current_zone_max_position.y / 2 / max_Y_diff, base_pos.y + current_zone_max_position.y / 2 / max_Y_diff)
	target_pos.y = rand_Y
	if base_pos.x < current_zone_max_position.x / 2.0:
		target_pos.x = base_pos.x + current_zone_max_position.x
	else:
		target_pos.x = base_pos.x - current_zone_max_position.x
	return target_pos

func get_rand_pos_in_area(base_pos: Vector2, area: float, edge: int = Utils.EDGE_MAP_DIST) -> Vector2:
	edge = _limit_dist_to_edge(edge)
	var min_x = current_zone_min_position.x + edge + area / 2
	var max_x = current_zone_max_position.x - edge - area / 2
	var min_y = current_zone_min_position.y + edge + area / 2
	var max_y = current_zone_max_position.y - edge - area / 2
	var pos = Vector2(clamp(base_pos.x, min_x, max_x), clamp(base_pos.y, min_y, max_y))

	
	for i in 5:
		var candidate = Vector2(
			rand_range(pos.x - area / 2, pos.x + area / 2), 
			rand_range(pos.y - area / 2, pos.y + area / 2)
		)
		if not is_in_forbidden_zone(candidate):
			return candidate

	
	return push_out_of_forbidden(pos)


func push_out_of_forbidden(pos: Vector2) -> Vector2:
	for c in forbidden_circles:
		var diff = pos - c.center
		var dist_sq = diff.length_squared()
		if dist_sq <= c.radius_sq:
			if dist_sq < 0.001:
				diff = Vector2(1, 0)
				dist_sq = 1.0
			pos = c.center + diff.normalized() * (c.radius + 8.0)
	return pos


func _limit_dist_to_edge(edge: int) -> int:
	var smaller_side: = min(current_zone_rect.size.x, current_zone_rect.size.y)
	if edge / smaller_side > DIST_TO_EDGE_MAX_FACTOR:
		return int(smaller_side * DIST_TO_EDGE_MAX_FACTOR)
	return edge


func get_current_zone_rect() -> Rect2:
	return current_zone_rect


func get_anchor_position(anchor: int) -> Vector2:
	var pos: Vector2 = Vector2(0, 0)
	match anchor:
		anchor_preset.TOP_LEFT:
			pos = Vector2(0, 0)
		anchor_preset.TOP_CENTER:
			pos = Vector2(current_zone_max_position.x / 2.0, 0)
		anchor_preset.TOP_RIGHT:
			pos = Vector2(current_zone_max_position.x, 0)
		anchor_preset.CENTER_LEFT:
			pos = Vector2(0, current_zone_max_position.y / 2.0)
		anchor_preset.CENTER:
			pos = Vector2(current_zone_max_position.x / 2.0, current_zone_max_position.y / 2.0)
		anchor_preset.CENTER_RIGHT:
			pos = Vector2(current_zone_max_position.x, current_zone_max_position.y / 2.0)
		anchor_preset.BOTTOM_LEFT:
			pos = Vector2(0, current_zone_max_position.y)
		anchor_preset.BOTTOM_CENTER:
			pos = Vector2(current_zone_max_position.x / 2.0, current_zone_max_position.y)
		anchor_preset.BOTTOM_RIGHT:
			pos = Vector2(current_zone_max_position.x, current_zone_max_position.y)
	return pos


func reset() -> void :
	forbidden_circles.clear()
	current_zone_min_position = Vector2.ZERO
	current_zone_max_position = Vector2.ZERO

func get_elites_from_zone(zone_id: int) -> Array:
	var zone_data = get_zone_data(zone_id)

	return zone_data.elites + zone_data.meca_elites + zone_data.mutant_elites


func has_evolved_elites(zone_id: int) -> bool:
	var zone_data = get_zone_data(zone_id)

	return not zone_data.meca_elites.empty() or not zone_data.mutant_elites.empty()


func get_elite_camp_from_id(zone_id: int, elite_id_hash: int) -> int:
	if elite_id_hash == Keys.empty_hash:
		return EliteCamp.NEUTRAL

	for camp in [EliteCamp.MECA, EliteCamp.MUTANT]:
		for elite in get_elites_by_camp(zone_id, camp):
			if Keys.generate_hash(elite.my_id) == elite_id_hash:
				return camp

	return EliteCamp.NEUTRAL


func get_elites_by_camp(zone_id: int, camp: int) -> Array:
	var zone_data = get_zone_data(zone_id)

	match camp:
		EliteCamp.MECA:
			return zone_data.meca_elites.duplicate()
		EliteCamp.MUTANT:
			return zone_data.mutant_elites.duplicate()

	return zone_data.elites.duplicate()


func get_bosses_from_zone(zone_id: int) -> Array:
	var possible_bosses = []
	var zone_data = get_zone_data(zone_id)

	return zone_data.bosses.duplicate()
