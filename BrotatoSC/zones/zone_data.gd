class_name ZoneData
extends Resource

export (int, 0, 9999) var my_id = 0
export (String) var dlc_id = ""
export (bool) var unlocked_by_default = false
export (String) var name = ""
export (Resource) var icon = null
export (int) var width = 32
export (int) var height = 24
export (Array, Resource) var waves_data

export (Array, Resource) var loot_alien_groups
export (Array, Resource) var groups_data_in_all_waves
export (Array, Resource) var horde_groups
export (Array, Resource) var endless_enemy_scenes
export (Array, Resource) var endless_nightmare_enemy_scenes
export (Array, Resource) var bosses
export (Array, Resource) var elites
export (Array, Resource) var meca_elites = []
export (Array, Resource) var mutant_elites = []
export (Array, Resource) var default_backgrounds = []
export (Texture) var ui_background
