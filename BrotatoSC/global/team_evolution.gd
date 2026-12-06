class_name TeamEvolution
extends Reference











const ELITE_CHANCE_MULTIPLIER: = 4.0

var chance: = 0.0
var elite_chance: = 0.0

var meca_weight: = 0.0
var mutant_weight: = 0.0

var meca_magnitude: = 0.0
var mutant_magnitude: = 0.0


func _init() -> void :
	var nb_players: int = RunData.get_player_count()

	if nb_players <= 0:
		return

	var meca_count: = 0
	var mutant_count: = 0

	for player_index in nb_players:
		var evolution: float = RunData.get_player_effect(Keys.stat_evolution_hash, player_index)
		var chance_stat: float = RunData.get_player_effect(Keys.enemy_evolution_chance_hash, player_index)

		
		var weighted: float = abs(evolution * (1.0 + chance_stat / 100.0))
		var endless_bonus: float = 1.0 + RunData.get_endless_factor() / 2.0

		var player_chance: float = Utils.get_evolution_factor(weighted) / 100.0 / 2.0 * endless_bonus
		chance += min(1.0, player_chance)
		elite_chance += min(1.0, player_chance * ELITE_CHANCE_MULTIPLIER)

		if RunData.is_dual_evolution(player_index) and evolution != 0:
			meca_weight += abs(evolution)
			meca_magnitude += abs(evolution)
			meca_count += 1
			mutant_weight += abs(evolution)
			mutant_magnitude += abs(evolution)
			mutant_count += 1
		elif evolution > 0:
			meca_weight += evolution
			meca_magnitude += evolution
			meca_count += 1
		elif evolution < 0:
			mutant_weight += - evolution
			mutant_magnitude += - evolution
			mutant_count += 1

	chance /= nb_players
	elite_chance /= nb_players

	if meca_count > 0:
		meca_magnitude /= meca_count
	if mutant_count > 0:
		mutant_magnitude /= mutant_count


func has_any_camp() -> bool:
	return meca_weight + mutant_weight > 0.0




func draw_is_meca() -> bool:
	var total: = meca_weight + mutant_weight

	if total <= 0.0:
		return false

	return randf() * total < meca_weight


func magnitude_for(is_meca: bool) -> float:
	return meca_magnitude if is_meca else mutant_magnitude
