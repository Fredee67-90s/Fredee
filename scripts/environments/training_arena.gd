extends Node3D
## Training arena: spawns the ninja, attaches the HUD and handles respawning.
##
## The arena owns the wiring rather than the player or the HUD, so a second
## local player (Milestone 5) is added here without either of them changing.

@export var player_scene: PackedScene = preload("res://scenes/player/player.tscn")
@export var hud_scene: PackedScene = preload("res://scenes/ui/hud.tscn")
## Falling below this Y returns the ninja to the last spawn point.
@export var respawn_below_y: float = -12.0

var _player: Player
var _hud: ShinobiHUD
var _spawn_index: int = 0


func _ready() -> void:
	_spawn_player()
	_spawn_hud()
	_maybe_start_demo()


## Dev-only scripted playthrough, for recording the build. Off unless asked for
## on the command line, so it can never affect a normal run.
func _maybe_start_demo() -> void:
	if not OS.get_cmdline_user_args().has("demo"):
		return
	var driver = load("res://tools/demo_driver.gd").new()
	driver.player = _player
	driver.hud = _hud
	add_child(driver)
	driver.start()


func _spawn_player() -> void:
	_player = player_scene.instantiate() as Player
	add_child(_player)
	_player.global_position = _spawn_position(_spawn_index)


func _spawn_hud() -> void:
	_hud = hud_scene.instantiate() as ShinobiHUD
	add_child(_hud)
	# bind_player needs the player's @onready children, which exist only once it
	# is inside the tree; _ready has already run by this point.
	_hud.bind_player(_player)
	_hud.show_toast("Training Arena — move, run, jump, double jump", 4.0)


func _spawn_position(index: int) -> Vector3:
	var points := $SpawnPoints.get_children()
	if points.is_empty():
		return Vector3(0, 2, 0)
	var marker := points[index % points.size()] as Node3D
	return marker.global_position


func _physics_process(_delta: float) -> void:
	if _player and _player.global_position.y < respawn_below_y:
		_respawn()


func _respawn() -> void:
	_player.velocity = Vector3.ZERO
	_player.global_position = _spawn_position(_spawn_index)
	if _hud:
		_hud.show_toast("Respawned", 1.2)
