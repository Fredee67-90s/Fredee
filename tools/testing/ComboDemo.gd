extends "res://tools/testing/CombatDemo.gd"
## Short clip: just the combos, to judge the pacing between hits.

func routine() -> void:
	place(690.0, 738.0)
	await wait(14)
	for i in 4:
		await press("p1_attack")
		await wait(8)
	await wait(36)

	place(690.0, 738.0)
	await wait(10)
	for i in 4:
		await press("p1_attack")
		await wait(8)
	await wait(30)

	place(700.0, 748.0)
	await wait(10)
	for i in 3:
		await press("p2_attack")
		await wait(9)
	await wait(40)
