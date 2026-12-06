class_name ItemSetData
extends Resource

export (String) var my_id
var my_id_hash: int = Keys.empty_hash

export (Array, Resource) var items
export (Array, Resource) var weapons
export (Array, Resource) var stats
export (Array, Resource) var characters
export (Array, Resource) var challenges

func _init() -> void :
	
	
	if my_id_hash == Keys.empty_hash:
		call_deferred("_generate_hashes")


func _generate_hashes() -> void :
	my_id_hash = Keys.generate_hash(my_id)


func duplicate(subresources: = false) -> Resource:
	var duplication = .duplicate(subresources)

	if my_id_hash == Keys.empty_hash:
		my_id_hash = Keys.generate_hash(my_id)

	duplication.my_id_hash = self.my_id_hash

	return duplication
