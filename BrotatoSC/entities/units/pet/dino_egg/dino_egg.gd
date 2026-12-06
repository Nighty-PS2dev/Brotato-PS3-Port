class_name DinoEgg
extends Pet




const INVULNERABLE_COOLDOWN: float = 0.6

onready var life_bar = $"%LifeBar" as UIProgressBar

var _invulnerable_cooldown: float = 0.0


func _ready() -> void :
	
	_can_move = false
	self.mode = RigidBody2D.MODE_STATIC
	var _error = connect("health_updated", self, "on_health_updated")




func reset_health_stat(_percent_modifier: int = 0) -> void :
	current_stats.health = round(stats.get_base_health(RunData.current_wave)) as int
	max_stats.health = current_stats.health


func on_health_updated(_unit: Unit, current_val: int, max_val: int) -> void :
	if ProgressData.settings.hp_bar_on_bosses:
		if not life_bar.visible:
			life_bar.show()

		life_bar.update_value(current_val, max_val)
	elif life_bar.visible:
		life_bar.hide()


func _physics_process(delta: float) -> void :
	if _end_of_wave or dead:
		return

	if _invulnerable_cooldown > 0:
		_invulnerable_cooldown = max(_invulnerable_cooldown - delta, 0)
	elif _hurtbox.is_disabled():
		_hurtbox.enable()


func _on_Hurtbox_area_entered(hitbox: Area2D) -> void :
	if hitbox.is_healing:
		return
	if not hitbox.active or hitbox.ignored_objects.has(self):
		return

	var dmg_taken = [0, 0]
	var from = hitbox.from if is_instance_valid(hitbox.from) else null
	var from_player_index = from.player_index if (from != null and "player_index" in from) else RunData.DUMMY_PLAYER_INDEX

	if hitbox.deals_damage:
		var args: = TakeDamageArgs.new(from_player_index, hitbox)
		args.from = from
		dmg_taken = take_damage(1, args)

	hitbox.hit_something(self, dmg_taken[1])
	_hurtbox.disable()
	_invulnerable_cooldown = INVULNERABLE_COOLDOWN


func die(args: = Entity.DieArgs.new()) -> void :
	
	if args.cleaning_up:
		_end_of_wave = true
		return

	RunData.dino_egg_destroyed[player_index] = true
	.die(args)
