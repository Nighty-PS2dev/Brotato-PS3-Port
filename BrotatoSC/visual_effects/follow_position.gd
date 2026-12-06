extends Node2D

export (NodePath) var follow_node_path
export (NodePath) var follow_node_secondary_path
export (Vector2) var offset
var follow_node: Node2D
var follow_node_secondary: Node2D


func _ready():
	follow_node = get_node(follow_node_path)
	follow_node_secondary = get_node(follow_node_secondary_path)

func _process(_delta):
	global_position = follow_node.global_position + follow_node_secondary.global_position + offset
