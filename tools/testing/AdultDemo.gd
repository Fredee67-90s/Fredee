extends "res://tools/testing/CombatDemo.gd"
## Adult Sasuke off sheet B: the four-hit light combo, the strong attack and
## its three directions, the air pair, then his base specials - Chidori,
## Katon, Shinra Tensei, Amaterasu and the air Katon - and finally the
## chakra charge into Rinnegan, which swaps the whole special set out for
## Chidori Eisou, Banshou Ten'in, Chibaku Tensei, Chidori Nagashi and the
## air Kuchiyose.

func fighters() -> PackedStringArray:
	return PackedStringArray(["SasukeAdult", "Naruto"])


func routine() -> void:
	# --- 1. walk in, four-hit light combo ---------------------------------
	place(640.0, 772.0)
	await wait(16)
	await hold("p1_right", 24)
	await wait(4)
	for i in 4:
		await press("p1_attack")
		await wait(11)
	await wait(50)

	# --- 2. the strong attack, then up and down ---------------------------
	place(690.0, 758.0)
	await wait(10)
	await press("p1_attack")
	await wait(10)
	await press("p1_attack")
	await wait(55)
	for dir in ["p1_right", "p1_up", "p1_down"]:
		place(690.0, 754.0)
		await wait(10)
		await press("p1_attack")
		await wait(9)
		Input.action_press(dir)
		await press("p1_attack")
		await wait(6)
		Input.action_release(dir)
		await wait(60)

	# --- 3. the air pair ---------------------------------------------------
	place(650.0, 760.0)
	await wait(10)
	await press("p1_jump")
	await wait(8)
	await press("p1_attack")
	await wait(14)
	await press("p1_attack")
	await wait(60)

	# --- 4. neutral special: Chidori --------------------------------------
	place(620.0, 830.0)
	await wait(12)
	await press("p1_special")
	await wait(110)

	# --- 5. forward + special: Katon --------------------------------------
	place(680.0, 768.0)
	await wait(12)
	Input.action_press("p1_right")
	await press("p1_special")
	await wait(6)
	Input.action_release("p1_right")
	await wait(60)

	# --- 6. up + special: Shinra Tensei -----------------------------------
	place(690.0, 758.0)
	await wait(12)
	Input.action_press("p1_up")
	await press("p1_special")
	await wait(6)
	Input.action_release("p1_up")
	await wait(70)

	# --- 7. down + special: Amaterasu -------------------------------------
	place(690.0, 754.0)
	await wait(12)
	Input.action_press("p1_down")
	await press("p1_special")
	await wait(6)
	Input.action_release("p1_down")
	await wait(60)

	# --- 8. special in the air: Katon ------------------------------------
	place(640.0, 790.0)
	await wait(12)
	await press("p1_jump")
	await wait(8)
	await press("p1_special")
	await wait(70)

	# --- 9. guard + special: the chakra charge into Rinnegan -------------
	place(600.0, 840.0)
	await wait(14)
	Input.action_press("p1_guard")
	await press("p1_special")
	await wait(6)
	Input.action_release("p1_guard")
	await wait(60)

	# --- 10. and the five moves only that form has -----------------------
	# place() leaves the form alone, so each one gets a clean, close setup
	# neutral: Chidori Eisou
	place(660.0, 742.0)
	await wait(10)
	await press("p1_special")
	await wait(70)
	# forward: Banshou Ten'in
	place(660.0, 748.0)
	await wait(10)
	Input.action_press("p1_right")
	await press("p1_special")
	await wait(6)
	Input.action_release("p1_right")
	await wait(55)
	# up: Chibaku Tensei
	place(660.0, 736.0)
	await wait(10)
	Input.action_press("p1_up")
	await press("p1_special")
	await wait(6)
	Input.action_release("p1_up")
	await wait(60)
	# down: Chidori Nagashi
	place(660.0, 734.0)
	await wait(10)
	Input.action_press("p1_down")
	await press("p1_special")
	await wait(6)
	Input.action_release("p1_down")
	await wait(55)
	# in the air: the Kuchiyose
	place(660.0, 744.0)
	await wait(10)
	await press("p1_jump")
	await wait(8)
	await press("p1_special")
	await wait(80)
