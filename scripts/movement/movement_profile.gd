class_name MovementProfile
extends Resource
## Per-character movement tuning. Naruto and Sasuke get separate .tres files so
## they can feel different without any code branching on character identity.

@export_group("Speeds (px/sec)")
## The only locomotion speed. There is no walk gait.
@export var run_speed: float = 215.0

@export_group("Feel")
## How quickly the fighter builds to top speed from a standstill.
@export var run_acceleration: float = 780.0
## Applied when input is released. High enough to kill ice-skating.
@export var deceleration: float = 1500.0
## Extra braking when reversing direction, so turns read as turns.
@export var turn_deceleration: float = 2200.0
## Radians/sec the visual facing rotates toward the movement direction.
@export var facing_turn_rate: float = 18.0
## Below this speed the fighter is considered stopped (idle).
@export var idle_speed_threshold: float = 6.0
@export_group("Clash eligibility")
## Fraction of run_speed required for this fighter to be a valid clash party.
@export var clash_speed_fraction: float = 0.80

@export_group("Knockback")
@export var knockback_speed: float = 320.0
@export var knockback_duration: float = 0.55
@export var knockback_friction: float = 620.0


func clash_speed_threshold() -> float:
	return run_speed * clash_speed_fraction
