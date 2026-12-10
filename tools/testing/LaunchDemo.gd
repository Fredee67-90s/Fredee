extends "res://tools/testing/CombatDemo.gd"
## Short clip for the uppercut: the launch arc, the tumble, the hard landing,
## and the new contact spark that replaced the white body flash.

func uppercut(who: String) -> void:
	Input.action_press(who + "_up")
	await wait(3)
	await press(who + "_attack")
	await wait(10)
	Input.action_release(who + "_up")


func routine() -> void:
	# 1. plain uppercut: Naruto sends Sasuke up and he lands in a knockdown
	place(690.0, 734.0)
	await wait(14)
	await uppercut("p1")
	await wait(90)

	# 2. combo into the launcher - the fourth light also launches now
	place(686.0, 732.0)
	await wait(10)
	for i in 4:
		await press("p1_attack")
		await wait(8)
	await wait(95)

	# 3. launch, then chase him into the air and hit him on the way up
	place(690.0, 734.0)
	await wait(10)
	await uppercut("p1")
	await wait(6)
	await press("p1_jump")
	await wait(8)
	await press("p1_attack")
	await wait(85)

	# 4. Sasuke's turn, so both uppercuts are on the clip
	place(742.0, 698.0)
	await wait(12)
	await uppercut("p2")
	await wait(95)
