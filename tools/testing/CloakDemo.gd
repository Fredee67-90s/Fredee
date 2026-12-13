extends "res://tools/testing/CombatDemo.gd"
## The cloaked Sasuke off sheet D, every row read from its own label: the
## three-part sword combo, the strong attack and its four directions, then
## Katon, Chidori, Amaterasu, Tsukuyomi and the Amaterasu-Chidori.

func fighters() -> PackedStringArray:
	return PackedStringArray(["SasukeCloak", "Itadori"])


func routine() -> void:
	place(640.0, 770.0)
	await wait(16)
	await hold("p1_right", 22)
	await wait(4)
	for i in 3:
		await press("p1_attack")
		await wait(12)
	await wait(45)

	# the strong attack, then its four directions - the sheet draws these as
	# throws, with the other fighter already in the frames
	place(690.0, 756.0)
	await wait(10)
	await press("p1_attack")
	await wait(10)
	await press("p1_attack")
	await wait(55)
	for dir in ["p1_right", "p1_up", "p1_down", "p1_left"]:
		place(690.0, 752.0)
		await wait(10)
		await press("p1_attack")
		await wait(9)
		Input.action_press(dir)
		await press("p1_attack")
		await wait(6)
		Input.action_release(dir)
		await wait(60)

	# forward + special: Katon
	place(680.0, 764.0)
	await wait(12)
	Input.action_press("p1_right")
	await press("p1_special")
	await wait(6)
	Input.action_release("p1_right")
	await wait(60)

	# neutral special: Chidori, charging the gap
	place(620.0, 830.0)
	await wait(12)
	await press("p1_special")
	await wait(80)

	# up + special: Amaterasu
	place(690.0, 756.0)
	await wait(12)
	Input.action_press("p1_up")
	await press("p1_special")
	await wait(6)
	Input.action_release("p1_up")
	await wait(70)

	# down + special: Tsukuyomi
	place(690.0, 752.0)
	await wait(12)
	Input.action_press("p1_down")
	await press("p1_special")
	await wait(6)
	Input.action_release("p1_down")
	await wait(80)

	# special in the air: Amaterasu-Chidori
	place(600.0, 800.0)
	await wait(12)
	await press("p1_jump")
	await wait(8)
	await press("p1_special")
	await wait(120)
