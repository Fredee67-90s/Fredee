extends "res://tools/testing/CombatDemo.gd"
## Special move 1 off Naruto's sheet.  The label covers two complete versions,
## so the clip shows both: the solo one he forms himself, and the
## clone-assisted one that charges in.

func routine() -> void:
	# 1. solo Rasengan, point blank: he forms it front-on, then thrusts
	place(690.0, 752.0)
	await wait(16)
	await press("p1_special")
	await wait(90)

	# 2. the same move from a step back, so the sphere and the step-in read
	place(680.0, 768.0)
	await wait(12)
	await press("p1_special")
	await wait(90)

	# 3. forward + special: the clone shapes it, then he charges the gap
	place(500.0, 850.0)
	await wait(16)
	Input.action_press("p1_right")
	await press("p1_special")
	await wait(6)
	Input.action_release("p1_right")
	await wait(110)

	# 4. cancelled straight out of a landed light combo
	place(688.0, 744.0)
	await wait(10)
	await press("p1_attack")
	await wait(8)
	await press("p1_attack")
	await wait(8)
	await press("p1_special")
	await wait(100)
