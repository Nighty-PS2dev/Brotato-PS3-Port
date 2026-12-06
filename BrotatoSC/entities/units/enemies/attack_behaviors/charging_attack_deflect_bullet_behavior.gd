class_name ChargingAttackDeflectBulletBehavior
extends ChargingAttackBehavior

export (float) var deflect_stop_before_CD = 20.0

func reset() -> void :
	.reset()
	_parent._is_during_deflect_charge = false

func physics_process(delta: float) -> void :
	.physics_process(delta)
	if _current_cd <= deflect_stop_before_CD:
		_parent._is_during_deflect_charge = false

func shoot() -> void :

	.shoot()
	_parent._is_during_deflect_charge = true
