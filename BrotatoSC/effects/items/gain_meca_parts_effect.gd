tool
class_name GainMecaPartsEffect
extends Effect


static func get_id() -> String:
	return "gain_meca_parts"


func apply(player_index: int) -> void:
	RunData.add_meca_parts(value, player_index)


func unapply(_player_index: int) -> void:
	pass
