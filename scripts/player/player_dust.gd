extends Node3D
class_name PlayerDust

## Dust is not polish — it is a significant part of why the reference reads as
## weighty. Three one-shot emitters at the feet: footfall, takeoff, landing.
## The landing puff is deliberately bigger than the footfall one.

@export var footfall_amount: int = 8
@export var takeoff_amount: int = 14
@export var landing_amount: int = 26

@onready var _footfall: GPUParticles3D = $Footfall
@onready var _takeoff: GPUParticles3D = $Takeoff
@onready var _landing: GPUParticles3D = $Landing


func puff_footfall() -> void:
	_fire(_footfall, footfall_amount)


func puff_takeoff() -> void:
	_fire(_takeoff, takeoff_amount)


func puff_landing() -> void:
	_fire(_landing, landing_amount)


func _fire(p: GPUParticles3D, amount: int) -> void:
	if p == null:
		return
	p.amount = amount
	p.restart()
	p.emitting = true
