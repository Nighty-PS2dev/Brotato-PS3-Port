extends Sprite
class_name SpriteDestructible

export (Resource) var basic_sprites: Resource
export (Array, Texture) var all_sprites_destroyed: Array
onready var area2d: Area2D = $"Area2D"

var destroyed: bool = false


func _ready():
	var new_sp: Sprite = basic_sprites._generate_a_random_sprite()
	texture = new_sp.texture
	flip_h = new_sp.flip_h
	flip_v = new_sp.flip_v
	centered = new_sp.centered
	offset = new_sp.offset
	new_sp.queue_free()
	area2d.connect("body_entered", self, "_on_Area2D_body_entered")


func _on_Area2D_body_entered(_body):
	self.call_deferred("destroy_sprite")

func destroy_sprite():
	var texture_index: int = basic_sprites.all_sprites.find(texture)
	texture = all_sprites_destroyed[texture_index]
	area2d.set_deferred("monitoring", false)
	var tile_map: Node = Utils.get_scene_node()._tile_map
	if get_parent() != tile_map:
		var global_pos: = global_position
		get_parent().remove_child(self)
		tile_map.add_child(self)
		global_position = global_pos
	_move_next_to_same_texture(tile_map)


func _move_next_to_same_texture(container: Node) -> void :
	for i in range(container.get_child_count() - 1, - 1, - 1):
		var child = container.get_child(i)
		if child != self and child is Sprite and child.texture == texture:
			container.move_child(self, i + 1 if i < get_index() else i)
			return

	container.move_child(self, container.get_child_count() - 1)
