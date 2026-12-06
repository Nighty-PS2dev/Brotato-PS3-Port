class_name AbstractPlatform
extends Node


func get_type() -> int:
	printerr("Method needs to be overwritten")
	return 0


func get_user_id() -> String:
	printerr("Method needs to be overwritten")
	return ""


func is_challenge_completed(_chal_id: String) -> bool:
	printerr("Method needs to be overwritten")
	return false


func complete_challenge(_chal_id: int) -> void :
	printerr("Method needs to be overwritten")


func is_dlc_owned(_dlc_my_id: String) -> bool:
	printerr("Method needs to be overwritten")
	return false


func _has_dlc_marker(dlc_my_id: String) -> bool:
	var marker_path: String = Utils.get_game_dir().plus_file(dlc_my_id + ".dlc")
	var has_marker: = File.new().file_exists(marker_path)
	DebugService.log_data("DLC marker " + marker_path + " found: " + str(has_marker))
	return has_marker


func get_language() -> String:
	printerr("Method needs to be overwritten")
	return ""


func reinitialize_store_data() -> void :
	printerr("Method needs to be overwritten")


func open_store_page(_link: String) -> void :
	printerr("Method needs to be overwritten")


func open_mods_page() -> void :
	printerr("Method needs to be overwritten")


func get_dlc_url(_dlc_id: String = "abyssal_terrors") -> String:
	printerr("Method needs to be overwritten")
	return ""


func get_more_games_url() -> String:
	printerr("Method needs to be overwritten")
	return ""


func get_subscribed_mods() -> Array:
	printerr("Method needs to be overwritten")
	return []
