class_name Consumable
extends Item

var consumable_data: Resource = null


func pickup(player_index: int) -> void :
	.pickup(player_index)
	SoundManager.play(Utils.get_rand_element(consumable_data.pickup_sounds))


func has_healing_effect() -> bool:
	for effect in consumable_data.effects:
		if effect is ConsumableHealingEffect:
			return true
	return false

func should_be_picked_up_at_end_of_wave() -> bool:
	return consumable_data.attracted_at_end_of_wave
