extends FighterState
## Driven backwards after losing the clash, then recovers control.

var _timer: float = 0.0


func enter(_msg: Dictionary = {}) -> void:
	_timer = fighter.movement_profile.knockback_duration
	fighter.velocity = fighter.knockback_velocity
	fighter.play_animation(AnimKeys.KNOCKBACK, true)


func physics_update(delta: float) -> void:
	_timer -= delta
	fighter.velocity = fighter.velocity.move_toward(
		Vector2.ZERO, fighter.movement_profile.knockback_friction * delta
	)
	fighter.play_animation(AnimKeys.KNOCKBACK)
	if _timer <= 0.0:
		state_machine.transition_to("idle")
