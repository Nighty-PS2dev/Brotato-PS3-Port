class_name AnimatedHitboxShootingBehavior
extends WeaponShootingBehavior

export (String) var animation_name: = "attack"

var _animation_player: AnimationPlayer


func init(parent: Node) -> Node:
	var behavior: = .init(parent)

	_animation_player = _parent.get_node("AnimationPlayer")
	var _error: = _animation_player.connect("animation_finished", self, "_on_animation_finished")

	return behavior


func shoot(_distance: float) -> void :
	_parent._hitbox.player_attack_id = _get_next_attack_id()
	_parent.set_shooting(true)

	_animation_player.stop()
	_animation_player.play(animation_name)


func open_hitbox() -> void :
	SoundManager.play(Utils.get_rand_element(_parent.current_stats.shooting_sounds), _parent.current_stats.sound_db_mod, 0.2)
	_parent.enable_hitbox()


func close_hitbox() -> void :
	_parent.disable_hitbox()


func _on_animation_finished(anim_name: String) -> void :
	if anim_name != animation_name:
		return

	_parent.disable_hitbox()
	_parent.set_shooting(false)
