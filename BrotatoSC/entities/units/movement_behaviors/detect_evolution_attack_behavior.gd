class_name DetectEvolutionAttackBehavior
extends AttackBehavior

var attack_behavior_meca: AttackBehavior
var attack_behavior_mutant: AttackBehavior
var attack_behavior_normal: AttackBehavior
var _init_done = false
var _registered_behavior: AttackBehavior = null


func physics_process(delta: float) -> void :
	if _parent != null and is_instance_valid(_parent) and _init_done == false:
		_init_done = true
		force_evolution()
func force_evolution() -> void :
	var _e
	attack_behavior_meca = $AttackBehaviorMeca
	attack_behavior_mutant = $AttackBehaviorMutant
	attack_behavior_normal = $AttackBehaviorNormal

	if attack_behavior_normal != null:
		_e = attack_behavior_normal.init(_parent)
		_parent._current_attack_behavior = attack_behavior_normal

	if _parent._is_meca and attack_behavior_meca != null:
		_e = attack_behavior_meca.init(_parent)
		_parent._current_attack_behavior = attack_behavior_meca
	elif _parent._is_mutant and attack_behavior_mutant != null:
		_e = attack_behavior_mutant.init(_parent)
		_parent._current_attack_behavior = attack_behavior_mutant

	if _registered_behavior != null and _registered_behavior != _parent._current_attack_behavior:
		_parent.unregister_attack_behavior(_registered_behavior)

	_parent.register_attack_behavior(_parent._current_attack_behavior)
	_registered_behavior = _parent._current_attack_behavior

func init(parent: Node) -> Node:
	.init(parent)
	_init_done = false
	return self

func reset() -> void :
	.reset()
	force_evolution()
