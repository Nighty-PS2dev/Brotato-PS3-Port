tool
extends EditorPlugin

var dock

func _enter_tree():
	dock = preload("res://addons/hash_resolver/hash_resolver_dock.tscn").instance()
	add_control_to_dock(DOCK_SLOT_RIGHT_BL, dock)
	dock.plugin = self

func _exit_tree():
	remove_control_from_docks(dock)
	dock.queue_free()
