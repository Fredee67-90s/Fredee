extends FighterState
## The only locomotion state. There is no walk: the fighter either stands or
## runs. Acceleration still ramps up to top speed, so contact made while
## still speeding up is not treated as a full-commitment charge.


func enter(_msg: Dictionary = {}) -> void:
	fighter.play_animation(AnimKeys.RUN, true)


func physics_update(delta: float) -> void:
	if _is_locked():
		return
	var profile := fighter.movement_profile

	if fighter.move_input == Vector2.ZERO:
		fighter.apply_braking(delta)
		if not fighter.is_moving():
			state_machine.transition_to("idle")
		return

	fighter.apply_movement(delta, profile.run_speed, profile.run_acceleration)
	fighter.update_facing(delta)
	fighter.play_animation(AnimKeys.RUN)
	fighter.animation_driver.set_speed_scale(fighter.arena_speed(), profile.run_speed)
