class_name MutantEnemyEffectBehavior
extends EnemyEffectBehavior

const MUTANT_ENEMIES_BONUS_GOLD: = 0.33


func init(parent: Enemy) -> EnemyEffectBehavior:
	var _self = .init(parent)
	_parent._texture_base = _parent.sprite.texture
	if (_parent.evolution_mutant != null):
		if "_sprite_foot" in _parent:
			_parent._sprite_foot.texture = _parent.evolution_mutant
		else:
			_parent.sprite.texture = _parent.evolution_mutant
	_parent.add_outline(Utils.MUTANT_COLOR)
	return self

func get_bonus_damage(hitbox: Hitbox, from_player_index: int) -> int:
	var bonus_damage: = 0
	var weapon_class_bonus_dmg_effects = RunData.get_player_effect(Keys.bonus_weapon_class_damage_against_cursed_enemies_hash, from_player_index)

	if from_player_index >= 0 and hitbox and is_instance_valid(hitbox.from) and "weapon_sets" in hitbox.from and weapon_class_bonus_dmg_effects.size() > 0:
		for weapon_class_bonus_dmg_effect in weapon_class_bonus_dmg_effects:
			for set in hitbox.from.weapon_sets:
				assert (weapon_class_bonus_dmg_effect[0] is int)
				if set.my_id == Keys.hash_to_string[weapon_class_bonus_dmg_effect[0]].replace("weapon_class_", "set_"):
					bonus_damage += weapon_class_bonus_dmg_effect[1]

	return bonus_damage


func get_gold_value_modifier() -> float:
	return MUTANT_ENEMIES_BONUS_GOLD


func on_taken_damage(args: TakeDamageArgs) -> int:
	if args.from_player_index == - 1 or _parent.current_stats.health > 0:
		return HitType.NORMAL

	if Utils.get_chance_success(RunData.get_player_effect(Keys.heal_on_mutant_kill_hash, args.from_player_index) / 100.0):
		RunData.emit_signal("healing_effect", 1, args.from_player_index, Keys.item_eldritch_figurine_hash)

	var material_on_kill = RunData.get_player_effect(Keys.material_on_evolved_enemy_kill_hash, args.from_player_index)

	if material_on_kill > 0:
		RunData.add_gold(material_on_kill, args.from_player_index)
		RunData.add_tracked_value(args.from_player_index, Keys.item_flare_hash, material_on_kill)

		return HitType.GOLD_ON_EVOLVED_KILL

	return HitType.NORMAL


func on_death(_die_args: Entity.DieArgs) -> void :
	_parent.can_be_boosted = true
	_parent.remove_outline(Utils.MUTANT_COLOR)
