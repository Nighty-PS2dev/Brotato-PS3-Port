extends Enemy

export (bool) var _is_during_deflect_charge = false


func _on_Hurtbox_area_entered(hitbox: Area2D) -> void :

	if _is_during_deflect_charge and hitbox.from != null and is_instance_valid(hitbox.from):

		if hitbox.from is RangedWeapon or (hitbox.from is Pet and hitbox.from.shoot_projectiles):

			var parent = hitbox.get_parent()
			if parent.has_method("bounce"):
				parent.bounce(self)

			flash_shield()
			return

	._on_Hurtbox_area_entered(hitbox)

func _on_hurt(hitbox: Hitbox) -> void :
	if _is_during_deflect_charge:
		return


func respawn() -> void :
	.respawn()
	_is_during_deflect_charge = false
