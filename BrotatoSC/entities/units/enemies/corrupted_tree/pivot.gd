class_name Pivot
extends Node2D

export (float) var rotation_speed = PI
export (float) var start_rotation = 0.0

var direction: float
var _time_owner: Node = null


func _ready():
	direction = Utils.get_rand_element([ - 1, 1])
	rotation = deg2rad(start_rotation)

	var node = get_parent()
	while node != null:
		if node.has_method("get_time_factor"):
			_time_owner = node
			break
		node = node.get_parent()


func _physics_process(delta: float) -> void :
	var time_factor: float = _time_owner.get_time_factor() if is_instance_valid(_time_owner) else 1.0
	rotation += direction * rotation_speed * RunData.current_run_accessibility_settings.speed * delta * time_factor


func _on_Enemy_died(_entity, _args: Entity.DieArgs) -> void :
	queue_free()
