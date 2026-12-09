extends FighterState
## Standing still. Decelerates residual velocity so stopping never slides.


func enter(_msg: Dictionary = {}) -> void:
	fighter.play_animation(AnimKeys.IDLE, true)
	fighter.animation_driver.reset_speed_scale()


func physics_update(delta: float) -> void:
	if _is_locked():
		return
	fighter.apply_braking(delta)
	fighter.play_animation(AnimKeys.IDLE)

	# Running is the only gait: any movement input goes straight to RUN.
	if fighter.move_input != Vector2.ZERO:
		state_machine.transition_to("run")
