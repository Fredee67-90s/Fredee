extends Node
## Dev-only: drives the ninja through a scripted routine so the build can be
## recorded without a human at the controls.
##
## It writes into PlayerInput exactly as the touch HUD does, so what gets
## recorded is the real movement, camera and animation code — not a special
## path through it.
##
## Steps give a direction in WORLD space. The driver converts that into stick
## input against the live camera yaw every frame, so the camera can orbit all
## the way round while the ninja keeps running in a straight line. That is what
## makes the sprint pose readable from the side.
##
## Run with:  --write-movie out.avi --fixed-fps 30 -- demo

var player: Player
var hud: ShinobiHUD

var _step: int = 0
var _step_t: float = 0.0
var _steps: Array = []


func _ready() -> void:
	# dir: world-space direction (x, z). look: camera drag pixels per second.
	_steps = [
		{"dur": 2.0, "cap": "Idle", "dir": Vector2.ZERO, "look": Vector2(70, 0)},
		{"dur": 2.5, "cap": "Walk  —  partial stick", "dir": Vector2(0, -1), "mag": 0.42},
		{"dur": 3.0, "cap": "Run  —  full stick", "dir": Vector2(0, -1), "look": Vector2(60, 0)},
		{"dur": 6.5, "cap": "Sprint  —  ninja run", "dir": Vector2(0, -1), "sprint": true,
			"look": Vector2(215, 0)},
		{"dur": 2.0, "cap": "Jump", "dir": Vector2(0, -1), "jump_at": [0.4]},
		{"dur": 3.0, "cap": "Double jump", "dir": Vector2(0, -1), "jump_at": [0.3, 0.8]},
		{"dur": 2.0, "cap": "Turning at speed", "dir": Vector2(1, 0), "sprint": true},
		{"dur": 1.0, "cap": "", "dir": Vector2.ZERO, "teleport": Vector3(-25, 13.6, 17),
			"face": Vector2(0, 1)},
		{"dur": 4.5, "cap": "Rooftop run, fall, landing", "dir": Vector2(0, 1), "sprint": true,
			"look": Vector2(40, 0)},
		{"dur": 2.5, "cap": "Sprinting drains chakra", "dir": Vector2(0, -1), "sprint": true},
		{"dur": 4.0, "cap": "Idle  —  KayKit Rogue, CC0", "dir": Vector2.ZERO,
			"look": Vector2(130, 0)},
	]
	_begin_step(_steps[0])


func _process(delta: float) -> void:
	if player == null:
		return
	if _step >= _steps.size():
		get_tree().quit()
		return

	var s: Dictionary = _steps[_step]
	_step_t += delta
	if _step_t >= float(s["dur"]):
		_step += 1
		_step_t = 0.0
		if _step < _steps.size():
			_begin_step(_steps[_step])
		return

	var pi := player.player_input
	pi.touch_move_axis = _stick_for(s.get("dir", Vector2.ZERO)) * float(s.get("mag", 1.0))
	pi.touch_sprint_held = s.get("sprint", false)
	pi.look_delta += s.get("look", Vector2.ZERO) * delta

	for jt in s.get("jump_at", []):
		if _step_t >= float(jt) and _step_t - delta < float(jt):
			pi.press_jump()
			pi.touch_jump_held = true
	if s.has("jump_at") and _step_t > float(s["jump_at"][-1]) + 0.22:
		pi.touch_jump_held = false


## Converts a world-space (x, z) direction into the stick value that produces
## it under the camera's current yaw.
func _stick_for(world_dir: Vector2) -> Vector2:
	if world_dir.length_squared() < 0.0001:
		return Vector2.ZERO
	var d := world_dir.normalized()
	var yaw := player.camera_pivot.get_yaw()
	var c := cos(yaw)
	var sn := sin(yaw)
	# Inverse of the camera-relative basis the movement controller builds.
	return Vector2(d.x * c - d.y * sn, -d.x * sn - d.y * c)


func _begin_step(s: Dictionary) -> void:
	if s.has("teleport"):
		player.velocity = Vector3.ZERO
		player.global_position = s["teleport"]
	var cap: String = s.get("cap", "")
	if hud and cap != "":
		hud.show_toast(cap, float(s["dur"]))


func start() -> void:
	pass
