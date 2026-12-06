class_name FireballProjectile
extends PlayerProjectile

onready var burning_particles = $BurningParticles


func shoot() -> void :
	.shoot()
	burning_particles.restart()


func stop( var _from_screen_border: bool = false) -> void :
	.stop(_from_screen_border)
	burning_particles.emitting = false
