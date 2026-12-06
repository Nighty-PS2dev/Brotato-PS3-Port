tool
extends Control

var plugin
var hash_table: = {}

onready var input_field = $VBox / HBox / InputField
onready var result_label = $VBox / ResultLabel
onready var status_label = $VBox / StatusLabel
onready var rebuild_btn = $VBox / RebuildButton

const empty_hash: = 5381
var count: = 0

func _ready():
	_rebuild_table()

func _rebuild_table():
	var base_game_set = preload("res://updates/item_sets/base_game_set.tres")
	var item_set_list = []
	item_set_list.push_back(preload("res://updates/item_sets/dlc1_abyssal_terrors_set.tres"))
	item_set_list.push_back(preload("res://updates/item_sets/dlc2_primal_dread_set.tres"))
	item_set_list.push_back(preload("res://updates/item_sets/u13_new_dawn_set.tres"))
	item_set_list.push_back(preload("res://updates/item_sets/u14_paws_n_claws_set.tres"))

	hash_table.clear()
	count = 0

	for item in base_game_set.items:
		var hash_id = _compute_hash(item.my_id)

	for stat in base_game_set.stats:
		var hash_id = _compute_hash(stat.stat_name)

	for item_set in item_set_list:
		for item in item_set.items:
			var hash_id = _compute_hash(item.my_id)

		for stat in item_set.stats:
			var hash_id = _compute_hash(stat.stat_name)

	status_label.text = "Table construite : %d items indexés" % count

func _compute_hash( var text: String) -> int:
	assert ( not text.is_valid_integer())
	if text == "":
		return empty_hash

	var hsh = text.hash()
	if not hash_table.has(hsh):
		hash_table[hsh] = text
		count += 1
	return hsh

func _on_input_changed(text: String):
	if text.empty():
		result_label.text = ""
		return
	
	var h: int
	if text.begins_with("0x") or text.begins_with("0X"):
		h = ("0x" + text.substr(2)).hex_to_int()
	else:
		h = int(text)

	if hash_table.has(h):
		result_label.text = "✅" + hash_table[h]
		result_label.modulate = Color.green
	else:
		result_label.text = "❌Hash inconnu"
		result_label.modulate = Color.red
