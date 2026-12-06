class_name EvolutionSceneEffectBehavior
extends SceneEffectBehavior

export (int) var hp_boost_meca = 50
export (int) var hp_boost_per_evolution_meca = 2
export (int) var damage_boost_meca_min = 25
export (int) var damage_boost_meca_max = 50
export (int) var speed_boost_meca_min = 5
export (int) var speed_boost_meca_max = 25

export (int) var hp_boost_mutant = 25
export (float) var hp_boost_per_evolution_mutant = 2.4
export (int) var damage_boost_mutant_min = 15
export (int) var damage_boost_mutant_max = 80
export (int) var speed_boost_mutant_min = 5
export (int) var speed_boost_mutant_max = 25

export (Resource) var mutant_enemy_effect_behavior_data
export (Resource) var meca_enemy_effect_behavior_data

const THRESHOLD_BOSS_EVOLUTION: int = 30
const MAX_EVOLUTION_HP_BOOST: int = 300
const MAX_EVOLUTION_FOR_BOOST: float = 100.0
const MAX_EVOLUTION_FOR_MUTANT_DAMAGE_BOOST: float = 150.0

var _loot_alien_stats: = []


func _ready() -> void :
	var _err = _entity_spawner_ref.connect("enemy_respawned", self, "_on_EntitySpawner_enemy_respawned")
	for group_data in _wave_manager.current_zone_data.loot_alien_groups:
		for unit_data in group_data.wave_units_data:
			_loot_alien_stats.append(_get_unit_data_stats(unit_data))


func _evolution_enemy(enemy: Enemy, is_meca: bool, magnitude: float) -> void :
	if not is_instance_valid(enemy) or enemy.dead:
		return

	var boost_args: BoostArgs
	var behavior_data: Resource

	if is_meca:
		boost_args = _get_meca_boost_args(magnitude)
		behavior_data = meca_enemy_effect_behavior_data
	else:
		boost_args = _get_mutant_boost_args(magnitude)
		behavior_data = mutant_enemy_effect_behavior_data

	enemy.boost(boost_args)
	enemy.can_be_boosted = false
	enemy._is_meca = is_meca
	enemy._is_mutant = not is_meca

	enemy.effect_behaviors.add_child(behavior_data.scene.instance().init(enemy))
	enemy._attack_behavior.reset()



func _get_meca_boost_args(magnitude: float) -> BoostArgs:
	var boost_args: = BoostArgs.new()
	boost_args.show_outline = false
	boost_args.hp_boost = hp_boost_meca + int(min(magnitude, MAX_EVOLUTION_HP_BOOST)) * hp_boost_per_evolution_meca
	boost_args.damage_boost = _scaled_boost(damage_boost_meca_min, damage_boost_meca_max, magnitude)
	boost_args.speed_boost = _scaled_boost(speed_boost_meca_min, speed_boost_meca_max, magnitude)

	return boost_args


func _get_mutant_boost_args(magnitude: float) -> BoostArgs:
	var boost_args: = BoostArgs.new()
	boost_args.show_outline = false
	boost_args.hp_boost = hp_boost_mutant + int(round(min(magnitude, MAX_EVOLUTION_HP_BOOST) * hp_boost_per_evolution_mutant))
	boost_args.damage_boost = _linear_boost(damage_boost_mutant_min, damage_boost_mutant_max, magnitude)
	boost_args.speed_boost = _scaled_boost(speed_boost_mutant_min, speed_boost_mutant_max, magnitude)

	return boost_args


func _scaled_boost(min_value: int, max_value: int, magnitude: float) -> int:
	var depth: float = clamp(abs(magnitude), 1.0, MAX_EVOLUTION_FOR_BOOST)
	var progress: float = sqrt((depth - 1.0) / (MAX_EVOLUTION_FOR_BOOST - 1.0))

	return int(round(min_value + (max_value - min_value) * progress))


func _linear_boost(min_value: int, max_value: int, magnitude: float) -> int:
	var depth: float = clamp(abs(magnitude), 1.0, MAX_EVOLUTION_FOR_MUTANT_DAMAGE_BOOST)
	var progress: float = (depth - 1.0) / (MAX_EVOLUTION_FOR_MUTANT_DAMAGE_BOOST - 1.0)

	return int(round(min_value + (max_value - min_value) * progress))


func _get_unit_data_stats(unit_data: WaveUnitData) -> Stats:
	var scene: = unit_data.unit_scene
	var scene_state: = scene.get_state()
	var node_idx: = 0
	var property_count: = scene_state.get_node_property_count(node_idx)
	for property_idx in property_count:
		if scene_state.get_node_property_name(node_idx, property_idx) == "stats":
			return scene_state.get_node_property_value(node_idx, property_idx)
	push_error("unit data %s is missing stats" % unit_data)
	return null


func _on_EntitySpawner_enemy_respawned(enemy: Enemy) -> void :
	if not ProgressData.is_evolution_active() or enemy.stats in _loot_alien_stats:
		return

	var team: = TeamEvolution.new()
	if enemy is BrachiosaurusFoot:
		if enemy.dino_mom._is_meca:
			_evolution_enemy(enemy, true, team.magnitude_for(true))
		elif enemy.dino_mom._is_mutant:
			_evolution_enemy(enemy, false, team.magnitude_for(false))
		return
	if enemy is Boss and not enemy.is_elite:
		var nb_players: int = RunData.get_player_count()
		var evolution: float = 0.0
		for player_index in nb_players:
			evolution += RunData.get_player_effect(Keys.stat_evolution_hash, player_index)
		var is_meca: bool = team.draw_is_meca()
		if evolution > THRESHOLD_BOSS_EVOLUTION or evolution < THRESHOLD_BOSS_EVOLUTION * - 1:
			_evolution_enemy(enemy, is_meca, team.magnitude_for(is_meca))
			return
		if Utils.get_chance_success(team.chance):
			_evolution_enemy(enemy, is_meca, team.magnitude_for(is_meca))
		return
	if enemy is Boss and enemy.is_elite and ZoneService.has_evolved_elites(RunData.current_zone):
		if enemy._is_meca:
			_evolution_enemy(enemy, true, team.magnitude_for(true))
		elif enemy._is_mutant:
			_evolution_enemy(enemy, false, team.magnitude_for(false))
		return

	if enemy._is_meca or enemy._is_mutant:
		var inherited_is_meca: bool = enemy._is_meca
		_evolution_enemy(enemy, inherited_is_meca, team.magnitude_for(inherited_is_meca))
		return

	if not team.has_any_camp():
		return

	if Utils.get_chance_success(team.chance):
		var is_meca: bool = team.draw_is_meca()
		_evolution_enemy(enemy, is_meca, team.magnitude_for(is_meca))
