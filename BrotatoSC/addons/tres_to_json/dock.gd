tool
extends VBoxContainer

onready var export_button = $ButtonsRow / ExportButton

func _ready():
	export_button.connect("pressed", self, "_on_export")

func _on_export():
	var json_data = ExportZoneData._convert_all_zone_to_dct()
	ExportZoneData._save_json_to_file(json_data, "addons/tres_to_json/zone_data_export.json")
	var item_json_data = ExportItemSet.convert_item_set_to_dict()
	ExportItemSet._save_json_to_file(item_json_data, "addons/tres_to_json/item_set_export.json")
