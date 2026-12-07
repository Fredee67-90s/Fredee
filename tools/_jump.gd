extends SceneTree
var _p: PlayerController
func _initialize() -> void: _run()

func _run() -> void:
	var w := (load("res://scenes/training_ground.tscn") as PackedScene).instantiate()
	root.add_child(w)
	_p = w.get_node("Player")
	await process_frame
	print("--- air time for a tap of N frames ---")
	for hold in [1, 2, 4, 8, 15, 30]:
		await _airtime(hold)
	print("--- double jump, first jump held, second press at N frames ---")
	var fails := []
	for d in [2, 6, 12, 20, 30, 40, 50, 55]:
		if not await _double(d): fails.append(d)
	print("failed at: ", fails if not fails.is_empty() else "none")
	print("--- landing near the edge of the 2m box ---")
	for off in [-0.2, 0.0, 0.2, 0.4, 0.6]:
		await _edge_land(off)
	quit()

func _place(pos: Vector3) -> void:
	_p.global_position = pos
	_p.velocity = Vector3.ZERO
	_p.set("_facing_yaw", 0.0)
	for i in 40:
		_p.touch_move = Vector2.ZERO
		_p.touch_naruto_held = false
		await physics_frame

func _airtime(hold: int) -> void:
	await _place(Vector3(18.0, 0.05, 20.0))
	_p.touch_jump_pressed()
	var peak := 0.0
	var n := 0
	for i in 200:
		if i == hold: _p.touch_jump_released()
		await physics_frame
		n += 1
		peak = maxf(peak, _p.global_position.y)
		if _p.is_on_floor() and i > 2: break
	print("  hold %2d frames (%.2fs): airborne %2d frames (%.2fs), peak %.2f m"
		% [hold, hold / 60.0, n, n / 60.0, peak])

func _double(delay: int) -> bool:
	await _place(Vector3(18.0, 0.05, 20.0))
	_p.touch_jump_pressed()
	for i in delay:
		await physics_frame
	var before := _p.velocity.y
	var was := _p.state_name()
	_p.touch_jump_released()
	await physics_frame
	_p.touch_jump_pressed()
	await physics_frame
	var ok := _p.state_name() == "DOUBLE_JUMP"
	print("  +%2d frames: %-11s vy %+6.2f -> %-12s vy %+6.2f  %s"
		% [delay, was, before, _p.state_name(), _p.velocity.y,
		   "fired" if ok else "DID NOT FIRE"])
	_p.touch_jump_released()
	return ok

func _edge_land(off: float) -> void:
	# Box spans z -10.2 .. -7.8. Drop straight down near its near edge.
	await _place(Vector3(0.0, 3.2, -7.8 - off))
	var n := 0
	for i in 160:
		_p.touch_move = Vector2.ZERO
		await physics_frame
		n += 1
		if _p.is_on_floor(): break
	var settled := _p.global_position
	for i in 60:
		_p.touch_move = Vector2.ZERO
		await physics_frame
	var drift := _p.global_position.distance_to(settled)
	print("  %.1fm in from the edge: landed y=%.2f %-12s then drifted %.2f m %s"
		% [off, _p.global_position.y,
		   "(on the box)" if _p.global_position.y > 1.5 else "(fell to ground)",
		   drift, "<-- SLID OFF" if drift > 0.5 else ""])
