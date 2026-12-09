extends FighterState
## Normal locomotion: smooth acceleration, free 8-way direction, faces travel.


func enter(_msg: Dictionary = {}) -> void:
	fighter.play_animation(AnimKeys.WALK, true)


func physics_update(delta: float) -> void:
	if _is_locked():
		return
	var profile := fighter.movement_profile

	if fighter.move_input == Vector2.ZERO:
		fighter.apply_braking(delta)
		if not fighter.is_moving():
			state_machine.transition_to("idle")
			return
	else:
		fighter.apply_movement(delta, profile.walk_speed, profile.walk_acceleration)

	fighter.update_facing(delta)
	fighter.play_animation(AnimKeys.WALK)
	fighter.animation_driver.set_speed_scale(fighter.arena_speed(), profile.walk_speed)

	# Hand over to RUN only once the body is actually moving, so the transition
	# is a continuation of momentum rather than a jump cut.
	if fighter.wants_sprint and fighter.move_input != Vector2.ZERO:
		if fighter.arena_speed() >= profile.walk_speed * profile.run_enter_fraction:
			state_machine.transition_to("run")
