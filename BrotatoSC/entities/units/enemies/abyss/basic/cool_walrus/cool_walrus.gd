class_name Cool_Walrus
extends Enemy

onready var _charging_shoot_projectiles_behavior = $ChargingShootProjectilesBehavior


func _ready() -> void :
	_charging_shoot_projectiles_behavior.init(self)
	register_attack_behavior(_charging_shoot_projectiles_behavior)
