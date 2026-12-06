class_name ClosestNonDebuffedEnemyTargetBehavior
extends TargetBehavior

signal target_found()
signal target_player()

export (bool) var target_player_if_no_target: = false
export (String) var pet_id: = ""
export (String) var debuff_source_id: = ""

var _targets_in_range: = []
var _pet_id_hash: int = 0
var _debuff_source_id_hash: int = 0

func init(parent: Node) -> Node:
	.init(parent)

	_pet_id_hash = pet_id.hash()
	_debuff_source_id_hash = Keys.generate_hash(debuff_source_id)
	return self



func should_update_target() -> bool:
	if not is_instance_valid(_parent.current_target) or _parent.current_target.dead:
		return true

	if _is_debuffed(_parent.current_target):
		for target in _targets_in_range:
			if not target.dead and not _is_debuffed(target):
				return true

	return false

func update_target():
	var min_dist_squared: int = Utils.LARGE_NUMBER
	var debuffed_min_dist_squared: int = Utils.LARGE_NUMBER

	if _parent.current_target != null:
		if _parent.current_target.is_connected("died", self, "on_current_target_died"):
			_parent.current_target.disconnect("died", self, "on_current_target_died")
		PetService.remove_target_for_pet(_parent.current_target, _pet_id_hash)

	_parent.current_target = null
	var cache_target = null
	var cache_debuffed_target = null
	for target in _targets_in_range:
		if target.dead:
			continue
		var dist_squared = global_position.distance_squared_to(target.global_position)
		if _is_debuffed(target):
			if dist_squared < debuffed_min_dist_squared and can_target(target):
				debuffed_min_dist_squared = dist_squared
				cache_debuffed_target = target
		else:
			if dist_squared < min_dist_squared and can_target(target):
				min_dist_squared = dist_squared
				cache_target = target

	
	var new_target = cache_target if cache_target != null else cache_debuffed_target

	if new_target != null:
		_parent.current_target = new_target
		PetService.add_target_for_pet(_parent.current_target, _pet_id_hash)
		if not _parent.current_target.is_connected("died", self, "on_current_target_died"):
			var _error = _parent.current_target.connect("died", self, "on_current_target_died")
		emit_signal("target_found", self)
	elif target_player_if_no_target:
		_parent.current_target = _parent.players_ref[_parent.player_index]
		emit_signal("target_player", self)

func _is_debuffed(target: Node2D) -> bool:
	return target.has_method("has_percent_damage_taken_from") and target.has_percent_damage_taken_from(_debuff_source_id_hash)

func can_target(target: Node2D) -> bool:
	return not PetService.has_target_for_pet(target, _pet_id_hash) or (target is Boss and target.is_elite)

func _on_Range_body_entered(body: Node2D):
	if _targets_in_range.size() <= 0 and _parent.current_target != null:
		PetService.remove_target_for_pet(_parent.current_target, _pet_id_hash)
		_parent.current_target = null

	_targets_in_range.push_back(body)
	if not body.is_connected("died", self, "on_target_died"):
		var _error = body.connect("died", self, "on_target_died")
	if _parent.current_target == null:
		update_target()


func _on_Range_body_exited(body: Node2D):
	_targets_in_range.erase(body)
	if body.is_connected("died", self, "on_target_died"):
		body.disconnect("died", self, "on_target_died")

func on_target_died(target: Node2D, _args: Entity.DieArgs) -> void :
	_targets_in_range.erase(target)
	if target.is_connected("died", self, "on_target_died"):
		target.disconnect("died", self, "on_target_died")

func on_current_target_died(target: Node2D, _args: Entity.DieArgs) -> void :
	if _parent.current_target != null:
		if _parent.current_target.is_connected("died", self, "on_current_target_died"):
			_parent.current_target.disconnect("died", self, "on_current_target_died")
		PetService.remove_target_for_pet(_parent.current_target, _pet_id_hash)
		_parent.current_target = null
