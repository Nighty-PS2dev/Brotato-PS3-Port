class_name MeleeWeaponStats
extends WeaponStats

enum AttackType { THRUST, SWEEP }

export(bool) var deal_dmg_on_return := false
export(AttackType) var attack_type = AttackType.THRUST
export(bool) var alternate_attack_type = false
export(float) var attack_duration := 0.0
export(float) var animation_speed := 1.0


func is_animation_driven() -> bool:
	return attack_duration > 0.0


func get_alternate_attack_type_text() -> String:
	return "" if !alternate_attack_type or is_animation_driven() else "\n" + tr("ALTERNATES_ATTACK_TYPE")


func get_deal_dmg_on_return_text() -> String:
	return "" if !deal_dmg_on_return or is_animation_driven() else "\n" + tr("DEALS_DAMAGE_ON_RETURN")


func get_base_cooldown_value(base_stats: Resource, multiplier: float) -> float:
	if base_stats.is_animation_driven():
		return base_stats.attack_duration + base_stats.cooldown * multiplier / 60.0

	var player_index := -1 # isn't used for base stats
	var base_shooting_data = MeleeShootingData.new(base_stats, player_index, false)
	return base_shooting_data.get_shooting_total_duration() + base_stats.cooldown * multiplier / 60.0


func get_cooldown_value(player_index: int, multiplier: float) -> float:
	if is_animation_driven():
		return attack_duration + cooldown * multiplier / 60.0

	var current_shooting_data = MeleeShootingData.new(self, player_index)
	return current_shooting_data.get_shooting_total_duration() + cooldown * multiplier / 60.0


func get_type_text() -> String:
	return tr("MELEE")


func serialize() -> Dictionary:
	var serialized = .serialize()

	serialized.type = "melee"
	serialized.deal_dmg_on_return = deal_dmg_on_return
	serialized.attack_type = attack_type
	serialized.alternate_attack_type = alternate_attack_type
	serialized.attack_duration = attack_duration
	serialized.animation_speed = animation_speed

	return serialized


func deserialize_and_merge(serialized: Dictionary):
	.deserialize_and_merge(serialized)

	deal_dmg_on_return = serialized.deal_dmg_on_return
	attack_type = serialized.attack_type as int
	alternate_attack_type = serialized.alternate_attack_type
	attack_duration = serialized.get("attack_duration", 0.0)
	animation_speed = serialized.get("animation_speed", 1.0)
