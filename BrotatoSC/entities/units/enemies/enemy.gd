class_name Enemy
extends Unit

signal charmed(enemy)
signal healed(enemy)
signal wanted_to_spawn_an_enemy(enemy_scene, at_position, source, charmed_by)
signal state_changed(enemy)

export (String) var enemy_id: = ""
export (bool) var is_loot: = false
export (bool) var is_flying: = false
export (bool) var can_be_cursed = true
export (bool) var can_be_charmed = true
export (bool) var to_be_removed_in_priority = false
export (Texture) var evolution_meca
export (Texture) var evolution_mutant

var enemy_id_hash: int = Keys.empty_hash;


const player_index = - 1

const UPDATE_TARGET_DELAY: float = 0.25
var update_target_timer: float = 0.0
var current_target = null

var source_spawner = null
var _idle_playback_speed = rand_range(1, 3)
var _current_attack_cd: float
var _current_attack_behavior: AttackBehavior
var _all_attack_behaviors: Array = []
var _all_additional_projectiles: Array = []
var shoot_animation_name: String = "shoot"
var _animation_base_speed: = 1.0
var _animation_time_scaled_speed: = - 1.0
var _animation_time_factor: = 1.0
var _poacher_zone_counts: = {}

export (bool) var _is_mutant = false
export (bool) var _is_meca = false
onready var _scene_is_mutant: bool = _is_mutant
onready var _scene_is_meca: bool = _is_meca
export (bool) var _is_charmed = false
var _percent_damage_taken_behaviors: = []
var _health_bonus_endless_divisor: = 1.0
var _prevent_contact_damage = false
var _prevent_targeting = false
var crate_dig_chance: = 0.0
var crate_dig_weapon = null
var acid_puddle_spawned: Node2D = null
var petrol_puddle_spawned: Node2D = null

onready var _attack_behavior = $AttackBehavior
onready var _hitbox = $Hitbox

var _take_damage_args: = TakeDamageArgs.new(0)


func _ready() -> void :
	_current_attack_behavior = _attack_behavior
	_animation_player.playback_speed = _idle_playback_speed
	_hitbox.from = self
	enemy_id_hash = Keys.generate_hash(enemy_id)
	register_attack_behavior(_attack_behavior)

	var _e = _animation_player.connect("animation_finished", self, "_on_AnimationPlayer_animation_finished")


func init(zone_min_pos: Vector2, zone_max_pos: Vector2, p_players_ref: Array = [], entity_spawner_ref = null) -> void :
	.init(zone_min_pos, zone_max_pos, p_players_ref, entity_spawner_ref)

	init_current_stats()
	init_effect_behaviors()

	var factor = RunData.sum_all_player_effects(Keys.stronger_loot_aliens_on_kill_hash)
	if is_loot and factor > 0:
		var bonus_health = factor * RunData.loot_aliens_killed_this_run
		reset_health_stat(bonus_health)

	if DebugService.nullify_enemy_speed:
		stats.speed = - 1000
		current_stats.speed = - 1000

	_hitbox.connect("hit_something", self, "_on_hit_something")
	_hitbox.damage = current_stats.damage

	_attack_behavior.init(self)

	update_target()

func init_current_stats() -> void :
	_health_bonus_endless_divisor = max(1.0, RunData.get_endless_factor() * 0.2)
	max_stats.copy_stats(stats)
	current_stats.copy(max_stats)
	reset_health_stat(0)
	reset_damage_stat(0)
	reset_speed_stat(0)
	reset_armor_stat(0)

func respawn() -> void :
	.respawn()

	_is_meca = _scene_is_meca
	_is_mutant = _scene_is_mutant
	_is_charmed = false
	_poacher_zone_counts = {}
	crate_dig_chance = 0.0
	crate_dig_weapon = null

	_current_attack_behavior = _attack_behavior
	_attack_behavior.reset()
	init_current_stats()
	init_effect_behaviors()
	acid_puddle_spawned = null
	petrol_puddle_spawned = null
	_animation_time_scaled_speed = - 1.0

	var factor = RunData.sum_all_player_effects(Keys.stronger_loot_aliens_on_kill_hash)
	if is_loot and factor > 0:
		var bonus_health = factor * RunData.loot_aliens_killed_this_run
		reset_health_stat(bonus_health)

	_hitbox.damage = current_stats.damage
	_hitbox.enable()
	update_target()


func _physics_process(delta: float) -> void :
	if dead:
		return

	var potential_target_count = players_ref.size() + _entity_spawner_ref.targetable_pets.size()
	if potential_target_count > 1 or collision_layer == Utils.PETS_BIT:
		update_target_timer += delta
		if update_target_timer >= UPDATE_TARGET_DELAY:
			update_target_timer = 0.0
			update_target()

	var time_factor: = get_time_factor()
	_apply_time_factor_to_animation(time_factor)

	_current_attack_cd = max(_current_attack_cd - 60 * delta * time_factor, 0)
	var is_being_knocked_back = _last_knockback_value.length_squared() > _last_move_input.length_squared()

	if not _prevent_contact_damage:
		if not _hitbox.is_disabled() and is_being_knocked_back:
			_hitbox.disable()
		elif _hitbox.is_disabled() and not is_being_knocked_back:
			_hitbox.enable()

	_current_attack_behavior.physics_process(delta * time_factor)

	if has_random_target_movement():
		_check_stuck(delta * time_factor)


func get_time_factor() -> float:
	return 1.0 if _is_charmed else EntityService.enemy_time_factor


func get_move_speed() -> float:
	return .get_move_speed() * get_time_factor()


func _apply_time_factor_to_animation(time_factor: float) -> void :
	if _animation_player.playback_speed != _animation_time_scaled_speed:
		_animation_base_speed = _animation_player.playback_speed
	elif time_factor == _animation_time_factor:
		return

	_animation_time_factor = time_factor
	_animation_player.playback_speed = _animation_base_speed * time_factor
	_animation_time_scaled_speed = _animation_player.playback_speed


func set_hitbox_damage_modifier() -> void :
	_hitbox_damage_modifier = min(_hitbox.damage - 1, int(current_stats.damage * 0.9)) as int
	_hitbox.damage = _hitbox.damage - _hitbox_damage_modifier
	var timer: SceneTreeTimer = get_tree().create_timer(1.0, false)
	var _e = timer.connect("timeout", self, "reset_hitbox_damage_modifier")


func reset_hitbox_damage_modifier() -> void :

	if dead:
		return

	if _hitbox_damage_modifier > 0:
		_hitbox.damage = _hitbox.damage + _hitbox_damage_modifier
	_hitbox_damage_modifier = 0


func reset_damage_stat(percent_modifier: int = 0) -> void :
	.reset_damage_stat(percent_modifier)
	_hitbox.damage = current_stats.damage
	_hitbox_damage_modifier = 0

	for attack_behavior in _all_attack_behaviors:
		set_attack_behavior_damage(attack_behavior)

	for additional_projectile in _all_additional_projectiles:
		if additional_projectile and is_instance_valid(additional_projectile):
			set_additional_projectile_damage(additional_projectile)


func register_attack_behavior(p_attack_behavior: AttackBehavior) -> void :
	if not _all_attack_behaviors.has(p_attack_behavior):
		_all_attack_behaviors.push_back(p_attack_behavior)
	set_attack_behavior_damage(p_attack_behavior)


func unregister_attack_behavior(p_attack_behavior: AttackBehavior) -> void :
	_all_attack_behaviors.erase(p_attack_behavior)


func set_attack_behavior_damage(p_attack_behavior: AttackBehavior) -> void :
	if p_attack_behavior is ShootingAttackBehavior:
		var base_damage = p_attack_behavior.damage + p_attack_behavior.damage_increase_each_wave * (RunData.current_wave - 1)
		p_attack_behavior.projectile_damage = EntityService.get_final_enemy_damage(base_damage, _damage_percent_modifier)


func register_additional_projectile(p_additional_projectile: EnemyProjectile) -> void :

	if not p_additional_projectile or not is_instance_valid(p_additional_projectile):
		return

	_all_additional_projectiles.push_back(p_additional_projectile)
	set_additional_projectile_damage(p_additional_projectile)


func set_additional_projectile_damage(p_additional_projectile: EnemyProjectile) -> void :
	var base_damage = p_additional_projectile.damage + p_additional_projectile.damage_increase_each_wave * (RunData.current_wave - 1)
	p_additional_projectile.set_damage(EntityService.get_final_enemy_damage(base_damage, _damage_percent_modifier))


func init_effect_behaviors() -> void :
	assert (effect_behaviors.get_child_count() == 0, "init_effect_behaviors should only be called once")
	_percent_damage_taken_behaviors.clear()

	for effect_behavior_data in EffectBehaviorService.active_enemy_effect_behavior_data:
		var effect_behavior = effect_behavior_data.scene.instance().init(self)
		effect_behaviors.add_child(effect_behavior)

		if effect_behavior.has_method("has_active_source"):
			_percent_damage_taken_behaviors.push_back(effect_behavior)


func has_percent_damage_taken_from(source_id_hash: int) -> bool:
	for effect_behavior in _percent_damage_taken_behaviors:
		if is_instance_valid(effect_behavior) and effect_behavior.has_active_source(source_id_hash):
			return true

	return false


func update_target() -> void :
	var min_dist_squared: int = Utils.LARGE_NUMBER

	for pet in _entity_spawner_ref.targetable_pets:
		if pet.dead or not can_target_pet(pet):
			continue
		var dist_squared = global_position.distance_squared_to(pet.global_position)
		if dist_squared < min_dist_squared:
			min_dist_squared = dist_squared
			current_target = pet

	for player in players_ref:
		if player.dead:
			continue
		var dist_squared = global_position.distance_squared_to(player.global_position)
		if dist_squared < min_dist_squared:
			min_dist_squared = dist_squared
			current_target = player

	for effect_behavior in effect_behaviors.get_children():
		effect_behavior.update_target()

	if not current_target.is_connected("died", self, "_on_target_died"):
		var _error_died = current_target.connect("died", self, "_on_target_died")


func can_target_pet(_pet: Node) -> bool:
	return true


func _on_target_died(_entity: Entity, _die_args: Entity.DieArgs) -> void :
	update_target()


func _on_enemy_charmed(enemy: Enemy):
	if current_target == enemy:
		update_target()


func update_stats(hp_coef: float, damage_coef: float, speed_coef: float) -> void :
	.update_stats(hp_coef, damage_coef, speed_coef)
	_hitbox.damage = current_stats.damage


func get_speed_effect_mods(player_index: int) -> int:
	var speed_from_loot = RunData.get_player_effect(Keys.loot_alien_speed_hash, player_index) if is_loot else 0
	return .get_speed_effect_mods(player_index) + speed_from_loot


func start_shoot() -> void :
	_current_attack_behavior.start_shoot()


func shoot() -> void :
	_current_attack_behavior.shoot()


func die(args: Entity.DieArgs = Utils.default_die_args) -> void :
	.die(args)
	_hitbox.disable()
	source_spawner = null
	if args.cleaning_up:
		return

	if args.enemy_killed_by_player and args.killed_by_player_index >= 0 and args.killed_by_player_index < players_ref.size() and is_instance_valid(players_ref[args.killed_by_player_index]):
		var challenge: ChallengeData = ChallengeService.get_chal(ChallengeService.chal_cautious_hash)
		if challenge:
			var distance_to_killer: float = global_position.distance_squared_to(players_ref[args.killed_by_player_index].global_position)
			if distance_to_killer >= pow(challenge.additional_args[0], 2):
				ProgressData.increment_stat("enemies_killed_far_away")

		for explode_on_overkill in RunData.get_player_effect(Keys.explode_on_overkill_hash, args.killed_by_player_index):
			if args.killing_blow_dmg_value >= max_stats.health * (explode_on_overkill.value / 100.0):
				
				RunData.handle_explode_effect(Keys.explode_on_overkill_hash, global_position, args.killed_by_player_index)
				break
		for zone_owner_index in _poacher_zone_counts:
			if _poacher_zone_counts[zone_owner_index] <= 0 or zone_owner_index < 0 or zone_owner_index >= RunData.get_player_count():
				continue
			for effect in RunData.get_player_effect(Keys.gain_stat_for_killed_enemies_in_zone_hash, zone_owner_index):
				effect[4] += 1
				RunData.emit_signal("poacher_enemy_killed_in_zone", zone_owner_index, global_position)
				if effect[4] >= int(effect[1]):
					effect[4] = 0
					assert (effect[0] is int and effect[0] != Keys.empty_hash)
					RunData.add_stat(effect[0], effect[2], zone_owner_index)
					RunData.add_tracked_value(zone_owner_index, Keys.character_poacher_hash, effect[2])
					RunData.emit_signal("poacher_bonus_gained", zone_owner_index, global_position)



	if is_loot:
		RunData.loot_aliens_killed_this_run += 1


func get_poacher_zone_materials_factor() -> float:
	var factor: = 1.0

	for zone_owner_index in _poacher_zone_counts:
		if _poacher_zone_counts[zone_owner_index] <= 0 or zone_owner_index < 0 or zone_owner_index >= RunData.get_player_count():
			continue

		var modifier: float = RunData.get_player_effect(Keys.poacher_zone_materials_hash, zone_owner_index)
		factor = min(factor, max(0.0, 1.0 + modifier / 100.0))

	return factor


func _on_hurt(hitbox: Hitbox) -> void :
	var from_player_index: int = RunData.DUMMY_PLAYER_INDEX

	if is_instance_valid(hitbox.from) and hitbox.from.player_index != - 1:
		from_player_index = hitbox.from.player_index

	var remove_speed_data = RunData.get_remove_speed_data(from_player_index)
	if remove_speed_data.value > 0 and current_stats.speed > max_stats.speed * (1 - (remove_speed_data.max_value / 100.0)):
		current_stats.speed -= (max_stats.speed * (remove_speed_data.value / 100.0))

	if _is_meca and from_player_index != RunData.DUMMY_PLAYER_INDEX:
		for slow_meca_on_hit in RunData.get_player_effect(Keys.slow_meca_on_hit_hash, from_player_index):
			add_decaying_speed( - (current_stats.speed * slow_meca_on_hit[0] / 100.0) as int, true, slow_meca_on_hit[1])

	for effect in hitbox.effects:
		if effect.key_hash == Keys.slow_area_on_hit_hash:
			_slow_enemies_around(effect.value, effect.duration, effect.radius)
		elif effect.key_hash == Keys.timed_slow_on_hit_hash and not dead:
			add_decaying_speed( - (current_stats.speed * effect.value / 100.0) as int, true, effect.duration)

	if DebugService.one_shot_enemies:
		_take_damage_args._init(from_player_index, null)
		var _damage_taken = take_damage(Utils.LARGE_NUMBER, _take_damage_args)


func _slow_enemies_around(slow_percent: float, duration: float, radius: float) -> void :
	var radius_squared: = radius * radius

	for enemy in _entity_spawner_ref.get_all_enemies(false):
		if not is_instance_valid(enemy) or enemy.dead:
			continue

		if enemy.global_position.distance_squared_to(global_position) <= radius_squared:
			enemy.add_decaying_speed( - (enemy.current_stats.speed * slow_percent / 100.0) as int, true, duration)


func take_damage(value: int, args: TakeDamageArgs) -> Array:
	var damage_taken: = .take_damage(value, args)

	
	ChallengeService.try_complete_challenge(ChallengeService.chal_overkill_hash, damage_taken[0])
	return damage_taken


func get_damage_value(dmg_value: int, from_player_index: int, armor_applied: = true, dodgeable: = true, is_crit: = false, hitbox: Hitbox = null, is_burning: = false) -> GetDamageValueResult:
	var dmg_value_result = .get_damage_value(dmg_value, from_player_index, armor_applied, dodgeable, is_crit, hitbox)

	
	var actual_dmg_value = dmg_value_result.value

	if from_player_index >= 0 and hitbox:
		for effect in hitbox.effects:
			if effect.key_hash == Keys.bonus_current_health_damage_hash:
				var bonus_modifier = effect.value / _get_health_effect_percent_factor()
				var bonus_dmg = int((current_stats.health * bonus_modifier) / _health_bonus_endless_divisor)
				actual_dmg_value += bonus_dmg

	var giant_crit_damage_effect = RunData.get_player_effect(Keys.giant_crit_damage_hash, from_player_index)
	if giant_crit_damage_effect is Array:
		if is_crit and from_player_index >= 0 and giant_crit_damage_effect.size() > 0:
			for giant_dmg_value_pair in giant_crit_damage_effect:
				var giant_crit_damage_modifier = giant_dmg_value_pair[0] / _get_health_effect_percent_factor()
				var giant_bonus: = int((current_stats.health * giant_crit_damage_modifier) / _health_bonus_endless_divisor)
				actual_dmg_value += giant_bonus

				var dmg_dealt: = clamp(giant_bonus, 0, max(0, current_stats.health - dmg_value))
				RunData.add_tracked_value(from_player_index, Keys.item_giant_belt_hash, dmg_dealt)

	if is_burning and _burning_player_index >= 0 and RunData.get_player_effect(Keys.burning_enemy_hp_percent_damage_hash, _burning_player_index).size() > 0:
		var enemy_hp_percent_damage = 0

		for dmg_pair in RunData.get_player_effect(Keys.burning_enemy_hp_percent_damage_hash, _burning_player_index):
			enemy_hp_percent_damage += dmg_pair[0] / _get_health_effect_percent_factor()

		var greek_fire_bonus: = int((current_stats.health * enemy_hp_percent_damage) / _health_bonus_endless_divisor)
		RunData.add_tracked_value(_burning_player_index, Keys.item_greek_fire_hash, greek_fire_bonus)
		actual_dmg_value += greek_fire_bonus

	dmg_value_result.value = actual_dmg_value

	return dmg_value_result


func boost(boost_args: BoostArgs) -> void :
	if not can_be_boosted:
		return

	.boost(boost_args)
	reset_health_stat(boost_args.hp_boost)
	reset_damage_stat(boost_args.damage_boost)
	reset_speed_stat(boost_args.speed_boost)


func _on_hit_something(_thing_hit: Node, _damage_dealt: int) -> void :
	add_decaying_speed(int( - max(200, current_stats.speed * 0.8)), false)


func _on_AnimationPlayer_animation_finished(anim_name: String) -> void :
	if anim_name != "idle" and anim_name != "death":
		_animation_player.play("idle")
		_animation_player.playback_speed = _idle_playback_speed

	_current_attack_behavior.animation_finished(anim_name)


func _on_AttackBehavior_wanted_to_spawn_an_enemy(enemy_scene: PackedScene, at_position: Vector2) -> void :
	emit_signal("wanted_to_spawn_an_enemy", enemy_scene, at_position, self, get_charmed_by_player_index())


func get_charmed_by_player_index() -> int:
	for effect_behavior in effect_behaviors.get_children():
		if "charmed" in effect_behavior and effect_behavior.charmed:
			return effect_behavior.charmed_by_player_index
	return - 1


func spawn_evolution_puddle_at(pos: Vector2, is_small: bool = true) -> void :
	if _is_charmed:
		return

	var spawner = Utils.get_scene_node()._gpe_spawner

	if _is_mutant:
		acid_puddle_spawned = spawner.get_new_acid_puddle_at_pos(pos, false, is_small)
	elif _is_meca:
		petrol_puddle_spawned = spawner.get_new_petrol_puddle_at_pos(pos, false, is_small)


func set_charmed(from_player_index: int) -> void :
	for effect_behavior in effect_behaviors.get_children():
		if "charmed" in effect_behavior:
			effect_behavior.charm(from_player_index)
			_is_charmed = true


func can_be_healed_by_enemy() -> bool:
	for effect_behavior in effect_behaviors.get_children():
		if effect_behavior.has_method("prevents_enemy_healing") and effect_behavior.prevents_enemy_healing():
			return false
	return true


func set_source(source) -> void :
	source_spawner = source


func is_playing_shoot_animation() -> bool:
	return _animation_player.current_animation == "shoot" or _animation_player.current_animation == "shoot_charmed"


func is_shooting_anim(anim_name: String) -> bool:
	return anim_name == "shoot" or anim_name == "shoot_charmed"
