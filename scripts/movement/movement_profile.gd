class_name MovementProfile
extends Resource
## Per-character movement tuning. Naruto and Sasuke get separate .tres files so
## they can feel different without any code branching on character identity.

@export_group("Speeds (px/sec)")
@export var walk_speed: float = 88.0
@export var run_speed: float = 215.0

@export_group("Feel")
## Higher = snappier pickup. Tuned so walking starts promptly without twitching.
@export var walk_acceleration: float = 950.0
## Slightly lower than walk accel so a run visibly builds rather than snapping on.
@export var run_acceleration: float = 780.0
## Applied when input is released. High enough to kill ice-skating.
@export var deceleration: float = 1500.0
## Extra braking when reversing direction, so turns read as turns.
@export var turn_deceleration: float = 2200.0
## Radians/sec the visual facing rotates toward the movement direction.
@export var facing_turn_rate: float = 18.0
## Below this speed the fighter is considered stopped (idle).
@export var idle_speed_threshold: float = 6.0
## Fraction of run_speed that must be reached before RUN is entered, so tapping
## sprint from standstill does not flicker walk/run.
@export var run_enter_fraction: float = 0.55

@export_group("Clash eligibility")
## Fraction of run_speed required for this fighter to be a valid clash party.
@export var clash_speed_fraction: float = 0.80

@export_group("Knockback")
@export var knockback_speed: float = 320.0
@export var knockback_duration: float = 0.55
@export var knockback_friction: float = 620.0


func speed_for_running(is_running: bool) -> float:
	return run_speed if is_running else walk_speed


func acceleration_for_running(is_running: bool) -> float:
	return run_acceleration if is_running else walk_acceleration


func clash_speed_threshold() -> float:
	return run_speed * clash_speed_fraction
