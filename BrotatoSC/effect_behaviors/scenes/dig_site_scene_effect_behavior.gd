class_name DigSiteSceneEffectBehavior
extends SceneEffectBehavior

export (PackedScene) var dig_site_scene
export (float) var min_distance_between_sites: = 350.0
export (float) var min_distance_from_map_center: = 400.0
export (float) var min_distance_from_edge: = 150.0
export (int) var placement_tries: = 30

var dig_sites: = []


func _ready() -> void :
	if get_dig_site_count() <= 0:
		return

	spawn_dig_sites(Utils.get_scene_node()._dig_sites_container)


func get_dig_site_count() -> int:
	var count: = int(RunData.sum_all_player_effects(Keys.dig_sites_hash))

	for player_index in RunData.get_player_count():
		for periodic_dig_sites in RunData.get_player_effect(Keys.dig_sites_every_x_waves_hash, player_index):
			var period: = int(periodic_dig_sites[1])

			if period > 0 and RunData.current_wave % period == 0:
				count += int(periodic_dig_sites[0])

	return count


func spawn_dig_sites(container: Node) -> void :
	var positions: = []

	for _i in get_dig_site_count():
		var pos: = _find_position(positions)
		positions.append(pos)

		var dig_site = dig_site_scene.instance()
		dig_site.global_position = pos
		container.add_child(dig_site)
		dig_sites.append(dig_site)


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
