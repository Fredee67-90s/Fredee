extends FighterState
## Sprint. A separate state, not "walk but faster": it uses its own animation
## key (AnimKeys.RUN) and its own acceleration curve, and it is the only state
## the Sprint Clash detector will accept.


func enter(_msg: Dictionary = {}) -> void:
	fighter.play_animation(AnimKeys.RUN, true)


func physics_update(delta: float) -> void:
	if _is_locked():
		return
	var profile := fighter.movement_profile

	if fighter.move_input == Vector2.ZERO:
		fighter.apply_braking(delta)
		state_machine.transition_to("idle" if not fighter.is_moving() else "walk")
		return

	if not fighter.wants_sprint:
		# Release sprint: keep the momentum and let walk bleed it off, so the
		# run->walk transition is smooth rather than an instant speed drop.
		state_machine.transition_to("walk")
		return

	fighter.apply_movement(delta, profile.run_speed, profile.run_acceleration)
	fighter.update_facing(delta)
	fighter.play_animation(AnimKeys.RUN)
	fighter.animation_driver.set_speed_scale(fighter.arena_speed(), profile.run_speed)
