extends Pursuer

export (float, 0.1, 1.0) var max_player_speed_multiplier = 0.95


func get_move_speed() -> float:
	return max(0.0, _get_capped_speed() + decaying_bonus_speed) * get_time_factor()


func get_base_speed_value_for_pct_based_decrease() -> int:
	return int(_get_capped_speed())


func _get_capped_speed() -> float:
	var speed: float = current_stats.speed + bonus_speed
	var reference_speed: = _get_reference_player_speed()

	if reference_speed < 0.0:
		return speed

	return min(speed, reference_speed * max_player_speed_multiplier)


func _get_reference_player_speed() -> float:
	if is_instance_valid(current_target) and current_target is Player and not current_target.dead:
		return current_target.get_move_speed()

	var max_player_speed: = - 1.0

	for player in players_ref:
		if is_instance_valid(player) and not player.dead:
			max_player_speed = max(max_player_speed, player.get_move_speed())

	return max_player_speed
