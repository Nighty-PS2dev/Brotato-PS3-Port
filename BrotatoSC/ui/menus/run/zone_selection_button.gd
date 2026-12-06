class_name ZoneSelectionButton
extends OptionButton


func _ready() -> void :
	for zone_data in ZoneService.zones:
		if zone_data.dlc_id == "" or ProgressData.available_dlc_ids.has(zone_data.dlc_id):
			add_item(zone_data.name, zone_data.my_id)
