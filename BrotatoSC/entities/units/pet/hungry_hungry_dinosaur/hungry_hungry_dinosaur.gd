class_name HungryHungryDinosaur
extends Pet

export (int) var bonus_damage_per_fruit = 2
export (String) var damage_tracking_id
export (AudioStream) var pet_sound
export (float) var max_size_scale: = 2.0
export (int) var fruits_for_max_size: = 20
export (Vector2) var ground_offset_from_shadow: = Vector2(0, 47.5)

onready var _hitbox: = $Hitbox as Hitbox
onready var _hitbox_shape: = $Hitbox / Collision as CollisionShape2D
onready var _shadow: = $Animation / shadow as Sprite
onready var _fruit_range_shape: = $FruitArea / CollisionShape2D as CollisionShape2D
onready var _sprite_base_position: Vector2 = sprite.position
onready var _shadow_base_position: Vector2 = _shadow.position
onready var _hitbox_base_position: Vector2 = _hitbox.position
onready var _animation_base_position: Vector2 = _animation.position
onready var _ground_anchor: Vector2 = _shadow.position + ground_offset_from_shadow

var _size_scale: = 1.0
var _debug_hitbox_node: Node2D = null

var _base_weapon_stats: = MeleeWeaponStats.new()
var _current_weapon_stats: = MeleeWeaponStats.new()
var _current_cooldown: float = 0.0
var _is_shooting: = false
var _fruits_in_range: = []
var _unreachable_fruits: = []
var _damage_tracking_id_hash: int = Keys.empty_hash
var _effect: PetEffect = null





static func is_edible(area) -> bool:
	if not area is Consumable:
		return false

	var consumable: = area as Consumable

	if consumable.already_picked_up or consumable.consumable_data == null:
		return false

	if consumable.consumable_data.my_id_hash == Keys.consumable_item_box_hash or consumable.consumable_data.my_id_hash == Keys.consumable_legendary_item_box_hash:
		return false

	return consumable.has_healing_effect()


func init(zone_min_pos: Vector2, zone_max_pos: Vector2, p_players_ref: Array = [], entity_spawner_ref = null) -> void :
	.init(zone_min_pos, zone_max_pos, p_players_ref, entity_spawner_ref)

	_hitbox.from = self
	_damage_tracking_id_hash = Keys.generate_hash(damage_tracking_id)


func update_data(effect: PetEffect) -> void :
	.update_data(effect)
	_effect = effect
	_base_weapon_stats = effect.weapon_stats
	bonus_damage_per_fruit = effect.bonus_damage_per_fruit

	
	_fruits_in_range.clear()
	_unreachable_fruits.clear()

	reload_data()
	_update_size()

	_current_cooldown = _current_weapon_stats.cooldown


func should_data_be_reload() -> bool:
	return true


func reload_data():
	var args: = WeaponServiceInitStatsArgs.new()
	_current_weapon_stats = WeaponService.init_melee_pet_stats(_base_weapon_stats, player_index, args)
	_current_weapon_stats.burning_data.from = self
	_apply_current_stats()


func set_current_stats(stats: Array) -> void :
	_current_weapon_stats = stats[0]
	_current_weapon_stats.burning_data.from = self
	_apply_current_stats()


func get_stats() -> Array:
	return [_current_weapon_stats]


func _apply_current_stats() -> void :
	_hitbox.projectiles_on_hit = []
	_hitbox.effect_scale = _current_weapon_stats.effect_scale
	_hitbox.speed_percent_modifier = _current_weapon_stats.speed_percent_modifier
	_hitbox.from = self
	
	
	_fruit_range_shape.shape.radius = _current_weapon_stats.max_range
	_refresh_hitbox_damage()




func _refresh_hitbox_damage() -> void :
	var hitbox_args: = Hitbox.HitboxArgs.new().set_from_weapon_stats(_current_weapon_stats)
	_hitbox.set_damage(_current_weapon_stats.damage + _get_fruits_eaten() * bonus_damage_per_fruit, hitbox_args)


func _update_size() -> void :
	var progress: float = min(float(_get_fruits_eaten()) / max(fruits_for_max_size, 1), 1.0)
	_size_scale = lerp(1.0, max_size_scale, progress)

	sprite.scale = Vector2(sign(sprite.scale.x) * _size_scale if sprite.scale.x != 0 else _size_scale, _size_scale)
	sprite.position = _ground_anchor * (1.0 - _size_scale) + _sprite_base_position * _size_scale
	_shadow.scale = Vector2.ONE * _size_scale
	_shadow.position = _ground_anchor * (1.0 - _size_scale) + _shadow_base_position * _size_scale

	var ground_in_body: = _animation_base_position + _ground_anchor
	_hitbox.scale = Vector2.ONE * _size_scale
	_hitbox.position = ground_in_body * (1.0 - _size_scale) + _hitbox_base_position * _size_scale

	if DebugService.show_hungry_dinosaur_attack_zone and _debug_hitbox_node == null:
		_debug_hitbox_node = Node2D.new()
		_debug_hitbox_node.z_index = 100
		_hitbox.add_child(_debug_hitbox_node)
		_hitbox.visible = true
		var _error = _debug_hitbox_node.connect("draw", self, "_draw_debug_hitbox")

	if _debug_hitbox_node != null:
		_debug_hitbox_node.update()


func _draw_debug_hitbox() -> void :
	var radius: float = _hitbox_shape.shape.radius if _hitbox_shape.shape is CircleShape2D else 40.0
	var color: = Color(1, 0.2, 0.2, 0.35) if _is_shooting else Color(1, 0.2, 0.2, 0.1)
	_debug_hitbox_node.draw_circle(_hitbox_shape.position, radius, color)
	_debug_hitbox_node.draw_arc(_hitbox_shape.position, radius, 0, TAU, 48, Color(1, 0.2, 0.2, 0.9), 2.0)


func _get_fruits_eaten() -> int:
	if _effect is HungryHungryDinosaurEffect:
		return _effect.fruits_eaten

	return 0


func _physics_process(delta: float) -> void :
	if _end_of_wave or dead:
		return

	_forget_fruits_out_of_play()

	if is_instance_valid(current_target) and current_target is Consumable and ( not current_target.is_inside_tree() or not is_edible(current_target)):
		_current_target_behavior.update_target()

	if not _is_shooting:
		_current_cooldown = max(_current_cooldown - Utils.physics_one(delta), 0)

	if _current_cooldown <= 0 and not _is_shooting:
		_is_shooting = true
		_hitbox.enable()
	elif _current_cooldown <= 0 and _is_shooting:
		_hitbox.ignored_objects.clear()
		_hitbox.disable()
		_current_cooldown = _current_weapon_stats.cooldown
		_is_shooting = false

	if _debug_hitbox_node != null:
		_debug_hitbox_node.update()

	_check_stuck(delta)

func get_closest_fruit():
	var closest = null
	var min_dist_squared: int = Utils.LARGE_NUMBER

	for fruit in _fruits_in_range:
		if not is_instance_valid(fruit) or not is_edible(fruit) or _unreachable_fruits.has(fruit):
			continue

		var dist_squared = global_position.distance_squared_to(fruit.global_position)
		if dist_squared < min_dist_squared:
			min_dist_squared = dist_squared
			closest = fruit

	return closest


func get_closest_fruit_on_map():
	var closest = null
	var min_dist_squared: float = Utils.LARGE_NUMBER

	for fruit in _entity_spawner_ref._main._consumables:
		if not is_instance_valid(fruit) or not is_edible(fruit) or _unreachable_fruits.has(fruit):
			continue

		var dist_squared = global_position.distance_squared_to(fruit.global_position)
		if dist_squared < min_dist_squared:
			min_dist_squared = dist_squared
			closest = fruit

	return closest


func _forget_fruits_out_of_play() -> void :
	for i in range(_unreachable_fruits.size() - 1, - 1, - 1):
		var fruit = _unreachable_fruits[i]
		if not is_instance_valid(fruit) or not fruit.is_inside_tree() or fruit.already_picked_up:
			_unreachable_fruits.remove(i)




func eat(fruit: Consumable) -> void :
	_animation_player.play("eat")
	_fruits_in_range.erase(fruit)
	_entity_spawner_ref._main.despawn_consumable(fruit)

	if _effect is HungryHungryDinosaurEffect:
		_effect.fruits_eaten += 1

	RunData.add_tracked_value(player_index, _damage_tracking_id_hash, 1, 1)
	_refresh_hitbox_damage()
	_update_size()

	_current_target_behavior.update_target()




func _force_new_target() -> void :
	if current_target is Consumable:
		_unreachable_fruits.push_back(current_target)
		_current_target_behavior.update_target()
		return

	._force_new_target()


func update_animation(movement: Vector2) -> void :
	.update_animation(movement)
	if movement.length() > 0.1:
		if not (_animation_player.current_animation == "move" or _animation_player.current_animation == "eat" or _animation_player.current_animation == "pet"):
			_animation_player.play("move")
	elif movement.length() <= 0.1:
		if not (_animation_player.current_animation == "idle_pet" or _animation_player.current_animation == "eat" or _animation_player.current_animation == "pet"):
			_animation_player.play("idle_pet")


func _on_FruitArea_area_entered(area: Area2D) -> void :
	_unreachable_fruits.erase(area)

	if not is_edible(area) or _fruits_in_range.has(area):
		return

	_fruits_in_range.push_back(area)

	if not current_target is Consumable or not _fruits_in_range.has(current_target):
		_current_target_behavior.update_target()


func _on_FruitArea_area_exited(area: Area2D) -> void :
	_unreachable_fruits.erase(area)

	if not _fruits_in_range.has(area):
		return

	_fruits_in_range.erase(area)

	if current_target == area:
		_current_target_behavior.update_target()


func _on_FruitEatArea_area_entered(area: Area2D) -> void :
	if _end_of_wave or dead or not is_edible(area):
		return

	eat(area as Consumable)


func _on_Hitbox_hit_something(_thing_hit, damage_dealt):
	RunData.manage_life_steal(_current_weapon_stats, player_index)

	_animation_player.play("eat")

	if damage_dealt > 0:
		if _effect is HungryHungryDinosaurEffect:
			_effect.damage_dealt += damage_dealt

		RunData.add_tracked_value(player_index, _damage_tracking_id_hash, damage_dealt, 0)


func _can_pet():
	_can_move = false
	self.mode = RigidBody2D.MODE_STATIC
	_animation_player.play("idle_pet")

	if _check_can_be_pet():
		yield(get_tree().create_timer(0.1), "timeout")
		_animation_player.play("pet")
		SoundManager2D.play(pet_sound, global_position, 1, 0)
		yield(get_tree().create_timer(2), "timeout")
		_animation_player.play("idle_pet")
