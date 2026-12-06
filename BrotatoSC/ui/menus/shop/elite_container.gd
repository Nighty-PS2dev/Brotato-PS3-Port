class_name EliteContainer
extends Inventory

var elite_elements: = []
var displays_something: = false

func _ready() -> void :
	elite_elements = get_children()

	for element in elite_elements:
		element.hide()

		if element_size != Utils.BASE_INVENTORY_ELEMENT_SIZE:
			element.set_element_size(element_size)
			if element_size.x <= 80 and element_size.y <= 80:
				element.call_deferred("set_font", element_font_small)


func update_waves(next_wave: int) -> void :
	displays_something = false
	for element in elite_elements:
		element.hide()
		element.add_stylebox_override("normal", null)

	if RunData.elites_spawn.size() <= 0: return

	var upcoming_waves: = []
	for elite_spawn in RunData.elites_spawn:
		var wave_number: int = elite_spawn[0]
		if wave_number < next_wave or wave_number <= 0 or (( not RunData.is_endless_run) and wave_number > 20):
			continue
		if elite_spawn[1] == EliteType.ELITE:
			upcoming_waves.append([wave_number, Keys.icon_elite_hash])
		elif elite_spawn[1] == EliteType.HORDE:
			upcoming_waves.append([wave_number, Keys.icon_horde_hash])

	var next_boss_wave: = _get_next_boss_wave(next_wave)
	if next_boss_wave > 0:
		var two_bosses: bool = RunData.current_difficulty >= 5 or next_boss_wave > 20
		upcoming_waves.append([next_boss_wave, Keys.icon_two_bosses_hash if two_bosses else Keys.icon_boss_hash])

	upcoming_waves.sort_custom(self, "_sort_by_wave")

	for i in min(upcoming_waves.size(), elite_elements.size()):
		var wave_number: int = upcoming_waves[i][0]
		
		
		
		if wave_number == next_wave:
			var stylebox_color = elite_elements[i].get_stylebox("normal").duplicate()
			ItemService.change_inventory_element_stylebox_from_tier(stylebox_color, Tier.DANGER_0, 0.25)
			elite_elements[i].add_stylebox_override("normal", stylebox_color)

		elite_elements[i].show()
		displays_something = true
		elite_elements[i].set_icon(ItemService.get_icon(upcoming_waves[i][1]))
		elite_elements[i].set_number(wave_number)


func _get_next_boss_wave(next_wave: int) -> int:
	if next_wave <= 20:
		return 20
	if RunData.is_endless_run:
		return int(ceil(next_wave / 10.0)) * 10
	return - 1


func _sort_by_wave(a: Array, b: Array) -> bool:
	return a[0] < b[0]
