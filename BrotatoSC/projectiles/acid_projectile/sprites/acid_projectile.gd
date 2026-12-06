class_name AcidProjectile
extends Projectile


func _get_time_factor() -> float:
	return _get_enemy_time_factor()


func _on_Hitbox_hit_something(_thing_hit: Node, _damage_dealt: int) -> void :
	stop(false)

func stop( var _from_screen_border: bool = false) -> void :
	.stop(_from_screen_border)
	if _from_screen_border:
		return
	spawn_evolution_puddle(global_position)
