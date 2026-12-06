class_name ShovelWeapon
extends MeleeWeapon


func on_killed_something(thing_killed: Node, hitbox: Hitbox) -> void :
	.on_killed_something(thing_killed, hitbox)

	if not is_instance_valid(thing_killed) or not "crate_dig_chance" in thing_killed:
		return

	for effect in effects:
		if effect is CrateDigChanceEffect and effect.get_dig_chance() >= thing_killed.crate_dig_chance:
			thing_killed.crate_dig_chance = effect.get_dig_chance()
			thing_killed.crate_dig_weapon = self
