class_name ConsumableHealingEffect
extends NullEffect


func apply(player_index: int) -> void :
	var consumable_heal_effect = RunData.get_player_effect(Keys.consumable_heal_hash, player_index)
	var total_healing: = max(0, value + consumable_heal_effect) as int
	var heal_percent = RunData.get_player_effect(Keys.consumable_heal_percent_hash, player_index)

	if heal_percent != 0:
		var player_run_data = RunData.players_data[player_index]
		var exact_healing: float = total_healing * max(0.0, 1.0 + heal_percent / 100.0) + player_run_data.consumable_heal_remainder
		total_healing = int(floor(exact_healing + 0.0001))
		player_run_data.consumable_heal_remainder = max(0.0, exact_healing - total_healing)

	if total_healing <= 0:
		return

	var duration: int = RunData.get_player_effect(Keys.consumable_heal_over_time_hash, player_index)
	if duration > 0:
		RunData.emit_signal("heal_over_time_effect", total_healing, duration, player_index)
	else:
		RunData.emit_signal("healing_effect", total_healing, player_index, Keys.empty_hash)
