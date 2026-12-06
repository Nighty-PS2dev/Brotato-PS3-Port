extends GenerationStructure
class_name FullScreenTexture

export (Texture) var texture
export (Material) var material


func create_texture() -> TextureRect:
	var text: = TextureRect.new()
	text.expand = true
	text.texture = texture
	text.material = material
	return text
