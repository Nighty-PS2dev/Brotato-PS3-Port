class_name LootwormTargetBehavior
extends TargetBehavior

signal target_found()
signal target_player()

var _main: Main = null
var _entity_spawner: EntitySpawner = null

func init(parent: Node) -> Node:
	.init(parent)

	if _main == null or _entity_spawner == null:
		_entity_spawner = parent._entity_spawner_ref
		_main = parent._entity_spawner_ref._main
		var error = _main.connect("gold_spawned", self, "on_gold_spawned")
		error = _entity_spawner.connect("neutral_respawned", self, "on_neutral_spawned")

	return self

func update_target():
	var neutral_list = _entity_spawner.neutrals

	if _parent.current_target != null:
		if _parent.current_target is Gold and _parent.current_target.is_connected("picked_up", self, "on_gold_picked_up_by_player"):
			_parent.current_target.disconnect("picked_up", self, "on_gold_picked_up_by_player")
		elif _parent.current_target is Neutral and _parent.current_target.is_connected("died", self, "on_dead_tree"):
			_parent.current_target.disconnect("died", self, "on_dead_tree")
	_parent.current_target = null

	var claimed_targets: = _get_targets_of_other_lootworms()
	var alive_trees: = []

	for tree in neutral_list:
		if not tree.dead:
			alive_trees.append(tree)

	_parent.current_target = _get_nearest_target(alive_trees, claimed_targets)

	if _parent.current_target != null and not _parent.current_target.is_connected("died", self, "on_dead_tree"):
		var _error = _parent.current_target.connect("died", self, "on_dead_tree")
		emit_signal("target_found", self)
		return

	var available_golds: = []

	for gold in _main._active_golds:
		if not gold.already_picked_up:
			available_golds.append(gold)

	_parent.current_target = _get_nearest_target(available_golds, claimed_targets)

	
	if _parent.current_target != null:
		var _error = _parent.current_target.connect("picked_up", self, "on_gold_picked_up_by_player")
		emit_signal("target_found", self)
	else:
		_parent.current_target = self

func _get_targets_of_other_lootworms() -> Array:
	var targets: = []

	for pet in _entity_spawner.pets:
		if not is_instance_valid(pet) or pet == _parent or pet.get_script() != _parent.get_script():
			continue
		if pet.current_target != null and is_instance_valid(pet.current_target):
			targets.append(pet.current_target)

	return targets


func _get_nearest_target(candidates: Array, claimed_targets: Array) -> Node2D:
	var nearest: Node2D = null
	var nearest_claimed: Node2D = null
	var min_dist_squared: float = Utils.LARGE_NUMBER
	var min_claimed_dist_squared: float = Utils.LARGE_NUMBER

	for candidate in candidates:
		var dist_squared: = global_position.distance_squared_to(candidate.global_position)

		if claimed_targets.has(candidate):
			if dist_squared < min_claimed_dist_squared:
				min_claimed_dist_squared = dist_squared
				nearest_claimed = candidate
		elif dist_squared < min_dist_squared:
			min_dist_squared = dist_squared
			nearest = candidate

	return nearest if nearest != null else nearest_claimed


func on_dead_tree(entity: Entity, _die_args: Entity.DieArgs) -> void :
	_parent.current_target.disconnect("died", self, "on_dead_tree")
	_parent.current_target = null

func on_gold_picked_up_by_player(gold: Node, player_index: int) -> void :
	gold.disconnect("picked_up", self, "on_gold_picked_up_by_player")
	_parent.current_target = null

func on_gold_spawned():
	if _parent.current_target != null:
		if _parent.current_target is Gold and _parent.current_target.is_connected("picked_up", self, "on_gold_picked_up_by_player"):
			_parent.current_target.disconnect("picked_up", self, "on_gold_picked_up_by_player")
		elif _parent.current_target is Neutral and _parent.current_target.is_connected("died", self, "on_dead_tree"):
			_parent.current_target.disconnect("died", self, "on_dead_tree")
	_parent.current_target = null

func on_neutral_spawned(entity: Entity):
	if _parent.current_target != null:
		if _parent.current_target is Gold:
			_parent.current_target.disconnect("picked_up", self, "on_gold_picked_up_by_player")
		elif _parent.current_target is Neutral:
			_parent.current_target.disconnect("died", self, "on_dead_tree")
	_parent.current_target = null
