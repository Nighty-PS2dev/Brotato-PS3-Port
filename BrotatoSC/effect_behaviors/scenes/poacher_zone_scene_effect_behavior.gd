class_name PoacherZoneSceneEffectBehavior
extends SceneEffectBehavior

export (PackedScene) var poacher_zone_scene
export (PackedScene) var poacher_mark
export (float) var min_distance_between_sites: = 350.0
export (float) var min_distance_from_map_center: = 1.0
export (float) var min_distance_from_edge: = 350.0
export (int) var placement_tries: = 30

var poacher_zones: = []


func _ready() -> void :
	if get_poacher_zone_count() <= 0:
		return

	spawn_poacher_zone(Utils.get_scene_node()._gpe_container)
	var _error = RunData.connect("poacher_bonus_gained", self, "_on_poacher_bonus_gained")
	_error = RunData.connect("poacher_enemy_killed_in_zone", self, "_on_poacher_enemy_killed_in_zone")


func _exit_tree() -> void :
	if RunData.is_connected("poacher_bonus_gained", self, "_on_poacher_bonus_gained"):
		RunData.disconnect("poacher_bonus_gained", self, "_on_poacher_bonus_gained")
	if RunData.is_connected("poacher_enemy_killed_in_zone", self, "_on_poacher_enemy_killed_in_zone"):
		RunData.disconnect("poacher_enemy_killed_in_zone", self, "_on_poacher_enemy_killed_in_zone")


func get_poacher_zone_count() -> int:
	var count: = 0

	for player_index in RunData.get_player_count():
		count += _get_player_zone_count(player_index)

	return count


func _get_player_zone_count(player_index: int) -> int:
	return RunData.get_player_effect(Keys.gain_stat_for_killed_enemies_in_zone_hash, player_index).size()


func spawn_poacher_zone(container: Node) -> void :
	var positions: = []

	for player_index in RunData.get_player_count():
		for _i in _get_player_zone_count(player_index):
			var pos: = _find_position(positions)
			positions.append(pos)

			var poacher_zone = poacher_zone_scene.instance()
			poacher_zone.global_position = pos
			container.add_child(poacher_zone)
			poacher_zone.set_owner_player(player_index)
			poacher_zones.append(poacher_zone)


func _on_poacher_bonus_gained(player_index: int, kill_position: Vector2) -> void :
	var zone_to_move = null
	var closest_distance: = INF

	for zone in poacher_zones:
		if not is_instance_valid(zone) or zone.player_index != player_index:
			continue

		var distance: float = zone.global_position.distance_squared_to(kill_position)

		if distance < closest_distance:
			closest_distance = distance
			zone_to_move = zone

	if zone_to_move == null:
		return

	var positions_to_avoid: = []

	for zone in poacher_zones:
		if is_instance_valid(zone):
			positions_to_avoid.append(zone.global_position)

	zone_to_move.relocate(_find_position(positions_to_avoid))


func _on_poacher_enemy_killed_in_zone(player_index: int, kill_position: Vector2) -> void :
	var instance_mark: Node2D = poacher_mark.instance()
	instance_mark.global_position = kill_position
	Utils.get_scene_node()._gpe_container.add_child(instance_mark)

	var closest_distance: = INF
	var zone_to_move = null
	for zone in poacher_zones:
		if not is_instance_valid(zone) or zone.player_index != player_index:
			continue

		zone._on_poacher_enemy_killed_in_zone(player_index, kill_position)


func _find_position(existing_positions: Array) -> Vector2:
	var best_pos: Vector2 = _get_rand_pos_away_from_edge()
	var best_score: = _get_placement_score(best_pos, existing_positions)

	for _i in placement_tries:
		if best_score >= 1.0:
			break

		var candidate: Vector2 = _get_rand_pos_away_from_edge()
		var score: = _get_placement_score(candidate, existing_positions)

		if score > best_score:
			best_pos = candidate
			best_score = score

	return best_pos


func _get_rand_pos_away_from_edge() -> Vector2:
	var pos: Vector2 = ZoneService.get_rand_pos()
	var rect: Rect2 = ZoneService.current_zone_rect.grow( - min_distance_from_edge)

	return Vector2(clamp(pos.x, rect.position.x, rect.end.x), clamp(pos.y, rect.position.y, rect.end.y))


func _get_placement_score(pos: Vector2, existing_positions: Array) -> float:
	var score: float = pos.distance_to(ZoneService.get_map_center()) / min_distance_from_map_center

	for other in existing_positions:
		score = min(score, pos.distance_to(other) / min_distance_between_sites)

	return score
