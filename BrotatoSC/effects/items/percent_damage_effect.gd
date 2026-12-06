tool
class_name PercentDamageEffect
extends Effect

export(String) var source_id = ""
export(int) var duration_secs = 3
export(int) var max_stacks = 1
export(int) var max_procs = -1
export(Color) var outline_color = Color("bfebff")
export(int) var chance = 100
var source_id_hash: int = Keys.empty_hash

const CHANCE_INDEX := 7


static func get_id() -> String:
	return "percent_damage"

func duplicate(subresources := false) -> Resource:
	var duplication = .duplicate(subresources)
	duplication.source_id_hash = source_id_hash
	return duplication

func _generate_hashes() -> void:
	._generate_hashes()
	source_id_hash = Keys.generate_hash(source_id)


func apply(player_index: int) -> void:
	var effects = RunData.get_player_effects(player_index)


	var existing = _get_existing_chance_entry(effects[custom_key_hash])

	if existing != null:
		existing[CHANCE_INDEX] += chance
		return

	effects[custom_key_hash].push_back(to_array())


func unapply(player_index: int) -> void:
	var effects = RunData.get_player_effects(player_index)


	var existing = _get_existing_chance_entry(effects[custom_key_hash])

	if existing != null:
		existing[CHANCE_INDEX] -= chance

		if existing[CHANCE_INDEX] <= 0:
			effects[custom_key_hash].erase(existing)
		return

	effects[custom_key_hash].erase(to_array())


func _get_existing_chance_entry(entries: Array):
	if chance >= 100:
		return null

	for entry in entries:
		if entry.size() > CHANCE_INDEX and entry[0] == source_id_hash:
			return entry

	return null


func to_array() -> Array:
	var array = [source_id_hash, key_hash, value, duration_secs, max_stacks, max_procs, outline_color.to_html()]

	if chance < 100:
		array.push_back(chance)

	return array


func get_args(_player_index: int) -> Array:
	return [str(value), tr(key.to_upper()), str(duration_secs), str(max_stacks * value), str(chance)]


func get_args_tool() -> Array:
	return [str(value), tr(key.to_upper()), str(duration_secs), str(max_stacks * value), str(chance)]




func serialize() -> Dictionary:
	var serialized = .serialize()

	serialized.source_id = source_id
	serialized.duration_secs = duration_secs
	serialized.max_stacks = max_stacks
	serialized.max_procs = max_procs
	serialized.outline_color = outline_color.to_html()
	serialized.chance = chance

	return serialized


func deserialize_and_merge(serialized: Dictionary) -> void:
	.deserialize_and_merge(serialized)

	source_id = serialized.source_id
	source_id_hash = Keys.generate_hash(serialized.source_id)
	duration_secs = serialized.duration_secs
	max_stacks = serialized.max_stacks
	max_procs = serialized.max_procs if "max_procs" in serialized else -1
	outline_color = Color(serialized.outline_color)
	chance = serialized.chance if "chance" in serialized else 100
