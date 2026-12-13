extends "res://tools/testing/CombatDemo.gd"
## The third fighter, straight off his own sheet: his normals, his three
## directional cursed-energy specials, and the Ultimate Action he transforms
## with.  Naruto stands in as the opponent.

func fighters() -> PackedStringArray:
	return PackedStringArray(["Itadori", "Naruto"])


func routine() -> void:
	# 1. walk in and open with the light, then the forward command normal
	place(620.0, 760.0)
	await wait(16)
	await hold("p1_right", 24)
	await wait(4)
	await press("p1_attack")
	await wait(16)
	Input.action_press("p1_right")
	await press("p1_attack")
	await wait(6)
	Input.action_release("p1_right")
	await wait(50)

	# 2. the up command normal launches, then an air string on the way up
	place(700.0, 744.0)
	Input.action_press("p1_up")
	await wait(3)
	await press("p1_attack")
	await wait(16)
	Input.action_release("p1_up")
	await press("p1_jump")
	await wait(8)
	await press("p1_attack")
	await wait(10)
	await press("p1_attack")
	await wait(60)

	# 3. the down command normal
	place(700.0, 752.0)
	Input.action_press("p1_down")
	await wait(3)
	await press("p1_attack")
	await wait(6)
	Input.action_release("p1_down")
	await wait(50)

	# 4. neutral Y: the cursed-energy jab
	place(680.0, 770.0)
	await wait(12)
	await press("p1_special")
	await wait(70)

	# 5. forward + Y: the beam
	place(600.0, 800.0)
	await wait(12)
	Input.action_press("p1_right")
	await press("p1_special")
	await wait(6)
	Input.action_release("p1_right")
	await wait(90)

	# 6. up + Y: the rising pillar
	place(700.0, 756.0)
	await wait(12)
	Input.action_press("p1_up")
	await press("p1_special")
	await wait(6)
	Input.action_release("p1_up")
	await wait(100)

	# 7. down + Y: the slam
	place(700.0, 762.0)
	await wait(12)
	Input.action_press("p1_down")
	await press("p1_special")
	await wait(6)
	Input.action_release("p1_down")
	await wait(80)

	# 8. guard + special: Ultimate Action, his cursed-energy surge
	place(620.0, 880.0)
	await wait(12)
	Input.action_press("p1_guard")
	await press("p1_special")
	await wait(6)
	Input.action_release("p1_guard")
	await wait(115)

	# 9. and Naruto's Rasengan with the new sphere, for the effect
	place(690.0, 760.0)
	await wait(12)
	await press("p2_special")
	await wait(70)
	place(540.0, 860.0)
	await wait(12)
	Input.action_press("p2_left")
	await press("p2_special")
	await wait(6)
	Input.action_release("p2_left")
	await wait(110)
