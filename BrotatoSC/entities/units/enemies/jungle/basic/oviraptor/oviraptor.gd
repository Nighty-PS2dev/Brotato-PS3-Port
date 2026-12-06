class_name Oviraptor
extends Enemy


func respawn() -> void :
	.respawn()
	self.visible = false
	if self._hurtbox:
		self._hurtbox.disable()
	if self._hitbox:
		self._hitbox.disable()
	if self._collision:
		self._collision.disabled = true
	_current_movement_behavior.init(self)
