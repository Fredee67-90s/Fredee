extends "res://tools/testing/CombatDemo.gd"
## Combo flow: strings running into each other instead of each one ending
## in recovery.

func routine() -> void:
	# 1. the plain light string, for comparison
	place(688.0, 740.0)
	await wait(14)
	for i in 4:
		await press("p1_attack")
		await wait(7)
	await wait(45)

	# 2. two lights, then cancel forward into the strong
	place(688.0, 740.0)
	await wait(10)
	await press("p1_attack")
	await wait(8)
	await press("p1_attack")
	await wait(8)
	Input.action_press("p1_right")
	await wait(2)
	await press("p1_attack")
	await wait(4)
	Input.action_release("p1_right")
	await wait(55)

	# 3. light, launcher, jump cancel, air string - one continuous combo
	place(688.0, 740.0)
	await wait(10)
	await press("p1_attack")
	await wait(8)
	Input.action_press("p1_up")
	await wait(2)
	await press("p1_attack")
	await wait(10)
	Input.action_release("p1_up")
	await press("p1_jump")
	await wait(7)
	await press("p1_attack")
	await wait(7)
	await press("p1_attack")
	await wait(80)

	# 4. Sasuke's own string into his forward strong
	place(700.0, 752.0)
	await wait(10)
	await press("p2_attack")
	await wait(9)
	await press("p2_attack")
	await wait(9)
	Input.action_press("p2_left")
	await wait(2)
	await press("p2_attack")
	await wait(4)
	Input.action_release("p2_left")
	await wait(55)
