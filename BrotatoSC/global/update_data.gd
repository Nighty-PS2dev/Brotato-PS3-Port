class_name UpdateData
extends Resource

enum UpdateType{
	DLC, 
	UPDATE, 
}

export (String) var id = ""
export (String) var name = ""
export (Resource) var item_set
export (UpdateType) var update_type: = UpdateType.UPDATE
export (Texture) var icon
export (Color) var color
export (Texture) var baner_logo
export (Texture) var baner_illu
export (Resource) var title_screen_background_data
export (Resource) var dlc_data
