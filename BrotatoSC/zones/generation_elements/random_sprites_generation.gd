extends RandomGenerationParent
class_name RandomSpritesGeneration

export (Resource) var sprite_with_random_parameter: Resource


func _generate_element():
	return sprite_with_random_parameter._generate_a_random_sprite()
