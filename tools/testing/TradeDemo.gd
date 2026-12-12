extends "res://tools/testing/CombatDemo.gd"
## Both players throwing the same attack: a clash that keeps going for as
## long as neither of them backs off.

func both(times: int, gap: int) -> void:
	for i in times:
		Input.action_press("p1_attack")
		Input.action_press("p2_attack")
		await wait(2)
		Input.action_release("p1_attack")
		Input.action_release("p2_attack")
		await wait(gap)


func routine() -> void:
	# 1. one clean clash
	place(692.0, 742.0)
	await wait(14)
	await both(1, 40)
	await wait(30)

	# 2. a long run of them, the streak building
	place(692.0, 742.0)
	await wait(12)
	await both(8, 15)
	await wait(50)

	# 3. one of them stops, and the other's attack lands
	place(692.0, 742.0)
	await wait(12)
	await both(3, 15)
	await press("p1_attack")
	await wait(70)
