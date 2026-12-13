extends "res://tools/testing/CombatDemo.gd"
## Special move 1 off Naruto's sheet: the charge, the sphere, the strike.

func routine() -> void:
	# 1. the whole move from neutral, at range, so the charge run shows
	place(560.0, 820.0)
	await wait(16)
	await press("p1_special")
	await wait(110)

	# 2. point blank, so the thrust and the hit read clearly
	place(690.0, 746.0)
	await wait(12)
	await press("p1_special")
	await wait(110)

	# 3. cancelled out of a landed combo
	place(688.0, 740.0)
	await wait(10)
	await press("p1_attack")
	await wait(8)
	await press("p1_attack")
	await wait(8)
	await press("p1_special")
	await wait(120)
