extends Enemy

export (bool) var _is_during_deflect_charge = false
var acid_puddle: Node2D = null


func _on_Hurtbox_area_entered(hitbox: Area2D) -> void :
	._on_Hurtbox_area_entered(hitbox)

	if _is_during_deflect_charge and hitbox.from != null and is_instance_valid(hitbox.from):
		if (hitbox.from is RangedWeapon or (hitbox.from is Pet and hitbox.from.shoot_projectiles)):
			hitbox.get_parent().deflect(global_position, 45.0)

func _on_hurt(hitbox: Hitbox) -> void :
	if _is_during_deflect_charge:
		return

func _physics_process(delta: float) -> void :
	if _is_mutant and _is_charmed == false:
		
		
		if not is_instance_valid(acid_puddle):
			acid_puddle = Utils.get_scene_node()._gpe_spawner.get_new_acid_puddle_at_pos(global_position, false, false)
			
			if is_instance_valid(acid_puddle) and not acid_puddle.is_connected("returned_to_pool", self, "_on_acid_puddle_returned_to_pool"):
				acid_puddle.connect("returned_to_pool", self, "_on_acid_puddle_returned_to_pool")


func _on_acid_puddle_returned_to_pool(_puddle) -> void :
	acid_puddle = null
