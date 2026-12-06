class_name HungryHungryDinosaurTargetBehavior
extends ClosestEnemyTargetBehavior



func update_target():
	
	
	if _parent.current_target is Consumable:
		_parent.current_target = null

	.update_target()

	var fruit = _parent.get_closest_fruit()
	if fruit == null and _parent.current_target == null:
		fruit = _parent.get_closest_fruit_on_map()

	if fruit == null:
		return

	_release_enemy_target()
	_parent.current_target = fruit
	emit_signal("target_found", self)



func _release_enemy_target() -> void :
	if _parent.current_target == null or _parent.current_target is Consumable:
		return

	if _parent.current_target.is_connected("died", self, "on_current_target_died"):
		_parent.current_target.disconnect("died", self, "on_current_target_died")
	if _parent.current_target.has_signal("charmed") and _parent.current_target.is_connected("charmed", self, "on_current_target_charmed"):
		_parent.current_target.disconnect("charmed", self, "on_current_target_charmed")

	PetService.remove_target_for_pet(_parent.current_target, _pet_id_hash)
	_parent.current_target = null
