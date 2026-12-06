tool
class_name PetEffect
extends Effect

export(PackedScene) var scene = null
export(bool) var is_structure = false
var is_cursed = false

static func get_id() -> String:
	return "pet"

func apply(player_index: int) -> void:
	if scene != null:
		RunData.get_player_effect(Keys.stat_pets_hash, player_index).push_back(self)

func unapply(player_index: int) -> void:
	if scene == null:
		return

	var pets: Array = RunData.get_player_effect(Keys.stat_pets_hash, player_index)
	var index := pets.find(self)

	if index == -1:
		index = _find_equivalent_pet(pets, true)

	if index == -1:
		index = _find_equivalent_pet(pets, false)

	if index != -1:
		pets.remove(index)


func _find_equivalent_pet(pets: Array, same_curse: bool) -> int:
	for i in pets.size():
		var pet = pets[i]

		if pet.scene == null or pet.scene.resource_path != scene.resource_path:
			continue

		if same_curse and pet.is_cursed != is_cursed:
			continue

		return i

	return -1

func serialize() -> Dictionary:
	var serialized = .serialize()
	serialized.scene = scene.resource_path if scene else null
	serialized.is_structure = is_structure
	serialized.is_cursed = is_cursed
	return serialized

func deserialize_and_merge(serialized: Dictionary) -> void:
	.deserialize_and_merge(serialized)

	if serialized.has("is_structure"):
		is_structure = serialized.is_structure

	if serialized.has("is_cursed"):
		is_cursed = serialized.is_cursed

	if serialized.scene != null:
		var pet_scene_path = serialized.scene as String
		if pet_scene_path != "":
			scene = ResourceLoader.load(pet_scene_path) as PackedScene
