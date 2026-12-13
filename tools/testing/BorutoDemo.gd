extends "res://tools/testing/CombatDemo.gd"
## Boruto off sheet C - the sheet with no labels on it.  Every row here was
## placed by comparing its poses with the labelled sheets, so this clip is the
## evidence: the two-hit sword chain, the palm strike and its forward and
## upward versions, the air thrust, then the thrown sword, the chakra blade,
## the chakra bolt, the air lance, and the Karma hand going up.

func fighters() -> PackedStringArray:
	return PackedStringArray(["Boruto", "Naruto"])


func routine() -> void:
	# --- 1. walk in, two-hit sword chain ---------------------------------
	place(640.0, 772.0)
	await wait(16)
	await hold("p1_right", 24)
	await wait(4)
	for i in 2:
		await press("p1_attack")
		await wait(12)
	await wait(45)

	# --- 2. palm strike, then forward and up -----------------------------
	place(690.0, 756.0)
	await wait(10)
	await press("p1_attack")
	await wait(10)
	await press("p1_attack")
	await wait(55)
	for dir in ["p1_right", "p1_up"]:
		place(690.0, 752.0)
		await wait(10)
		await press("p1_attack")
		await wait(9)
		Input.action_press(dir)
		await press("p1_attack")
		await wait(6)
		Input.action_release(dir)
		await wait(60)

	# --- 3. the air thrust -----------------------------------------------
	place(650.0, 752.0)
	await wait(10)
	await press("p1_jump")
	await wait(8)
	await press("p1_attack")
	await wait(55)

	# --- 4. forward + special: the sword leaves his hand -----------------
	place(620.0, 830.0)
	await wait(12)
	Input.action_press("p1_right")
	await press("p1_special")
	await wait(6)
	Input.action_release("p1_right")
	await wait(80)

	# --- 5. neutral special: the chakra blade, driven in -----------------
	place(630.0, 800.0)
	await wait(12)
	await press("p1_special")
	await wait(80)

	# --- 6. down + special: the chakra bolt ------------------------------
	place(620.0, 810.0)
	await wait(12)
	Input.action_press("p1_down")
	await press("p1_special")
	await wait(6)
	Input.action_release("p1_down")
	await wait(70)

	# --- 7. special in the air: the long chakra lance --------------------
	place(650.0, 760.0)
	await wait(12)
	await press("p1_jump")
	await wait(8)
	await press("p1_special")
	await wait(70)

	# --- 8. guard + special: the Karma hand goes up ----------------------
	place(640.0, 790.0)
	await wait(14)
	Input.action_press("p1_guard")
	await press("p1_special")
	await wait(6)
	Input.action_release("p1_guard")
	await wait(70)
	# and the same chakra blade, now in Karma
	place(660.0, 742.0)
	await wait(10)
	await press("p1_special")
	await wait(80)
