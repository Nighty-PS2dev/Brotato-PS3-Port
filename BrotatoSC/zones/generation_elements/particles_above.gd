extends GenerationStructure
class_name ParticlesAbove

export (PackedScene) var particles_scene: PackedScene

func _init_particles() -> CPUParticles2D:
	var new_particle: CPUParticles2D = particles_scene.instance()
	var ratio_emission: float = float(new_particle.emission_rect_extents.x * new_particle.emission_rect_extents.y) / float(new_particle.amount)
	new_particle.emission_rect_extents = ZoneService.current_zone_max_position
	new_particle.amount = float(new_particle.emission_rect_extents.x * new_particle.emission_rect_extents.y) / ratio_emission
	return new_particle
