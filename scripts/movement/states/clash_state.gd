extends FighterState
## Held while the ClashSequence drives this body. The state itself does nothing
## except refuse to move — all positioning and animation comes from the
## sequence director, so both fighters stay perfectly synchronised.


func enter(_msg: Dictionary = {}) -> void:
	fighter.velocity = Vector2.ZERO
	fighter.animation_driver.reset_speed_scale()


func physics_update(_delta: float) -> void:
	fighter.velocity = Vector2.ZERO
