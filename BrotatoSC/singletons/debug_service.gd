extends Node

enum PerfScenario{OFF, LATE_WAVE_19, ENDLESS_HORDE_73}

export (PackedScene) var debug_menu

export (int, 1, 1000) var starting_wave: = 1
export (int) var starting_gold = 30
export (bool) var invulnerable = false
export (bool) var invisible = false
export (bool) var one_shot_enemies = false
export (bool) var slow_motion = false
export (bool) var instant_waves = false
export (int) var custom_wave_duration = - 1
export (bool) var no_fullscreen_on_launch = false
export (Array, Resource) var debug_weapons
export (Array, Resource) var debug_items
export (bool) var remove_starting_weapons = false
export (bool) var add_all_weapons = false
export (bool) var add_all_items = false
export (bool) var curse_debug_items_and_weapons = false
export (bool) var unlock_all_chars = false
export (bool) var unlock_all_challenges = false
export (bool) var unlock_all_difficulties = false
export (bool) var generate_full_unlocked_save_file = false
export (bool) var reinitialize_save = false
export (bool) var reinitialize_store_data = false
export (bool) var disable_saving = false
export (bool) var randomize_equipment = false
export (bool) var randomize_waves = false
export (bool) var hide_wave_timer = false
export (bool) var hide_hud = false
export (bool) var hide_floating_text = false
export (bool) var nullify_enemy_speed = false
export (bool) var always_drop_crates = false
export (float, 1.0, 50.0, 1.0) var evolution_consumables_drop_mult = 1.0
export (float, 0.0, 10.0, 0.1) var nb_enemies_mult = 1.0
export (bool) var no_enemies = false
export (bool) var no_entities = false
export (bool) var only_bosses = false
export (bool) var spawn_debug_enemies = false
export (Array, Resource) var debug_enemies
export (String) var spawn_specific_elite = ""
export (String) var spawn_specific_boss = ""
export (String) var force_item_in_shop = ""
export (String, "", "STEAM", "EPIC", "GOG", "LOCAL") var announcement_platform = ""

export (bool) var coop_multiple_keyboard_inputs = false
export (Array, String) var owned_dlc_ids = ["abyssal_terrors", "primal_dread"]
export (bool) var no_skin = false

export (bool) var enable_time_scale_buttons = false
export (bool) var always_curse = false
var curse_enemy_spawn = false
export (bool) var spawn_horde = false
export (bool) var display_fps = false
export (bool) var display_perf_overlay = false
export (bool) var show_hungry_dinosaur_attack_zone = false
export (bool) var log_perf_overlay = false
export (int, 0, 100) var simulated_stick_jitter_events_per_frame = 0
export (int, "Off", "Late wave 19", "Endless horde 73") var perf_scenario = PerfScenario.OFF

var debug_items_added: = [false, false, false, false]
var debug_weapons_added: = [false, false, false, false]
var starting_weapons_removed: = [false, false, false, false]
var perf_scenario_damage_added: = [false, false, false, false]

var current_debug_menu
var screenshot_freeze: = false
var _hidden_by_screenshot_freeze: = []

const PERF_SEGMENTS: = ["frame", "os_input", "input_dispatch", "physics_anim", "scripts_layout", "render_swap"]
const PERF_INPUT_TYPES: = ["joy_motion", "joy_button", "mouse", "key", "other"]
const PERF_LOG_PATH: = "user://perf_log.csv"
const PERF_SCENARIO_ENDLESS_MAX_HP_BONUS: = 100000
const PERF_SCENARIO_WEAPON_PATH: = "res://weapons/ranged/sniper_gun/4/sniper_gun_4_data.tres"
const PERF_SCENARIO_ITEMS: = [
	["res://items/all/00_base_game/turret/turret_data.tres", 10], 
	["res://items/all/00_base_game/turret_laser/turret_laser_data.tres", 5], 
	["res://items/all/00_base_game/turret_rocket/turret_rocket_data.tres", 5], 
	["res://items/all/00_base_game/padding/padding_data.tres", 3], 
	["res://items/all/00_base_game/community_support/community_support_data.tres", 3], 
]

var _perf_label: Label = null
var _perf_frame_input_count: = 0
var _perf_frame_first_input_usec: = 0
var _perf_frame_last_input_usec: = 0
var _perf_window_input_counts: = {}
var _perf_window_axis_counts: = {}
var _jitter_rng: = RandomNumberGenerator.new()
var _perf_last_post_draw_usec: = 0
var _perf_physics_start_usec: = 0
var _perf_process_start_usec: = 0
var _perf_pre_draw_usec: = 0
var _perf_physics_steps: = 0
var _perf_window_start_usec: = 0
var _perf_window_frames: = 0
var _perf_window_physics_steps: = 0
var _perf_window_sums: = {}
var _perf_window_maxes: = {}
var _perf_window_stats_updates: = 0
var _perf_log_start_usec: = 0


func _ready() -> void :
	pause_mode = PAUSE_MODE_PROCESS

	if perf_scenario != PerfScenario.OFF:
		_apply_perf_scenario()

	var perf_enabled: bool = display_perf_overlay or log_perf_overlay
	set_process(perf_enabled or simulated_stick_jitter_events_per_frame > 0)
	set_physics_process(perf_enabled)
	if perf_enabled:
		_setup_perf_overlay()


func _apply_perf_scenario() -> void :
	if perf_scenario == PerfScenario.ENDLESS_HORDE_73:
		starting_wave = 73
		spawn_horde = true
		add_all_items = true
	else:
		starting_wave = 19
	custom_wave_duration = 60
	invulnerable = true
	nb_enemies_mult = 2.0
	starting_gold = 2000
	remove_starting_weapons = true

	debug_weapons = []
	for i in 6:
		debug_weapons.append(load(PERF_SCENARIO_WEAPON_PATH))

	debug_items = []
	for item in PERF_SCENARIO_ITEMS:
		for i in item[1]:
			debug_items.append(load(item[0]))


func _setup_perf_overlay() -> void :
	pause_mode = PAUSE_MODE_PROCESS
	process_priority = - 1000

	if display_perf_overlay:
		var layer: = CanvasLayer.new()
		layer.layer = 128
		add_child(layer)

		_perf_label = Label.new()
		_perf_label.add_font_override("font", load("res://resources/fonts/actual/base/font_26_outline.tres"))
		_perf_label.rect_position = Vector2(20, 220)
		layer.add_child(_perf_label)

	if log_perf_overlay:
		_start_perf_log()

	var _stats = RunData.connect("stats_updated", self, "_on_perf_stats_updated")
	_reset_perf_window(OS.get_ticks_usec())
	var _pre = VisualServer.connect("frame_pre_draw", self, "_on_frame_pre_draw")
	var _post = VisualServer.connect("frame_post_draw", self, "_on_frame_post_draw")


func _physics_process(_delta: float) -> void :
	if _perf_physics_start_usec == 0:
		_perf_physics_start_usec = OS.get_ticks_usec()
	_perf_physics_steps += 1


func _process(_delta: float) -> void :
	_perf_process_start_usec = OS.get_ticks_usec()

	for i in simulated_stick_jitter_events_per_frame:
		var jitter_event: = InputEventJoypadMotion.new()
		jitter_event.device = 0
		jitter_event.axis = i % 4
		jitter_event.axis_value = _jitter_rng.randf_range( - 0.03, 0.03)
		Input.parse_input_event(jitter_event)


func _on_frame_pre_draw() -> void :
	_perf_pre_draw_usec = OS.get_ticks_usec()


func _on_frame_post_draw() -> void :
	var now: = OS.get_ticks_usec()

	if _perf_last_post_draw_usec > 0 and _perf_process_start_usec > _perf_last_post_draw_usec:
		var engine_start_usec: int = _perf_physics_start_usec if _perf_physics_start_usec > 0 else _perf_process_start_usec
		_add_perf_sample("frame", now - _perf_last_post_draw_usec)
		_add_perf_sample("os_input", engine_start_usec - _perf_last_post_draw_usec)
		_add_perf_sample("physics_anim", _perf_process_start_usec - engine_start_usec)
		_add_perf_sample("scripts_layout", _perf_pre_draw_usec - _perf_process_start_usec)
		_add_perf_sample("render_swap", now - _perf_pre_draw_usec)
		_add_perf_sample("input_dispatch", _perf_frame_last_input_usec - _perf_frame_first_input_usec if _perf_frame_input_count > 0 else 0)
		_perf_window_frames += 1
		_perf_window_physics_steps += _perf_physics_steps

	_perf_last_post_draw_usec = now
	_perf_physics_start_usec = 0
	_perf_physics_steps = 0
	_perf_frame_input_count = 0

	if now - _perf_window_start_usec >= 1000000:
		if _perf_window_frames > 0:
			if display_perf_overlay:
				_refresh_perf_label()
			if log_perf_overlay:
				_append_perf_log(now)
		_reset_perf_window(now)


func _on_perf_stats_updated(_player_index: int) -> void :
	_perf_window_stats_updates += 1


func _start_perf_log() -> void :
	_perf_log_start_usec = OS.get_ticks_usec()
	var columns: = ["time_s", "scene", "fps", "frames"]
	for segment in PERF_SEGMENTS:
		columns.append(segment + "_avg_ms")
		columns.append(segment + "_max_ms")
	columns.append_array(["physics_steps_per_frame", "stats_updated", "living_enemies", "structures", "nodes", "draw_calls_2d"])

	var file: = File.new()
	if file.open(PERF_LOG_PATH, File.WRITE) != OK:
		printerr("DebugService: could not create %s" % PERF_LOG_PATH)
		return
	file.store_line(PoolStringArray(columns).join(","))
	file.close()


func _append_perf_log(now_usec: int) -> void :
	var scene: = get_tree().current_scene
	var entity_spawner: Node = scene.get_node_or_null("EntitySpawner") if scene != null else null

	var values: = [
		"%.1f" % ((now_usec - _perf_log_start_usec) / 1000000.0), 
		scene.name if scene != null else "", 
		Engine.get_frames_per_second(), 
		_perf_window_frames, 
	]
	for segment in PERF_SEGMENTS:
		values.append("%.2f" % (_perf_window_sums[segment] / 1000.0 / _perf_window_frames))
		values.append("%.2f" % (_perf_window_maxes[segment] / 1000.0))
	values.append_array([
		"%.2f" % (float(_perf_window_physics_steps) / _perf_window_frames), 
		_perf_window_stats_updates, 
		RunData.current_living_enemies if entity_spawner != null else - 1, 
		entity_spawner.structures.size() if entity_spawner != null else - 1, 
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT), 
		Performance.get_monitor(Performance.RENDER_2D_DRAW_CALLS_IN_FRAME), 
	])

	var file: = File.new()
	if file.open(PERF_LOG_PATH, File.READ_WRITE) != OK:
		return
	file.seek_end()
	file.store_line(PoolStringArray(values).join(","))
	file.close()


func _add_perf_sample(segment: String, duration_usec: int) -> void :
	_perf_window_sums[segment] += duration_usec
	_perf_window_maxes[segment] = max(_perf_window_maxes[segment], duration_usec)


func _reset_perf_window(now_usec: int) -> void :
	_perf_window_start_usec = now_usec
	_perf_window_frames = 0
	_perf_window_physics_steps = 0
	_perf_window_stats_updates = 0
	for segment in PERF_SEGMENTS:
		_perf_window_sums[segment] = 0
		_perf_window_maxes[segment] = 0
	for input_type in PERF_INPUT_TYPES:
		_perf_window_input_counts[input_type] = 0
	_perf_window_axis_counts.clear()


func _record_perf_input(event: InputEvent) -> void :
	var now: = OS.get_ticks_usec()
	if _perf_frame_input_count == 0:
		_perf_frame_first_input_usec = now
	_perf_frame_last_input_usec = now
	_perf_frame_input_count += 1

	var input_type: = "other"
	if event is InputEventJoypadMotion:
		input_type = "joy_motion"
		var axis_key: String = "%d:%d" % [event.device, event.axis]
		_perf_window_axis_counts[axis_key] = _perf_window_axis_counts.get(axis_key, 0) + 1
	elif event is InputEventJoypadButton:
		input_type = "joy_button"
	elif event is InputEventMouse:
		input_type = "mouse"
	elif event is InputEventKey:
		input_type = "key"
	_perf_window_input_counts[input_type] += 1


func _get_top_perf_axes(count: int) -> String:
	var axis_keys: Array = _perf_window_axis_counts.keys()
	axis_keys.sort_custom(self, "_sort_perf_axes")
	var parts: = []
	for i in min(count, axis_keys.size()):
		parts.append("%s=%d" % [axis_keys[i], _perf_window_axis_counts[axis_keys[i]]])
	return PoolStringArray(parts).join("  ")


func _sort_perf_axes(a: String, b: String) -> bool:
	return _perf_window_axis_counts[a] > _perf_window_axis_counts[b]


func _refresh_perf_label() -> void :
	var lines: = ["FPS %d   (avg / max ms)" % Engine.get_frames_per_second()]
	for segment in PERF_SEGMENTS:
		lines.append("%s  %.1f / %.1f" % [
			segment, 
			_perf_window_sums[segment] / 1000.0 / _perf_window_frames, 
			_perf_window_maxes[segment] / 1000.0
		])
	lines.append("physics steps/frame  %.1f" % (float(_perf_window_physics_steps) / _perf_window_frames))
	var input_parts: = []
	for input_type in PERF_INPUT_TYPES:
		input_parts.append("%s %.1f" % [input_type, float(_perf_window_input_counts[input_type]) / _perf_window_frames])
	lines.append("inputs/frame  " + PoolStringArray(input_parts).join("  "))
	lines.append("top axes/s  " + _get_top_perf_axes(3))
	lines.append("2D draw calls %d   2D items %d" % [
		Performance.get_monitor(Performance.RENDER_2D_DRAW_CALLS_IN_FRAME), 
		Performance.get_monitor(Performance.RENDER_2D_ITEMS_IN_FRAME)
	])
	lines.append("nodes %d   objects %d" % [
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT), 
		Performance.get_monitor(Performance.OBJECT_COUNT)
	])
	_perf_label.text = PoolStringArray(lines).join("\n")


func reset_for_new_run() -> void :
	for i in 4:
		debug_items_added[i] = false
		debug_weapons_added[i] = false
		starting_weapons_removed[i] = false
		perf_scenario_damage_added[i] = false


func _input(event):
	if display_perf_overlay or log_perf_overlay:
		_record_perf_input(event)

	if OS.is_debug_build() and event.is_action_pressed("debug_freeze"):
		_toggle_screenshot_freeze()

	if OS.is_debug_build() and event.is_action_pressed("open_debug_menu") and not get_tree().paused:
		if not is_instance_valid(current_debug_menu):
			current_debug_menu = debug_menu.instance()
			if get_tree().current_scene is Main:
				get_tree().current_scene.get_node("UI").add_child(current_debug_menu)
			else:
				get_tree().current_scene.add_child(current_debug_menu)


func _toggle_screenshot_freeze() -> void :
	if screenshot_freeze:
		screenshot_freeze = false
		get_tree().paused = false
		for node in _hidden_by_screenshot_freeze:
			if is_instance_valid(node):
				node.show()
		_hidden_by_screenshot_freeze.clear()
		return

	if get_tree().paused:
		return

	screenshot_freeze = true
	get_tree().paused = true
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)

	var scene = get_tree().current_scene
	if not scene is Main:
		return

	var interface: Array = [scene.get_node("UI/HUD")] + scene.get_node("WorldUI").get_children()
	for node in interface:
		if node is CanvasItem and node.visible:
			node.hide()
			_hidden_by_screenshot_freeze.append(node)


func reset() -> void :
	starting_wave = 1
	starting_gold = 30
	invulnerable = false
	invisible = false
	one_shot_enemies = false
	slow_motion = false
	instant_waves = false
	no_fullscreen_on_launch = false
	debug_weapons = []
	debug_items = []
	remove_starting_weapons = false
	add_all_weapons = false
	add_all_items = false
	unlock_all_chars = false
	unlock_all_challenges = false
	unlock_all_difficulties = false
	generate_full_unlocked_save_file = false
	reinitialize_save = false
	reinitialize_store_data = false
	disable_saving = false
	randomize_equipment = false
	randomize_waves = false
	hide_wave_timer = false
	hide_hud = false
	hide_floating_text = false
	nullify_enemy_speed = false
	no_enemies = false
	coop_multiple_keyboard_inputs = false
	debug_enemies = []
	spawn_specific_elite = ""


func handle_player_spawn_debug_options(player_index: int) -> void :
	if perf_scenario == PerfScenario.ENDLESS_HORDE_73 and not perf_scenario_damage_added[player_index]:
		RunData.get_player_effects(player_index)[Keys.stat_percent_damage_hash] += int(RunData.get_endless_factor() * 100)
		RunData.get_player_effects(player_index)[Keys.stat_max_hp_hash] += PERF_SCENARIO_ENDLESS_MAX_HP_BONUS
		Utils.reset_stat_cache(player_index)
		perf_scenario_damage_added[player_index] = true

	if remove_starting_weapons and not starting_weapons_removed[player_index]:
		RunData.remove_all_weapons(player_index)
		starting_weapons_removed[player_index] = true

	if randomize_equipment:
		_randomize_equipement(player_index)

	if add_all_weapons and not debug_weapons_added[player_index]:
		for weapon in ItemService.weapons:
			var weapon_to_add = weapon
			if curse_debug_items_and_weapons:
				weapon_to_add = ItemService.get_dlc_data_by_id("abyssal_terrors").curse_item(weapon, player_index)
			var _added_weapon = RunData.add_weapon(weapon_to_add, player_index)
		debug_weapons_added[player_index] = true

	if add_all_items and not debug_items_added[player_index]:
		for item in ItemService.items:
			if item.my_id == "item_axolotl":
				continue
			var item_to_add = item
			if curse_debug_items_and_weapons:
				item_to_add = ItemService.get_dlc_data_by_id("abyssal_terrors").curse_item(item, player_index)
			RunData.add_item(item_to_add, player_index)
		debug_items_added[player_index] = true

	if debug_weapons.size() > 0 and not debug_weapons_added[player_index]:
		for weapon in debug_weapons:
			var weapon_to_add = weapon
			if curse_debug_items_and_weapons:
				weapon_to_add = ItemService.get_dlc_data_by_id("abyssal_terrors").curse_item(weapon, player_index)
			var _added_weapon = RunData.add_weapon(weapon_to_add, player_index)
		debug_weapons_added[player_index] = true

	if debug_items.size() > 0 and not debug_items_added[player_index]:
		for item in debug_items:
			var item_to_add = item
			if curse_debug_items_and_weapons:
				item_to_add = ItemService.get_dlc_data_by_id("abyssal_terrors").curse_item(item, player_index)
			RunData.add_item(item_to_add, player_index)
		debug_items_added[player_index] = true


func _randomize_equipement(player_index) -> void :
	RunData.remove_all_weapons(player_index)
	var weapon = Utils.get_rand_element(ItemService.weapons)
	for _i in range(6):
		var weapon_to_add = weapon
		if curse_debug_items_and_weapons:
			weapon_to_add = ItemService.get_dlc_data_by_id("abyssal_terrors").curse_item(weapon, player_index)
		var _weapon = RunData.add_weapon(weapon_to_add, player_index)

	for old_items in RunData.players_data[player_index].items:
		RunData.remove_item(old_items, player_index)
	for i in 10:
		var item = Utils.get_rand_element(ItemService.items).duplicate()
		if curse_debug_items_and_weapons:
			item = ItemService.get_dlc_data_by_id("abyssal_terrors").curse_item(item, player_index)
		RunData.add_item(item, player_index)

	for i in 30:
		var upg = Utils.get_rand_element(ItemService.upgrades)
		RunData.add_item(upg, player_index)


func log_run_info(upgrades: Array = [[], [], [], []], consumables: Array = [[], [], [], []]) -> void :
	if OS.get_name().begins_with("Seaven"):
		return

	var log_file = File.new()
	var error = log_file.open(ProgressData.LOG_PATH, File.READ_WRITE)

	if error != OK:
		printerr("Could not open the file %s. Aborting save operation. Error code: %s" %
		[ProgressData.LOG_PATH, error])
		return

	log_file.seek_end()
	log_file.store_line("--Run Data--")
	for player_index in RunData.get_player_count():
		log_file.store_line("** Player %s" % player_index)
		log_file.store_line("Character: " + str(RunData.get_player_character(player_index).my_id))
		log_file.store_line("Wave: " + str(RunData.current_wave))
		log_file.store_line("Danger: " + str(RunData.current_difficulty))
		log_file.store_line("Level ups: " + str(upgrades[player_index].size()))
		log_file.store_line("Consumables: " + str(consumables[player_index].size()))
		log_file.store_line("Gold: " + str(RunData.get_player_gold(player_index)))
		log_file.store_line("Bonus Gold: " + str(RunData.bonus_gold))

		var items = ""

		for item in RunData.get_player_items(player_index):
			items += item.my_id + ", "

		log_file.store_line("Items: " + str(items))

		var weapons = ""

		for item in RunData.get_player_weapons_ref(player_index):
			weapons += item.my_id + ", "

		log_file.store_line("Weapons: " + str(weapons))

	log_file.store_line("--Run Data end--")
	log_file.close()


func log_data(text: String) -> void :
	if OS.get_name().begins_with("Seaven"):
		return

	var log_file = File.new()
	var error = log_file.open(ProgressData.LOG_PATH, File.READ_WRITE)

	if error != OK:
		printerr("Could not open the file %s. Aborting save operation. Error code: %s" %
		[ProgressData.LOG_PATH, error])
		return

	log_file.seek_end()
	log_file.store_line(text)
	log_file.close()
