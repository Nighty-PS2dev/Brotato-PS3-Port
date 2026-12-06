class_name SpawnRequest
extends Reference

var type: int
var scene: PackedScene
var position: Vector2
var data: Resource = null
var player_index: = - 1
var charmed_by: = - 1

var group_count: = - 1

var source = null
var is_mutant: = false
var is_meca: = false


func _init(p_type: int, p_scene: PackedScene, p_position: Vector2) -> void :
	type = p_type
	scene = p_scene
	position = p_position



func set_source(p_source) -> SpawnRequest:
	source = p_source

	if p_source != null and "_is_mutant" in p_source:
		is_mutant = p_source._is_mutant
		is_meca = p_source._is_meca

	return self
