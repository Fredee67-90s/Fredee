extends "res://tools/testing/DemoRecorder.gd"
## Combat showcase clip.

func place(ax: float, bx: float) -> void:
	var p1 := stage.p1
	var p2 := stage.p2
	for a in ["p1_left","p1_right","p1_up","p1_down","p1_jump","p1_dash","p1_attack","p1_guard",
			  "p2_left","p2_right","p2_up","p2_down","p2_jump","p2_dash","p2_attack","p2_guard"]:
		Input.action_release(a)
	p1.global_position = Vector2(ax, stage.ground_y)
	p2.global_position = Vector2(bx, stage.ground_y)
	p1.velocity = Vector2.ZERO
	p2.velocity = Vector2.ZERO
	p1.health = p1.max_health
	p2.health = p2.max_health
	p1.guard_meter = p1.max_guard
	p2.guard_meter = p2.max_guard
	p1.combo_hits = 0
	p2.combo_hits = 0
	p1._set_state(Fighter.S.IDLE, true)
	p2._set_state(Fighter.S.IDLE, true)
	await wait(8)


func routine() -> void:
	# 1. walk in and open with the four-hit light combo
	place(640.0, 760.0)
	await wait(16)
	await hold("p1_right", 26)
	await wait(4)
	for i in 4:
		await press("p1_attack")
		await wait(10)
	await wait(50)

	# 2. Sasuke blocks a string, then the guard breaks
	place(690.0, 736.0)
	Input.action_press("p2_guard")
	await wait(10)
	for i in 3:
		await press("p1_attack")
		await wait(13)
	await wait(20)
	stage.p2.guard_meter = 12.0
	await press("p1_attack")
	await wait(50)
	Input.action_release("p2_guard")
	await wait(20)

	# 3. launcher, then an air attack on the way up
	place(690.0, 734.0)
	Input.action_press("p1_up")
	await wait(3)
	await press("p1_attack")
	await wait(16)
	Input.action_release("p1_up")
	await press("p1_jump")
	await wait(8)
	await press("p1_attack")
	await wait(60)

	# 4. Sasuke answers with his own sword combo
	place(700.0, 748.0)
	await wait(10)
	for i in 3:
		await press("p2_attack")
		await wait(12)
	await wait(45)

	# 5. forward strong attacks from both sides
	place(660.0, 790.0)
	Input.action_press("p1_right")
	await wait(4)
	await press("p1_attack")
	await wait(45)
	Input.action_release("p1_right")
	place(660.0, 790.0)
	Input.action_press("p2_left")
	await wait(4)
	await press("p2_attack")
	await wait(55)
	Input.action_release("p2_left")
	await wait(30)
