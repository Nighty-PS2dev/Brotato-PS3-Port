class_name Carnotaurus
extends Boss


onready var landShoot = $LandShoot
var _should_start_nextState = false
func _ready() -> void :
	landShoot.init(self)
	register_attack_behavior(landShoot)
func _on_CheckStateTimer_timeout() -> void :

	_should_start_nextState = true
	return

func _physics_process(delta):
	if not _current_attack_behavior is JumpAttackBehavior:
		return
	if _should_start_nextState and _current_attack_behavior._has_landed and _current_attack_behavior._is_jumping == false:
		if _is_meca:
			SoundManager.play(meca_state_sound, 0, 0, true)
		elif _is_mutant:
			SoundManager.play(mutant_state_sound, 0, 0, true)
		else:
			SoundManager.play(change_state_sound, 0, 0, true)
		_current_state = 0
		_current_movement_behavior = _states[_current_state][2]
		_current_attack_behavior = _states[_current_state][3]
		on_state_changed(_current_state)
		_should_start_nextState = false
		return
