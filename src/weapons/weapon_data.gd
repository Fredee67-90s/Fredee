class_name WeaponData
extends Resource
##
## One weapon definition. Add a weapon by adding an entry to Arsenal; no
## other file needs to change.
##

@export var id: String = "pistol"
@export var display_name: String = "Sidearm"
@export var mag_size: int = 15
@export var reserve: int = 90
@export var damage: float = 24.0
@export var rpm: float = 420.0            ## rounds per minute
@export var automatic: bool = false
@export var spread_deg: float = 1.6       ## base cone
@export var spread_moving: float = 3.4    ## cone while running
@export var spread_crouch: float = 0.6    ## cone while crouched
@export var recoil: float = 2.2           ## degrees kicked per shot
@export var bullet_speed: float = 2600.0
@export var pellets: int = 1
@export var reload_time: float = 1.4
@export var range_px: float = 1400.0
@export var dual_capable: bool = true
@export var shake: float = 1.0
@export var headshot_multiplier: float = 2.5
@export var animation_prefix: String = "pistol"   ## -> "pistol_fire", "pistol_reload"

func shot_interval() -> float:
	return 60.0 / maxf(1.0, rpm)
