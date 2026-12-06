class_name Ammosaurus
extends Pet


export (Resource) var default_weapon_data
export (String) var damage_tracking_id

export (float) var ranged_speed_factor: = 0.5

onready var _weapon_holder: Node2D = $"%WeaponHolder"


onready var _wander_movement_behavior: = $WanderMovementBehavior

var _weapon: Weapon = null
var _is_ranged: = false
var _damage_tracking_id_hash: int = Keys.empty_hash


func init(zone_min_pos: Vector2, zone_max_pos: Vector2, p_players_ref: Array = [], entity_spawner_ref = null) -> void :
	.init(zone_min_pos, zone_max_pos, p_players_ref, entity_spawner_ref)

	_damage_tracking_id_hash = Keys.generate_hash(damage_tracking_id)
	_wander_movement_behavior.init(self)


func update_data(effect: PetEffect) -> void :
	.update_data(effect)

	
	
	if is_instance_valid(_weapon):
		_weapon.queue_free()
		_weapon = null
	_is_ranged = false

	var weapon_data = _get_weapon_to_copy()
	if weapon_data == null:
		return

	if is_cursed:
		weapon_data = _curse_copy(weapon_data)

	_equip(weapon_data)

	if not weapon_data.stats is MeleeWeaponStats:
		_is_ranged = true
		_current_movement_behavior = _wander_movement_behavior




func get_move_speed() -> float:
	return .get_move_speed() * (ranged_speed_factor if _is_ranged else 1.0)




func _get_weapon_to_copy() -> WeaponData:
	var best_weapon: WeaponData = null
	var best_dps: = - 1.0

	for weapon_data in RunData.get_player_weapons(player_index):
		var dps: = _get_dps(weapon_data)
		if best_weapon == null or weapon_data.tier > best_weapon.tier or (weapon_data.tier == best_weapon.tier and dps > best_dps):
			best_weapon = weapon_data
			best_dps = dps

	return best_weapon if best_weapon != null else default_weapon_data


func _curse_copy(weapon_data: WeaponData) -> WeaponData:
	var dlc_data = ItemService.get_dlc_data_by_id("abyssal_terrors")
	if dlc_data == null:
		return weapon_data

	var item = RunData.get_player_item(Keys.item_ammosaurus_hash, player_index)
	var curse_factor: float = item.curse_factor if item != null else 0.0
	return dlc_data.curse_item(weapon_data, player_index, true, curse_factor) as WeaponData




func _get_dps(weapon_data: WeaponData) -> float:
	var args: = WeaponServiceInitStatsArgs.new()
	args.sets = weapon_data.sets
	args.effects = weapon_data.effects

	var current_stats: WeaponStats
	if weapon_data.stats is RangedWeaponStats:
		current_stats = WeaponService.init_ranged_stats(weapon_data.stats, player_index, false, args)
	else:
		current_stats = WeaponService.init_melee_stats(weapon_data.stats, player_index, args)

	var cooldown: float = current_stats.get_cooldown_value(player_index, 1.0)
	if cooldown <= 0.0:
		return 0.0

	var nb_projectiles: = 1
	if current_stats is RangedWeaponStats:
		nb_projectiles = max(1, current_stats.nb_projectiles)

	return (current_stats.damage * nb_projectiles) / cooldown




func _equip(weapon_data: WeaponData) -> void :
	_weapon = weapon_data.scene.instance()

	
	_weapon.weapon_pos = - 1
	_weapon.damage_tracking_key_hash = _damage_tracking_id_hash

	_weapon.stats = weapon_data.stats.duplicate()
	_weapon.weapon_id = weapon_data.weapon_id
	_weapon.weapon_id_hash = weapon_data.get_weapon_id_hash()
	_weapon.tier = weapon_data.tier
	_weapon.weapon_sets = weapon_data.sets
	_weapon.is_cursed = weapon_data.is_cursed

	for effect in weapon_data.effects:
		_weapon.effects.push_back(effect.duplicate())

	
	
	_weapon_holder.add_child(_weapon)
	_weapon.attach(Vector2.ZERO, 0)


func should_data_be_reload() -> bool:
	return true


func reload_data():
	if is_instance_valid(_weapon):
		_weapon.init_stats(false)



func set_current_stats(_stats: Array) -> void :
	reload_data()



func get_nb_weapons() -> int:
	return 1


func update_animation(movement: Vector2) -> void :
	.update_animation(movement)
	if movement.length() > 0.1:
		if not (_animation_player.current_animation == "move" or _animation_player.current_animation == "pet"):
			_animation_player.play("move")
	elif movement.length() <= 0.1:
		if not (_animation_player.current_animation == "idle_pet" or _animation_player.current_animation == "pet"):
			_animation_player.play("idle_pet")


func _can_pet():
	if _check_can_be_pet():
		yield(get_tree().create_timer(0.1), "timeout")
		_animation_player.play("pet")
		yield(get_tree().create_timer(2.5), "timeout")
		_animation_player.play("idle_pet")
