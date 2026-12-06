class_name Player
extends Unit

signal wanted_to_spawn_gold(value, pos, spread)
signal healed(value, player_index)
signal run_won_screen()

const MIN_IFRAMES = 0.2
const MAX_IFRAMES = 0.4

export (Array, Resource) var hp_regen_sounds
export (Array, Resource) var step_sounds
export (Array, AudioStream) var swim_sounds
export (Array, Resource) var alien_sounds

export (PackedScene) var starship_beam_scene
export (PackedScene) var parachute_scene
export (PackedScene) var jellyshield_scene

export var color_petrol: Color
export var color_acid: Color

var not_moving_bonuses_applied = false
var moving_bonuses_applied = false
var being_in_puddle_bonuses_applied = false
var current_weapons: = []
var consumables_in_range: = []
var gamepad_attack_vector: = Vector2(1, 0)

var _sprites: = []
var _item_appearances: = []

var _explode_on_hit_stats = {}
var _explode_when_below_hp_stats = {}
var _explode_when_below_hp_triggers = {}
var _slow_time_when_below_hp_triggered: = false
var _hit_protection: = 0

var _alien_eyes_timer: Timer
var _total_healed_this_wave = 0
var _chal_medicine_value = 0
var _chal_medicine_completed = false
var _chal_jellyshield = 0

var _hp_regen_val: = 1
var _health_regen_timer: = FixedTimer.new()

var _decaying_stats_on_consumable: = []
var _decaying_stats_on_hit: = []
var _remove_temp_stats_on_hit: = {}
var _one_second_timeouts: = 0
var _explode_args_player: = WeaponServiceExplodeArgs.new()




var _time_shift_temp_stats: = []
var _boost_max_hp_bonus: = 0
var _boost_speed_bonus: = 0
var _boost_attack_speed_bonus: = 0

var player_index: = 0
var jellyshields: = []
var inside_doc_moth_area: = []

var animation_idle: String
var animation_move: String
var animation_landing: String

var _take_damage_args = TakeDamageArgs.new( - 1)
var _dodge_damage_args = TakeDamageArgs.new( - 1)

onready var _lifesteal_timer = $LifestealTimer
onready var _invincibility_timer = $InvincibilityTimer
onready var _legs = $Animation / Legs
onready var _shadow: = $Animation / Shadow as Sprite
onready var _item_attract_area: = $ItemAttractArea as ItemAttractArea
onready var _item_pickup_area: = $ItemPickupArea as Area2D

onready var _weapons_container = $Weapons

onready var highlight: Sprite = $Animation / Highlight

onready var _running_smoke: CPUParticles2D = $RunningSmoke
onready var _lose_health_timer: Timer = $LoseHealthTimer
onready var _one_second_timer: Timer = $OneSecondTimer
onready var _moving_timer: Timer = $MovingTimer
onready var _not_moving_timer: Timer = $NotMovingTimer
onready var _boost_timer: Timer = $BoostTimer
onready var _shift_timer: Timer = $ShiftTimer

var acid_dot_active: bool = false
var acid_dot_remaining_time: float = 0.0
var acid_tick_timer: float = 0.0
var acid_damage_per_tick: float = 0.0
var acid_tick_interval: float = 0.5
var acid_in_puddle: bool = false
var acid_puddle_count: int = 0
var _acid_color_applied: = false

var petrol_in_puddle: bool = false
var petrol_malus: float = 0.0
var petrol_puddle_count: int = 0




onready var _life_bar_transform: = $LifeBarTransform as RemoteTransform2D
onready var _animation_node: Node = $Animation / Sprite

func _ready() -> void :
	match RunData.current_zone:
		1:
			animation_idle = "idle_swim"
			animation_move = "move_swim"
			animation_landing = "landing_swim"
			_running_smoke.queue_free()
			_running_smoke = $SwimmingBubble
			step_sounds = swim_sounds
		_:
			animation_idle = "idle"
			animation_move = "move"
			animation_landing = "landing"
			$SwimmingBubble.queue_free()
	_animation_player.play(animation_idle)

	var pickup_range = RunData.get_player_effect(Keys.pickup_range_hash, player_index)
	_item_attract_area.apply_pickup_range_effect(pickup_range)

	_chal_medicine_value = ChallengeService.get_chal(ChallengeService.chal_medicine_hash).value

	_hit_protection = RunData.get_player_effect(Keys.hit_protection_hash, player_index)

	_running_smoke.stop()

	if RunData.invulnerable:
		disable_hurtbox()

	if DebugService.invisible:
		visible = false

	set_hp_regen_timer_value()

	var init_triggers = true
	init_exploding_stats(init_triggers)

	if RunData.get_player_effect(Keys.lose_hp_per_second_hash, player_index) > 0:
		_lose_health_timer.start()

	if RunData.get_player_effect(Keys.temp_stats_per_interval_hash, player_index).size() > 0:
		_one_second_timer.start()

	var alien_eyes_effect = RunData.get_player_effect(Keys.alien_eyes_hash, player_index)
	if alien_eyes_effect.size() > 0:
		_alien_eyes_timer = Timer.new()
		_alien_eyes_timer.wait_time = alien_eyes_effect[3]
		var _alien_eyes = _alien_eyes_timer.connect("timeout", self, "on_alien_eyes_timeout")
		add_child(_alien_eyes_timer)
		_alien_eyes_timer.start()

		
		

		
		
		
		

		
		
		
		
		
			
			

	update_highlight()
	init_effect_behaviors()


func init(zone_min_pos: Vector2, zone_max_pos: Vector2, p_players_ref: Array = [], entity_spawner_ref = null) -> void :
	.init(zone_min_pos, zone_max_pos, p_players_ref, entity_spawner_ref)

	var effects = RunData.get_player_effects(player_index)
	if effects.has(Keys.stat_jellyshield_count_hash):
		var jellyshield_count = effects[Keys.stat_jellyshield_count_hash]
		for i in range(jellyshield_count):
			var args = EntitySpawner.SpawnEntityArgs.new(global_position, - 1)
			args.player_index = player_index
			var jellyshield = _entity_spawner_ref.spawn_entity(jellyshield_scene, args)
			jellyshield.init_trajectory(i, jellyshield_count, self)
			jellyshields.push_back(jellyshield)



func respawn() -> void :
	assert (false, "Players can't be respawned")


func init_effect_behaviors() -> void :
	assert (effect_behaviors.get_child_count() == 0, "init_effect_behaviors should only be called once")
	for effect_behavior_data in EffectBehaviorService.player_effect_behaviors:
		var effect_behavior = effect_behavior_data.scene.instance().init(self)
		if effect_behavior.should_add_on_spawn():
			effect_behaviors.add_child(effect_behavior)
		else:
			effect_behavior.queue_free()


func update_animation(movement: Vector2) -> void :

	check_not_moving_stats(movement)
	check_moving_stats(movement)

	if movement.x > 0:
		_shadow.scale.x = abs(_shadow.scale.x)
		for sprite in _sprites:
			sprite.scale.x = abs(sprite.scale.x)
	elif movement.x < 0:
		_shadow.scale.x = - abs(_shadow.scale.x)
		for sprite in _sprites:
			sprite.scale.x = - abs(sprite.scale.x)

	if _animation_player.current_animation == animation_idle:
		_animation_player.playback_speed = 1
	elif _animation_player.current_animation == animation_move:
		_animation_player.playback_speed = get_move_speed() / stats.speed

	if _animation_player.current_animation == animation_idle and movement != Vector2.ZERO:
		_animation_player.play(animation_move)
		_running_smoke.emit()
	elif _animation_player.current_animation == animation_move and movement == Vector2.ZERO:
		_animation_player.play(animation_idle)
		_running_smoke.stop()

func get_move_speed() -> float:
	return max(0.0, (current_stats.speed + bonus_speed + decaying_bonus_speed) / (1.0 + petrol_malus))

func check_not_moving_stats(movement: Vector2) -> void :
	assert ( not dead)
	var stat_changed = false
	var temp_stats_while_not_moving = RunData.get_player_effect(Keys.temp_stats_while_not_moving_hash, player_index)
	if not not_moving_bonuses_applied and temp_stats_while_not_moving.size() > 0 and movement.x == 0 and movement.y == 0:
		not_moving_bonuses_applied = true

		_not_moving_timer.start()

		for temp_stat in temp_stats_while_not_moving:
			assert (temp_stat[0] is int)
			if temp_stat[0] != Keys.percent_materials_hash:
				TempStats.add_stat(temp_stat[0], temp_stat[1], player_index)
				stat_changed = true

	elif not_moving_bonuses_applied and (movement.x != 0 or movement.y != 0):
		not_moving_bonuses_applied = false

		_not_moving_timer.stop()

		for temp_stat in temp_stats_while_not_moving:
			assert (temp_stat[0] is int)
			if temp_stat[0] != Keys.percent_materials_hash:
				TempStats.remove_stat(temp_stat[0], temp_stat[1], player_index)
				stat_changed = true

	if stat_changed:
		LinkedStats.reset_player(player_index)


func check_moving_stats(movement: Vector2) -> void :
	assert ( not dead)
	var temp_stats_while_moving = RunData.get_player_effect(Keys.temp_stats_while_moving_hash, player_index)
	if not moving_bonuses_applied and temp_stats_while_moving.size() > 0 and (movement.x != 0 or movement.y != 0):
		moving_bonuses_applied = true

		_moving_timer.start()

		for temp_stat in temp_stats_while_moving:
			assert (temp_stat[0] is int)
			if temp_stat[0] != Keys.percent_materials_hash:
				TempStats.add_stat(temp_stat[0], temp_stat[1], player_index)

	elif moving_bonuses_applied and movement.x == 0 and movement.y == 0:
		moving_bonuses_applied = false

		_moving_timer.stop()

		for temp_stat in temp_stats_while_moving:
			assert (temp_stat[0] is int)
			if temp_stat[0] != Keys.percent_materials_hash:
				TempStats.remove_stat(temp_stat[0], temp_stat[1], player_index)


func reset_weapons_cd() -> void :
	for weapon in current_weapons:
		if is_instance_valid(weapon):
			weapon.reset_cooldown()


func disable_hurtbox() -> void :
	_hurtbox.disable()


func enable_hurtbox() -> void :
	_hurtbox.enable()


func disable_gold_pickup() -> void :
	_item_attract_area.set_collision_mask_bit(6, false)
	_item_pickup_area.set_collision_mask_bit(6, false)


func get_nb_weapons() -> int:
	return current_weapons.size()


func get_remote_transform() -> RemoteTransform2D:
	return $RemoteTransform2D as RemoteTransform2D


func get_life_bar_remote_transform() -> RemoteTransform2D:
	return _life_bar_transform


func get_damage_value(dmg_value: int, _from_player_index: int, armor_applied: = true, dodgeable: = true, _is_crit: = false, _hitbox: Hitbox = null, _is_burning: = false) -> Unit.GetDamageValueResult:
	var result: = Unit.GetDamageValueResult.new()
	if dodgeable and randf() < current_stats.dodge:
		result.value = 0
		result.dodged = true
	elif _hit_protection > 0:
		result.value = 0
		result.protected = true
		_hit_protection -= 1
	else:
		var armor_coef = RunData.get_armor_coef(current_stats.armor)
		result.value = max(1, round(dmg_value * armor_coef)) as int if armor_applied else dmg_value
	return result


func apply_items_effects() -> void :

	
	var weapons = RunData.get_player_weapons_ref(player_index)
	for i in weapons.size():
		add_weapon(weapons[i], i)

	RunData.sort_appearances()
	var appearances_behind = []

	
	for appearance in RunData.get_player_appearances(player_index):
		var item_sprite = Sprite.new()
		item_sprite.texture = appearance.get_sprite()
		if appearance.position == ItemAppearanceData.Position.LEG_LEFT:
			$"%LegR".get_child(0).add_child(item_sprite)
			item_sprite.global_position = _animation_node.global_position
		elif appearance.position == ItemAppearanceData.Position.LEG_RIGHT:
			$"%LegL".get_child(0).add_child(item_sprite)
			item_sprite.global_position = _animation_node.global_position
		else:
			_animation_node.add_child(item_sprite)

		if appearance.depth < - 1:
			appearances_behind.push_back(item_sprite)

		_item_appearances.push_back(item_sprite)

	var popped = appearances_behind.pop_back()

	while popped != null:
		popped.show_behind_parent = true
		_animation_node.move_child(popped, 0)
		popped = appearances_behind.pop_back()

	_sprites = $Animation.get_children()

	
	update_player_stats(true)


func update_player_stats(reset_current_health: = false) -> void :
	var old_max_health = max_stats.health

	max_stats.health = RunData.get_player_max_health(player_index)
	max_stats.speed = stats.speed * (1 + (Utils.get_capped_stat(Keys.stat_speed_hash, player_index) / 100.0)) as float
	max_stats.armor = Utils.get_stat(Keys.stat_armor_hash, player_index) as int
	max_stats.dodge = Utils.get_capped_stat(Keys.stat_dodge_hash, player_index) / 100.0

	init_exploding_stats()

	current_stats.copy(max_stats, false)

	if reset_current_health:
		if RunData.get_player_effect(Keys.no_cure_between_wave_hash, player_index) == 0:
			current_stats.health = max_stats.health
		else:
			current_stats.health = _get_health_kept_between_waves()

	if not reset_current_health and old_max_health < max_stats.health:
		var increased_health: int = max_stats.health - old_max_health
		current_stats.health += increased_health

	if old_max_health != max_stats.health:
		emit_signal("health_updated", self, current_stats.health, max_stats.health)

	check_hp_regen()


func _get_health_kept_between_waves() -> int:
	var player_data = RunData.players_data[player_index]

	if RunData.current_wave <= 1:
		return max_stats.health

	var max_health_gained: = 0

	if player_data.max_health_end_of_wave > 0:
		max_health_gained = int(max(0, max_stats.health - player_data.max_health_end_of_wave))

	return int(min(max_stats.health, player_data.current_health + max_health_gained))


func add_weapon(weapon: WeaponData, pos: int) -> void :
	var instance = weapon.scene.instance()

	instance.weapon_pos = pos
	instance.stats = weapon.stats.duplicate()
	instance.weapon_id = weapon.weapon_id
	instance.weapon_id_hash = weapon.get_weapon_id_hash()
	instance.tier = weapon.tier
	instance.weapon_sets = weapon.sets
	instance.is_cursed = weapon.is_cursed
	instance.connect("tracked_value_updated", weapon, "on_tracked_value_updated")
	instance.connect("tracked_value_set", weapon, "on_tracked_value_set")
	instance.connect("wanted_to_break", self, "on_weapon_wanted_to_break")
	instance.connect("wanted_to_spawn_structure", self, "on_weapon_wanted_to_spawn_structure")

	for effect in weapon.effects:
		instance.effects.push_back(effect.duplicate())

	_weapons_container.add_child(instance)
	instance.global_position = position
	current_weapons.push_back(instance)
	_weapons_container.update_weapons_positions(current_weapons)


func on_weapon_wanted_to_spawn_structure(structure_effect: Resource, spawn_position: Vector2) -> void :
	if _entity_spawner_ref == null or structure_effect.scene == null:
		return

	var pos = _entity_spawner_ref.get_spawn_pos_in_area(spawn_position, 200)
	var queue = _entity_spawner_ref.queues_to_spawn_structures[player_index]
	var request: = SpawnRequest.new(EntityType.STRUCTURE, structure_effect.scene, pos)
	request.data = structure_effect
	queue.push_back(request)


func on_weapon_wanted_to_break(weapon: Weapon, gold_dropped: int) -> void :

	if not current_weapons.has(weapon):
		return

	emit_signal("wanted_to_spawn_gold", gold_dropped, weapon.global_position, 300)

	var dlc_data = ItemService.get_dlc_data_by_id("primal_dread")
	if dlc_data != null:
		var weapon_data: WeaponData = RunData.get_player_weapons_ref(player_index)[weapon.weapon_pos]
		dlc_data.refund_weapon_meca_parts(weapon_data, player_index)

	var _r = RunData.remove_weapon_by_index(weapon.weapon_pos, player_index)

	current_weapons.erase(weapon)

	for current_weapon in current_weapons:
		if current_weapon.weapon_pos > weapon.weapon_pos:
			current_weapon.weapon_pos -= 1

	SoundManager.play(Utils.get_rand_element(WeaponService.breaking_sounds), - 15, 0.1, true)

	weapon.queue_free()

func uses_materials_as_health() -> bool:
	return RunData.get_player_effect(Keys.materials_as_health_hash, player_index) > 0


func _take_materials_damage(value: int) -> bool:
	if value <= 0:
		return false

	RunData.remove_gold(value, player_index)

	return RunData.get_player_gold(player_index) <= 0


func absorb_lethal_damage_with_materials(overflow: int) -> bool:
	if RunData.get_player_effect(Keys.damage_taken_on_materials_hash, player_index) <= 0:
		return false

	if RunData.get_player_gold(player_index) <= 0:
		return false

	RunData.remove_gold(overflow, player_index)

	return RunData.get_player_gold(player_index) > 0


func take_damage(value: int, args: TakeDamageArgs) -> Array:
	if dead:
		return [0, 0, false]

	check_chal_jellyshield(args)

	var hitbox = args.hitbox
	var dodgeable = args.dodgeable
	var bypass_invincibility = args.bypass_invincibility

	if hitbox and hitbox.is_healing:
		var _healed = on_healing_effect(value, hitbox.damage_tracking_key_hash)
		return [0, 0, false]

	if _invincibility_timer.is_stopped() or bypass_invincibility:

		var dmg_value_result = get_damage_value(value, args.from_player_index, args.armor_applied, dodgeable, false, hitbox, args.is_burning)
		var full_dmg_value = dmg_value_result.value
		var is_dodge = dmg_value_result.dodged
		var is_protected = dmg_value_result.protected

		var dmg_taken: = 0
		var lethal_overflow: = 0
		var materials_depleted: = false

		if uses_materials_as_health():
			dmg_taken = int(clamp(full_dmg_value, 0, RunData.get_player_gold(player_index)))
			materials_depleted = _take_materials_damage(full_dmg_value)
		else:
			dmg_taken = clamp(full_dmg_value, 0, current_stats.health)
			lethal_overflow = max(0, full_dmg_value - current_stats.health) as int
			current_stats.health = max(0.0, current_stats.health - full_dmg_value) as int
			emit_signal("health_updated", self, current_stats.health, max_stats.health)

		if dodgeable:
			disable_hurtbox()
			_invincibility_timer.start(get_iframes(dmg_taken))

		var sound = Utils.get_rand_element(hurt_sounds)
		if is_dodge:
			sound = Utils.get_rand_element(dodge_sounds)

			var dmg_on_dodge_effect = RunData.get_player_effect(Keys.dmg_on_dodge_hash, player_index)
			if dmg_on_dodge_effect.size() > 0 and hitbox != null and is_instance_valid(hitbox.from):
				var total_dmg_to_deal = 0
				for dmg_on_dodge in dmg_on_dodge_effect:
					if randf() >= dmg_on_dodge[2] / 100.0:
						continue
					assert (dmg_on_dodge[0] is int)
					var dmg_from_stat = max(1, (dmg_on_dodge[1] / 100.0) * Utils.get_stat(dmg_on_dodge[0], player_index))
					var dmg = WeaponService.apply_damage_bonus(dmg_from_stat, player_index) as int
					total_dmg_to_deal += dmg
				
				_dodge_damage_args._init(player_index)
				var dodge_dmg_dealt = hitbox.from.take_damage(total_dmg_to_deal, _dodge_damage_args)
				RunData.add_tracked_value(player_index, Keys.item_riposte_hash, dodge_dmg_dealt[1])

			var heal_on_dodge_effect = RunData.get_player_effect(Keys.heal_on_dodge_hash, player_index)
			if heal_on_dodge_effect.size() > 0:
				var total_to_heal = 0
				for heal_on_dodge in heal_on_dodge_effect:
					if randf() < heal_on_dodge[2] / 100.0:
						total_to_heal += heal_on_dodge[1]
				var _healed = on_healing_effect(total_to_heal, Keys.item_adrenaline_hash, false)

			var temp_stats_on_dodge_effect = RunData.get_player_effect(Keys.temp_stats_on_dodge_hash, player_index)
			for temp_stat_on_hit in temp_stats_on_dodge_effect:
				TempStats.add_stat(temp_stat_on_hit[0], temp_stat_on_hit[1], player_index)

		if dmg_taken > 0:
			flash()
			_attract_nearby_consumables()

			var explode_on_hit_effects = RunData.get_player_effect(Keys.explode_on_hit_hash, player_index)
			var explode_when_below_hp_effects = RunData.get_player_effect(Keys.explode_when_below_hp_hash, player_index)
			var nb_explosions = explode_on_hit_effects.size() + explode_when_below_hp_effects.size()

			var die_in_one_hit = RunData.get_player_effect(Keys.die_in_one_hit_hash, player_index)
			if die_in_one_hit > 0:
				current_stats.health = 0
				emit_signal("health_updated", self, current_stats.health, max_stats.health)

			for effect in explode_on_hit_effects:
				explode(_explode_on_hit_stats[effect], effect, nb_explosions)

			for effect in explode_when_below_hp_effects:
				if current_stats.health <= max_stats.health * (effect.hp_threshold / 100.0) and _explode_when_below_hp_triggers[effect] > 0:
					explode(_explode_when_below_hp_stats[effect], effect, nb_explosions)
					_explode_when_below_hp_triggers[effect] -= 1

			if not _slow_time_when_below_hp_triggered:
				for slow_time_effect in RunData.get_player_effect(Keys.slow_time_when_below_hp_hash, player_index):
					if current_stats.health <= max_stats.health * (slow_time_effect[2] / 100.0):
						EntityService.slow_enemy_time(1.0 - slow_time_effect[0] / 100.0, slow_time_effect[1])
						_slow_time_when_below_hp_triggered = true

			var temp_stats_on_hit_effect = RunData.get_player_effect(Keys.temp_stats_on_hit_hash, player_index)

			for temp_stat_on_hit in temp_stats_on_hit_effect:
				TempStats.add_stat(temp_stat_on_hit[0], temp_stat_on_hit[1], player_index)

			if RunData.get_player_effect_bool(Keys.time_shift_on_hit_hash, player_index):
				_start_time_shift()

			release_spines_on_hit()

			if _health_regen_timer.is_stopped():
				_health_regen_timer.start()

			for stat in _remove_temp_stats_on_hit:
				var stat_value: int = _remove_temp_stats_on_hit[stat]
				TempStats.remove_stat(stat, stat_value, player_index)
				_remove_temp_stats_on_hit[stat] = 0

			
			var decaying_stats_on_hit_effects = RunData.get_player_effect(Keys.decaying_stats_on_hit_hash, player_index)
			for decaying_stats_on_hit_effect in decaying_stats_on_hit_effects:
				var decaying_stat_name = decaying_stats_on_hit_effect[0]
				var decaying_stat_value = decaying_stats_on_hit_effect[1]
				var decaying_stat_duration = decaying_stats_on_hit_effect[2]
				_start_decaying_stats_effect_timer(_decaying_stats_on_hit, decaying_stat_name, decaying_stat_value, decaying_stat_duration)

		SoundManager2D.play(sound, global_position, 0, 0.2, true)


		if materials_depleted or (current_stats.health <= 0 and not absorb_lethal_damage_with_materials(lethal_overflow)):
			_die_args_unit.from = args.from
			_die_args_unit.knockback_vector = Vector2.ZERO
			_die_args_unit.cleaning_up = false
			_die_args_unit.enemy_killed_by_player = false
			_die_args_unit.killed_by_player_index = - 1
			_die_args_unit.killing_blow_dmg_value = 0
			_die_args_unit.is_burning = false
			_die_args_unit.is_bullet_hell = false
			die(_die_args_unit)



		emit_signal(
			"took_damage", 
			self, 
			full_dmg_value, 
			Vector2.ZERO, 
			false, 
			is_dodge, 
			is_protected, 
			false, 
			args, 
			HitType.NORMAL, 
			false
		)

		return [full_dmg_value, dmg_taken, is_dodge]

	return [0, 0, false]

func check_chal_jellyshield(args: TakeDamageArgs):
	if not ChallengeService.is_challenge_completed(ChallengeService.chal_jellyshield_hash):
		if args.hitbox != null and args.hitbox.get_parent() is Projectile:
			_chal_jellyshield += 1
			if _chal_jellyshield >= ChallengeService.get_chal(ChallengeService.chal_jellyshield_hash).value:
				ChallengeService.complete_challenge(ChallengeService.chal_jellyshield_hash)

func explode(stats: WeaponStats, effect: ExplodingEffect, nb_explosions: int) -> void :

	if not Utils.get_chance_success(effect.chance):
		return

	_explode_args_player.pos = Utils.get_random_offset_position(global_position, (nb_explosions - 1) * 20)
	_explode_args_player.damage = stats.damage + effect.get_additional_scaling_damage(player_index)
	_explode_args_player.accuracy = stats.accuracy
	_explode_args_player.crit_chance = stats.crit_chance
	_explode_args_player.crit_damage = stats.crit_damage
	_explode_args_player.burning_data = stats.burning_data
	_explode_args_player.scaling_stats = stats.scaling_stats
	_explode_args_player.from_player_index = player_index
	_explode_args_player.damage_tracking_key_hash = effect.tracking_key_hash

	if stats.shooting_sounds.size() > 0:
		SoundManager2D.play(Utils.get_rand_element(stats.shooting_sounds), global_position, stats.sound_db_mod, 0.2, true)

	var _inst = WeaponService.explode(effect, _explode_args_player)


func get_iframes(damage_taken: float) -> float:
	var pct_dmg_taken = (damage_taken / max_stats.health)

	var min_iframes = MIN_IFRAMES / (max(1.0, RunData.get_endless_factor()))
	var max_iframes = MAX_IFRAMES / (max(1.0, RunData.get_endless_factor()))

	var iframes = clamp((pct_dmg_taken * max_iframes) / 0.15, min_iframes, max_iframes)



	return iframes


func check_hp_regen() -> void :
	set_hp_regen_timer_value()

	var stat_hp_regeneration = Utils.get_stat(Keys.stat_hp_regeneration_hash, player_index)
	if RunData.get_player_effect(Keys.torture_hash, player_index) <= 0 and stat_hp_regeneration <= 0:
		_health_regen_timer.stop()
	elif _health_regen_timer.is_stopped() and current_stats.health < max_stats.health and not cleaning_up:
		_health_regen_timer.start()


func set_hp_regen_timer_value() -> void :
	if RunData.get_player_effect(Keys.torture_hash, player_index) > 0:
		_health_regen_timer.wait_time = 1
		return

	var stat_hp_regeneration = Utils.get_stat(Keys.stat_hp_regeneration_hash, player_index)
	_health_regen_timer.wait_time = RunData.get_hp_regeneration_timer(stat_hp_regeneration as int)


func play_step_sound() -> void :
	if DebugService.invisible:
		return

	SoundManager.play(Utils.get_rand_element(step_sounds), - 6, 0.1)


func land() -> void :
	_animation_player.playback_speed = 1
	_animation_player.play(animation_landing)

	
	var animation_node = $Animation / Sprite
	var parachute: Node = parachute_scene.instance()
	animation_node.add_child(parachute)
	parachute._play(RunData.current_zone == 1)

	yield(_animation_player, "animation_finished")
	_animation_player.play(animation_idle)
	_animation_player.play(animation_idle)


func die(args: Entity.DieArgs = Utils.default_die_args) -> void :
	.die(args)

	for weapon in current_weapons:
		weapon.disable_hitbox()
		weapon.disable_target_tracking()
	Utils.disable_node(_weapons_container)

	highlight.hide()
	_legs.queue_free()
	_shadow.queue_free()
	_running_smoke.queue_free()
	for appearance in _item_appearances:
		appearance.queue_free()

	for jellyshield in jellyshields:
		jellyshield.queue_free()
	jellyshields.clear()

	_item_attract_area.monitoring = false
	_item_pickup_area.monitoring = false

	TempStats.reset_player(player_index)
	_clean_up()


func won() -> void :
	if not dead:
		yield(get_tree().create_timer(0.25), "timeout")
		_animation_player.playback_speed = 1
		_animation_player.play("won")
		yield(get_tree().create_timer(1.0), "timeout")

		var starship_beam: CPUParticles2D = starship_beam_scene.instance()
		add_child(starship_beam)
		var tween: Tween = starship_beam.get_node("Tween")
		tween.interpolate_property(starship_beam, "modulate", Color(1, 1, 1, 0), Color(1, 1, 1, 1), 0.1)
		tween.start()
	else:
		yield(get_tree().create_timer(0.25), "timeout")
		run_won_screen()



func dance() -> void :
	_animation_player.playback_speed = 1
	_animation_player.play("dance", 0.1)


func death_animation_finished() -> void :
	
	
	pass


func _physics_process(delta: float) -> void :
	
	var loop_count: = _health_regen_timer.try_loop(delta)
	if loop_count > 0:
		on_health_regen(loop_count)

	update_acid_damage(delta)
	update_petrol_effect()
	update_being_in_puddle()


func on_room_cleanup() -> void :
	
	
	
	if dead:
		return
	_running_smoke.stop()
	_animation_player.play(animation_idle)
	_clean_up()


func on_health_regen(loop_count: int) -> void :

	var bonus_hp_regen_effects = RunData.get_player_effect(Keys.hp_regen_bonus_hash, player_index)

	var hp_regen_val = _hp_regen_val

	if bonus_hp_regen_effects.size() > 0:
		var multiplier = 0
		for effect in bonus_hp_regen_effects:
			if current_stats.health < max_stats.health * (effect[1] / 100.0):
				multiplier += effect[0]
		hp_regen_val = _hp_regen_val * (1.0 + multiplier)

	var torture_effect = RunData.get_player_effect(Keys.torture_hash, player_index)
	var base_val = torture_effect if torture_effect > 0 else hp_regen_val
	base_val *= loop_count
	var value = min(base_val, max_stats.health - current_stats.health)

	if value < 0: value = 0
	var _healed = on_healing_effect(value, Keys.empty_hash, torture_effect > 0)

	if current_stats.health >= max_stats.health:
		_health_regen_timer.stop()


func on_damage_effect(value: int, armor_applied: bool, dodgeable: bool, from = null) -> void :
	_take_damage_args.armor_applied = armor_applied
	_take_damage_args.dodgeable = dodgeable
	_take_damage_args.from = from
	var _dmg_taken = take_damage(value, _take_damage_args)


func on_lifesteal_effect(value: int) -> void :
	if _lifesteal_timer.is_stopped():
		_lifesteal_timer.start()
		var _healed = on_healing_effect(value)


func on_healing_effect(value: int, tracking_key: int = Keys.empty_hash, from_torture: bool = false) -> int:

	var actual_value = min(value, max_stats.health - current_stats.health)
	var value_healed = heal(actual_value, from_torture)

	if value_healed > 0:
		SoundManager.play(Utils.get_rand_element(hp_regen_sounds), get_heal_db(), 0.1)
		emit_signal("health_updated", self, current_stats.health, max_stats.health)
		emit_signal("healed", actual_value, player_index)

		if tracking_key != Keys.empty_hash:
			RunData.add_tracked_value(player_index, tracking_key, value_healed)

	return value_healed


func on_heal_over_time_effect(total_healing: int, duration: int) -> void :
	var interval: = float(duration) / total_healing

	for i in range(1, total_healing + 1):
		var timer: SceneTreeTimer = get_tree().create_timer(interval * i, false)
		var _hot_error: = timer.connect("timeout", self, "on_heal_over_time_timer_timeout")


func on_heal_over_time_timer_timeout() -> void :
	var _e = on_healing_effect(1)


func get_heal_db() -> float:
	if _health_regen_timer.wait_time < 2.5:
		return - 10.0
	elif _health_regen_timer.wait_time < 1.0:
		return - 15.0
	else:
		return 0.0


func heal(value: int, is_from_torture: bool = false) -> int:
	if dead or RunData.get_player_effect_bool(Keys.no_heal_hash, player_index):
		return 0

	
	
	var value_healed = 0
	if RunData.get_player_effect(Keys.torture_hash, player_index) <= 0 or is_from_torture or cleaning_up:
		current_stats.health += value
		value_healed = value

	_total_healed_this_wave += value_healed

	if _total_healed_this_wave >= _chal_medicine_value and not _chal_medicine_completed:
		_chal_medicine_completed = true
		ChallengeService.complete_challenge(ChallengeService.chal_medicine_hash)

	return value_healed




func release_spines_on_hit() -> void :
	var spines_effects = RunData.get_player_effect(Keys.spines_on_hit_hash, player_index)
	if spines_effects.empty():
		return

	var chance: = 0.0
	for effect in spines_effects:
		chance += effect.chance

	if not Utils.get_chance_success(chance):
		return

	var effect = spines_effects[0]
	var spine_stats = WeaponService.init_ranged_stats(effect.weapon_stats, player_index, true)

	var args: = WeaponServiceSpawnProjectileArgs.new()
	args.effects = effect.projectile_effects
	args.from_player_index = player_index
	args.damage_tracking_key_hash = Keys.item_infected_skin_hash

	for i in effect.value:
		var direction = (2 * PI / effect.value) * i
		var _projectile = WeaponService.manage_special_spawn_projectile(
			self, 
			spine_stats, 
			direction, 
			false, 
			_entity_spawner_ref, 
			self, 
			args
		)


func init_exploding_stats(init_triggers: bool = false) -> void :
	var explode_on_hit = RunData.get_player_effect(Keys.explode_on_hit_hash, player_index)
	var explode_when_below_hp = RunData.get_player_effect(Keys.explode_when_below_hp_hash, player_index)
	if explode_on_hit.empty() and explode_when_below_hp.empty():
		return
	for effect in explode_on_hit:
		var args: = WeaponServiceInitStatsArgs.new()
		args.effects = [ExplodingEffect.new()]
		_explode_on_hit_stats[effect] = WeaponService.init_base_stats(effect.stats, player_index, args)
	for effect in explode_when_below_hp:
		var args: = WeaponServiceInitStatsArgs.new()
		args.effects = [ExplodingEffect.new()]
		_explode_when_below_hp_stats[effect] = WeaponService.init_base_stats(effect.stats, player_index, args)
		if init_triggers:
			_explode_when_below_hp_triggers[effect] = 1




func _clean_up() -> void :
	assert ( not cleaning_up)
	cleaning_up = true
	_can_move = false
	_current_movement = Vector2.ZERO
	for timer in [
		_health_regen_timer, 
		_lose_health_timer, 
		_moving_timer, 
		_not_moving_timer, 
		_invincibility_timer, 
		_one_second_timer, 
		_boost_timer, 
		_shift_timer, 
	]:
		timer.stop()
		timer.paused = true

	if _alien_eyes_timer:
		_alien_eyes_timer.stop()
		_alien_eyes_timer.paused = true
	set_physics_process(false)
	disable_hurtbox()


func _on_InvincibilityTimer_timeout() -> void :
	if not cleaning_up:
		enable_hurtbox()


func _on_LoseHealthTimer_timeout() -> void :
	_take_damage_args.dodgeable = false
	_take_damage_args.armor_applied = false
	_take_damage_args.bypass_invincibility = true
	_take_damage_args.from = self
	var lose_hp_per_second = RunData.get_player_effect(Keys.lose_hp_per_second_hash, player_index)
	var _dmg_taken = take_damage(lose_hp_per_second, _take_damage_args)


func on_alien_eyes_available(instance: Node) -> void :
	if not cleaning_up:
		Utils.get_scene_node().call_deferred("remove_child", instance)
		
		
	else:
		instance.queue_free()

func on_alien_eyes_timeout() -> void :
	var alien_eyes_effect = RunData.get_player_effect(Keys.alien_eyes_hash, player_index)

	var alien_stats = WeaponService.init_ranged_stats(alien_eyes_effect[1], player_index, true)

	SoundManager.play(Utils.get_rand_element(alien_sounds), 0, 0.1)

	for i in alien_eyes_effect[0]:
		var direction = (2 * PI / alien_eyes_effect[0]) * i

		var auto_target_enemy: bool = alien_eyes_effect[2]
		

		
		
		
		
		
		
		

		var args: = WeaponServiceSpawnProjectileArgs.new()
		args.damage_tracking_key_hash = Keys.item_alien_eyes_hash
		
		args.from_player_index = player_index
		var _projectile = WeaponService.manage_special_spawn_projectile(
			self, 
			alien_stats, 
			direction, 
			auto_target_enemy, 
			_entity_spawner_ref, 
			self, 
			args
		)


func update_highlight():
	if dead: return

	var value = ProgressData.settings.character_highlighting
	if RunData.is_coop_run:
		var highlight_color = CoopService.get_player_color(player_index)
		highlight_color.a = 1.0 if value else 0.7
		highlight.modulate = highlight_color
		highlight.show()
	else:
		highlight.visible = value
		highlight.modulate = Utils.HIGHLIGHT_COLOR


func update_weapon_highlighting() -> void :
	for weapon in current_weapons:
		weapon.update_highlighting()


func on_consumable_picked_up(consumable_data: ConsumableData) -> void :
	
	var consumable_stats_while_max_effect = RunData.get_player_effect(Keys.consumable_stats_while_max_hash, player_index)

	if consumable_stats_while_max_effect.size() > 0 and current_stats.health >= max_stats.health:
		var max_consumable_stats_gained_this_wave = RunData.max_consumable_stats_gained_this_wave[player_index]
		for i in consumable_stats_while_max_effect.size():
			var stat = consumable_stats_while_max_effect[i]
			
			var has_max = stat.size() > 2
			var reached_max = has_max and max_consumable_stats_gained_this_wave[i][2] >= stat[2]
			if not has_max or not reached_max:
				var value_gained: int = stat[1]
				if has_max:
					value_gained = int(min(value_gained, stat[2] - max_consumable_stats_gained_this_wave[i][2]))
				RunData.add_stat(stat[0], value_gained, player_index)
				assert (stat[0] is int)
				if stat[0] == Keys.stat_max_hp_hash:
					RunData.add_tracked_value(player_index, Keys.item_extra_stomach_hash, value_gained)
				if has_max:
					max_consumable_stats_gained_this_wave[i][2] += value_gained

	
	var decaying_stats_on_consumable_effects = RunData.get_player_effect(Keys.decaying_stats_on_consumable_hash, player_index)
	for decaying_stats_on_consumable_effect in decaying_stats_on_consumable_effects:
		var decaying_stat_name = decaying_stats_on_consumable_effect[0]
		var decaying_stat_value = decaying_stats_on_consumable_effect[1]
		var decaying_stat_duration = decaying_stats_on_consumable_effect[2]
		_start_decaying_stats_effect_timer(_decaying_stats_on_consumable, decaying_stat_name, decaying_stat_value, decaying_stat_duration)

	
	if not cleaning_up and current_stats.health >= max_stats.health:
		var consumable_temp_stats_while_max_effect = RunData.get_player_effect(Keys.temp_consumable_stats_while_max_hash, player_index)
		for stat in consumable_temp_stats_while_max_effect:
			
			
			TempStats.add_stat(stat[0], stat[1], player_index)

		
		if not Utils.is_on_console():
			if player_index == 0 and consumable_data.my_id_hash == Keys.consumable_fruit_hash:
				ProgressData.increment_stat("fruit_eaten_full_hp")
				ChallengeService.try_complete_challenge(ChallengeService.chal_fruit_basket_hash, ProgressData.data.fruit_eaten_full_hp)

	if consumable_data.my_id_hash == Keys.consumable_mutation_fruit_hash and not RunData.is_meca_only(player_index):
		RunData.players_data[player_index].pending_mutations += 1

	if consumable_data.my_id_hash == Keys.consumable_fruit_hash or consumable_data.my_id_hash == Keys.consumable_poisoned_fruit_hash:
		var stats_on_fruit_effects = RunData.get_player_effect(Keys.stats_on_fruit_hash, player_index)
		var stat_changed = false
		for stats_on_fruit_effect in stats_on_fruit_effects:
			
			
			
			var stat_value = stats_on_fruit_effect[1]

			if Utils.get_chance_success(stats_on_fruit_effect[2] / 100.0):
				assert (stats_on_fruit_effect[0] is int)
				RunData.add_stat(stats_on_fruit_effect[0], stat_value, player_index)
				RunData.add_tracked_value(player_index, Keys.character_druid_hash, stat_value)
				stat_changed = true

		if stat_changed:
			LinkedStats.reset_player(player_index)

	var player_data = RunData.players_data[player_index]
	player_data.consumables_picked_up_this_run += 1
	ChallengeService.try_complete_challenge(ChallengeService.chal_hungry_hash, player_data.consumables_picked_up_this_run)
	if RunData.current_wave <= 20:
		ChallengeService.try_complete_challenge(ChallengeService.chal_herbalist_hash, player_data.consumables_picked_up_this_run)


func _start_decaying_stats_effect_timer(stats_array: Array, stat_hash: int, stat_value: int, stat_duration: int) -> void :

	if cleaning_up:
		return

	
	for existing_stat in stats_array:
		if existing_stat["id"] == stat_hash and existing_stat["duration"] == stat_duration:
			
			existing_stat["timer"].time_left = stat_duration
			if existing_stat["value"] != stat_value:
				
				TempStats.remove_stat(stat_hash, existing_stat["value"], player_index)
				TempStats.add_stat(stat_hash, stat_value, player_index)
				existing_stat["value"] = stat_value
			return
	var timer: SceneTreeTimer = Utils.get_tree().create_timer(stat_duration, false)
	var stat_item: = {"id": stat_hash, "timer": timer, "value": stat_value, "duration": stat_duration}
	stats_array.push_back(stat_item)
	TempStats.add_stat(stat_hash, stat_value, player_index)
	LinkedStats.reset_player(player_index)
	var _error = timer.connect("timeout", self, "_on_decaying_stats_timer_timeout", [stat_item, stats_array])


func _on_decaying_stats_timer_timeout(stat_item: Dictionary, stats_array: Array) -> void :

	if cleaning_up:
		return

	TempStats.remove_stat(stat_item["id"], stat_item["value"], player_index)
	stats_array.erase(stat_item)
	LinkedStats.reset_player(player_index)


func _attract_nearby_consumables() -> void :
	if not _item_attract_area.monitoring: return

	for area in _item_attract_area.get_overlapping_areas():
		if not area is Consumable:
			continue
		
		if area.attracted_by == null and area.consumable_data and can_attract_consumable_data(area.consumable_data):
			area.attracted_by = self
			area.set_physics_process(true)

func can_attract_consumable_data(consumable_data: ConsumableData) -> bool:
	return consumable_data.my_id_hash != Keys.consumable_poisoned_fruit_hash and consumable_data.my_id_hash != Keys.consumable_meca_fruit_hash and consumable_data.my_id_hash != Keys.consumable_mutant_fruit_hash and RunData.can_pick_up_consumable(consumable_data, player_index)

func _on_ItemAttractArea_area_entered(item: Item) -> void :
	var is_heal: = item is Consumable and (item as Consumable).has_healing_effect()
	var is_gold: = not item is Consumable
	var should_attract_item: = (is_heal and current_stats.health < max_stats.health) or is_gold
	if not should_attract_item:
		return

	if should_attract_item and item.attracted_by == null:
		item.attracted_by = self
		item.set_physics_process(true)
	
	if is_gold and global_position.distance_squared_to(item.global_position) < global_position.distance_squared_to(item.attracted_by.global_position):
		item.attracted_by = self
		item.set_physics_process(true)


func _on_ItemPickupArea_area_entered(area: Area2D) -> void :
	if area is Consumable and not RunData.can_pick_up_consumable(area.consumable_data, player_index):
		if area.attracted_by == self:
			area.attracted_by = null
		return

	
	if area.attracted_by == null or area.attracted_by == self:
		area.pickup(player_index)


func _on_MovingTimer_timeout() -> void :
	assert ( not dead)
	handle_gold_stat(Keys.temp_stats_while_moving_hash)


func _on_NotMovingTimer_timeout() -> void :
	assert ( not dead)
	handle_gold_stat(Keys.temp_stats_while_not_moving_hash)


func handle_gold_stat(effect_key: int) -> void :
	for temp_stat in RunData.get_player_effect(effect_key, player_index):
		assert (temp_stat[0] is int)
		if temp_stat[0] == Keys.percent_materials_hash:
			var pct = temp_stat[1] / 100.0
			var val = pct * RunData.get_player_gold(player_index)
			var actual_val = max(1, abs(val))

			
			if temp_stat.size() >= 2:
				actual_val = min(actual_val, temp_stat[2])

			if val < 0.0:
				RunData.remove_gold(actual_val, player_index)
				RunData.emit_signal("stat_removed", Keys.stat_materials_hash, actual_val, - 15.0, player_index)
			else:
				RunData.add_gold(actual_val, player_index)
				RunData.emit_signal("stat_added", Keys.stat_materials_hash, actual_val, - 15.0, player_index)


func life_bar_effects() -> Dictionary:
	return {"hit_protection": _hit_protection}


func _on_OneSecondTimer_timeout() -> void :
	_one_second_timeouts += 1

	var effect: Array = RunData.get_player_effect(Keys.temp_stats_per_interval_hash, player_index)
	for sub_effect in effect:
		assert (sub_effect[0] is int)
		var stat_key: int = sub_effect[0]
		var value: int = sub_effect[1]
		var interval: int = sub_effect[2]
		var reset_on_hit: bool = sub_effect[3]

		if _one_second_timeouts % interval == 0:
			TempStats.add_stat(stat_key, value, player_index)

			if reset_on_hit == true:
				if _remove_temp_stats_on_hit.has(stat_key):
					_remove_temp_stats_on_hit[stat_key] += value
				else:
					_remove_temp_stats_on_hit[stat_key] = value


func _set_outlines(alpha: float = 1.0, desaturation: float = 0.0) -> void :
	._set_outlines(alpha, desaturation)
	for leg in _legs.get_children():
		var leg_sprite: Sprite = leg.get_node("Sprite")
		leg_sprite.material = get_non_flash_material()


func boost(boost_args: BoostArgs) -> void :
	if not can_be_boosted:
		return

	.boost(boost_args)
	_boost_max_hp_bonus = int(max_stats.health * (boost_args.hp_boost / 100.0))
	_boost_speed_bonus = boost_args.speed_boost
	_boost_attack_speed_bonus = boost_args.attack_speed_boost

	var max_health_before: int = RunData.get_player_max_health(player_index)
	TempStats.add_stat(Keys.stat_max_hp_hash, _boost_max_hp_bonus, player_index)
	current_stats.health += max(0, RunData.get_player_max_health(player_index) - max_health_before) as int
	emit_signal("health_updated", self, current_stats.health, max_stats.health)
	TempStats.add_stat(Keys.stat_speed_hash, _boost_speed_bonus, player_index)
	TempStats.add_stat(Keys.stat_attack_speed_hash, _boost_attack_speed_bonus, player_index)

	_boost_timer.start()


func boost_ended() -> void :
	.boost_ended()

	if cleaning_up:
		return

	TempStats.remove_stat(Keys.stat_max_hp_hash, _boost_max_hp_bonus, player_index)
	var max_health: int = RunData.get_player_max_health(player_index)
	if current_stats.health > max_health:
		current_stats.health = max_health
		emit_signal("health_updated", self, current_stats.health, max_stats.health)
	TempStats.remove_stat(Keys.stat_speed_hash, _boost_speed_bonus, player_index)
	TempStats.remove_stat(Keys.stat_attack_speed_hash, _boost_attack_speed_bonus, player_index)
	_boost_max_hp_bonus = 0
	_boost_speed_bonus = 0
	_boost_attack_speed_bonus = 0

func _start_time_shift() -> void :
	var enemy_slow_percent: int = RunData.get_player_effect(Keys.time_shift_on_hit_hash, player_index)

	if _shift_timer.is_stopped():
		for time_shift_stat in RunData.get_player_effect(Keys.time_shift_stats_hash, player_index):
			TempStats.add_stat(time_shift_stat[0], time_shift_stat[1], player_index)
			_time_shift_temp_stats.push_back([time_shift_stat[0], time_shift_stat[1]])

	EntityService.slow_enemy_time(1.0 - enemy_slow_percent / 100.0, _shift_timer.wait_time)
	_shift_timer.start()


func shift_ended() -> void :
	if cleaning_up:
		return

	for time_shift_stat in _time_shift_temp_stats:
		TempStats.remove_stat(time_shift_stat[0], time_shift_stat[1], player_index)

	_time_shift_temp_stats.clear()


func _on_BoostTimer_timeout() -> void :
	if not dead:
		boost_ended()
func _on_ShiftTimer_timeout() -> void :
	if not dead:
		shift_ended()
func run_won_screen() -> void :
	emit_signal("run_won_screen")

func apply_acid_dot(damage, interval, duration_after_exit, in_puddle):
	acid_damage_per_tick = damage
	acid_tick_interval = interval
	acid_dot_active = true
	if in_puddle:
		if not RunData.get_player_effect_bool(Keys.has_plastic_boots_hash, player_index):
			_set_acid_color(true)

		acid_puddle_count += 1
		acid_in_puddle = true
		acid_dot_remaining_time = duration_after_exit

func notify_acid_exit(duration_after_exit):
	acid_puddle_count -= 1
	if acid_puddle_count <= 0:
		acid_puddle_count = 0
		acid_in_puddle = false
		
		acid_dot_remaining_time = duration_after_exit

func update_acid_damage(delta: float) -> void :
	acid_tick_timer = max(0.0, acid_tick_timer - delta)

	if not acid_dot_active:
		return

	
	if not acid_in_puddle:
		acid_dot_remaining_time -= delta
		if acid_dot_remaining_time <= 0:
			acid_dot_active = false
			_set_acid_color(false)
			return

	if RunData.get_player_effect_bool(Keys.has_plastic_boots_hash, player_index):
		return

	
	if acid_tick_timer <= 0:
		acid_tick_timer = acid_tick_interval
		call_deferred("on_damage_effect", acid_damage_per_tick, true, false, null)

func _set_acid_color(applied: bool) -> void :
	if applied == _acid_color_applied:
		return

	_acid_color_applied = applied

	if applied:
		_set_color_modulation(color_acid)
	else:
		remove_color_modulation(color_acid)


func apply_petrol_effect():
	if petrol_puddle_count <= 0:
		_set_color_modulation(color_petrol)

	petrol_puddle_count += 1
	petrol_in_puddle = true

func notify_petrol_exit():
	petrol_puddle_count -= 1
	if petrol_puddle_count <= 0:
		petrol_puddle_count = 0
		petrol_in_puddle = false
		remove_color_modulation(color_petrol)

func update_petrol_effect() -> void :
	if RunData.get_player_effect_bool(Keys.has_plastic_boots_hash, player_index):
		return

	
	if petrol_in_puddle and petrol_malus == 0:
		petrol_malus = 1.0
	elif not petrol_in_puddle and petrol_malus > 0:
		petrol_malus = 0.0

func update_being_in_puddle():
	assert ( not dead)
	var stat_changed = false
	var temp_stats = RunData.get_player_effect(Keys.temp_stats_while_being_in_puddle_hash, player_index)
	if not being_in_puddle_bonuses_applied and temp_stats.size() > 0 and (petrol_in_puddle or acid_in_puddle):
		being_in_puddle_bonuses_applied = true

		for temp_stat in temp_stats:
			assert (temp_stat[0] is int)
			TempStats.add_stat(temp_stat[0], temp_stat[1], player_index)
			stat_changed = true

	elif being_in_puddle_bonuses_applied and not petrol_in_puddle and not acid_in_puddle:
		being_in_puddle_bonuses_applied = false

		for temp_stat in temp_stats:
			assert (temp_stat[0] is int)
			TempStats.remove_stat(temp_stat[0], temp_stat[1], player_index)
			stat_changed = true

	if stat_changed:
		LinkedStats.reset_player(player_index)
