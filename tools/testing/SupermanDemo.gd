extends "res://tools/testing/CombatDemo.gd"
## Superman off sheet E - every row on that sheet carries its own printed
## label, so this is a straight read: the three-hit chain, the strong attack
## and its three directions, the air pair, then heat vision, the Ice Breath
## super with its effect, and the Big Rock super.

func fighters() -> PackedStringArray:
	return PackedStringArray(["Superman", "Naruto"])


func routine() -> void:
	# --- 1. walk in, three-hit chain --------------------------------------
	place(640.0, 768.0)
	await wait(16)
	await hold("p1_right", 22)
	await wait(4)
	for i in 3:
		await press("p1_attack")
		await wait(11)
	await wait(45)

	# --- 2. the strong attack, then forward, up and down ------------------
	place(690.0, 756.0)
	await wait(10)
	await press("p1_attack")
	await wait(10)
	await press("p1_attack")
	await wait(50)
	for dir in ["p1_right", "p1_up", "p1_down"]:
		place(690.0, 752.0)
		await wait(10)
		await press("p1_attack")
		await wait(9)
		Input.action_press(dir)
		await press("p1_attack")
		await wait(6)
		Input.action_release(dir)
		await wait(60)

	# --- 3. the air pair ---------------------------------------------------
	place(650.0, 756.0)
	await wait(10)
	await press("p1_jump")
	await wait(8)
	await press("p1_attack")
	await wait(14)
	await press("p1_attack")
	await wait(55)

	# --- 4. neutral special: heat vision ----------------------------------
	place(620.0, 810.0)
	await wait(12)
	await press("p1_special")
	await wait(70)

	# --- 5. forward + special: the Ice Breath super -----------------------
	place(620.0, 820.0)
	await wait(12)
	Input.action_press("p1_right")
	await press("p1_special")
	await wait(6)
	Input.action_release("p1_right")
	await wait(90)

	# --- 6. up + special: the Big Rock super ------------------------------
	place(630.0, 790.0)
	await wait(12)
	Input.action_press("p1_up")
	await press("p1_special")
	await wait(6)
	Input.action_release("p1_up")
	await wait(120)

	# --- 7. down + special: the crouching jab -----------------------------
	place(690.0, 748.0)
	await wait(12)
	Input.action_press("p1_down")
	await press("p1_special")
	await wait(6)
	Input.action_release("p1_down")
	await wait(50)
