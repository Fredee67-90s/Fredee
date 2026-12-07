extends SceneTree
var _p: PlayerController
var _rig
func _initialize() -> void: _run()

func _pct(offset: float) -> float:
	var cam: Camera3D = _rig.get_camera()
	var v := float(cam.get_viewport().get_visible_rect().size.y)
	return cam.unproject_position(_p.global_position + Vector3.UP * offset).y / v * 100.0

func _run() -> void:
	var w := (load("res://scenes/training_ground.tscn") as PackedScene).instantiate()
	root.add_child(w)
	_p = w.get_node("Player")
	_rig = w.get_node("CameraRig")
	await process_frame
	await _settled("idle", Vector2.ZERO, false, 60)
	await _settled("run", Vector2(0, -1), false, 120)
	await _settled("naruto", Vector2(0, -1), true, 160)

	await _box_jump(false)
	await _box_jump(true)
	await _step_off(false)
	await _step_off(true)
	quit()

## Walking off the top of the 4m box. The drop is the hard direction: the
## camera's vertical lag holds it high while the character falls away from
## it, so he sinks in frame rather than climbing out of it.
func _step_off(clamped: bool) -> void:
	_rig.max_feet_fraction = 0.94 if clamped else 9.0
	_rig.min_head_fraction = 0.04 if clamped else -9.0
	_rig.set("_frame_fix", 0.0)
	_p.global_position = Vector3(8.4, 4.05, -8.4)
	_p.velocity = Vector3.ZERO
	_p.set("_facing_yaw", 0.0)
	_rig.set("_yaw", 0.0)
	for i in 50:
		_p.touch_move = Vector2.ZERO
		_p.touch_naruto_held = false
		await physics_frame
	var low := 0.0
	for i in 150:
		_p.touch_move = Vector2(0.0, -1.0) if i < 60 else Vector2.ZERO
		await physics_frame
		low = maxf(low, _pct(0.0))
	print("step off the 4m box,  clamp %-3s: feet reached %5.0f%% %s"
		% ["ON" if clamped else "OFF", low,
		   "OFF SCREEN" if low > 100.0 else "on screen"])

## A real run-and-jump onto the 2m box: nearly three metres of climb and then
## a dead stop. This is the case that put the feet off the bottom.
func _box_jump(clamped: bool) -> void:
	_rig.max_feet_fraction = 0.94 if clamped else 9.0
	_rig.min_head_fraction = 0.04 if clamped else -9.0
	_rig.set("_frame_fix", 0.0)
	_p.global_position = Vector3(0.0, 0.05, 7.5)
	_p.velocity = Vector3.ZERO
	_p.set("_facing_yaw", 0.0)
	_rig.set("_yaw", 0.0)
	for i in 40:
		_p.touch_move = Vector2.ZERO
		_p.touch_naruto_held = false
		await physics_frame
	var F := Vector2(0.0, -1.0)
	while _p.global_position.z > -1.2:
		_p.touch_move = F
		await physics_frame
	_p.touch_jump_pressed()
	var low := 0.0
	var high := 100.0
	for i in 30:
		_p.touch_move = F
		await physics_frame
		low = maxf(low, _pct(0.0)); high = minf(high, _pct(1.62))
	_p.touch_jump_released()
	var air := 0
	while not _p.is_on_floor() and air < 150:
		_p.touch_move = F
		await physics_frame
		air += 1
		low = maxf(low, _pct(0.0)); high = minf(high, _pct(1.62))
	for i in 70:
		_p.touch_move = Vector2.ZERO
		await physics_frame
		low = maxf(low, _pct(0.0)); high = minf(high, _pct(1.62))
	print("run-jump onto 2m box, clamp %-3s: feet reached %5.0f%% %-10s head reached %4.0f%% %s"
		% ["ON" if clamped else "OFF", low,
		   "OFF SCREEN" if low > 100.0 else "on screen",
		   high, "OFF SCREEN" if high < 0.0 else "on screen"])

func _settled(label: String, move: Vector2, nar: bool, n: int) -> void:
	_p.global_position = Vector3(18.0, 0.05, 22.0)
	_p.velocity = Vector3.ZERO
	for i in 40:
		_p.touch_move = Vector2.ZERO
		_p.touch_naruto_held = false
		await physics_frame
	for i in n:
		_p.touch_move = move
		_p.touch_naruto_held = nar
		await physics_frame
	var cam: Camera3D = _rig.get_camera()
	print("%-7s feet %5.1f%%  head %5.1f%%  character %4.1f%% of frame  (fov %.0f, dist %.1f)"
		% [label, _pct(0.0), _pct(1.62), _pct(0.0) - _pct(1.62), cam.fov,
		   _rig.get("_distance")])
