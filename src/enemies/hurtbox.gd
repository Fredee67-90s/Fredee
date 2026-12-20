extends Area2D
##
## Forwards bullet hits to the body that owns this hurtbox, so damage can be
## tuned per body part later without the bullet knowing anything about it.
##

@export var damage_multiplier: float = 1.0
var owner_body: Node = null


func take_damage(amount: float, dir: Vector2, from: Node = null, crit: bool = false) -> void:
	if owner_body != null and owner_body.has_method("take_damage"):
		owner_body.call("take_damage", amount * damage_multiplier, dir, from, crit)


func head_height() -> float:
	if owner_body != null and owner_body.has_method("head_height"):
		return owner_body.call("head_height")
	return 64.0
