extends FighterState
## Standing. Decelerates any residual velocity so stopping never slides.


func enter(_msg: Dictionary = {}) -> void:
	fighter.play_animation(AnimKeys.IDLE, true)
	fighter.animation_driver.reset_speed_scale()


func physics_update(delta: float) -> void:
	if _is_locked():
		return
	fighter.apply_braking(delta)
	fighter.play_animation(AnimKeys.IDLE)

	if fighter.move_input != Vector2.ZERO:
		state_machine.transition_to("run" if _should_run() else "walk")


func _should_run() -> bool:
	# From a standstill, always pass through walk first so the run ramps up
	# instead of snapping to full speed.
	return false
