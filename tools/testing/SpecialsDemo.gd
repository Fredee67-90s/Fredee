extends "res://tools/testing/CombatDemo.gd"
## Every special move still left on the two sheets, in one clip:
## Naruto's Kage Bunshin, Rising Oodama Rasengan, Kuchiyose no Jutsu, the
## Kyuubi Chakra Mode transformation with its rushing strike, and the Fuuton
## Rasen Shuriken that takes him up to Kurama mode - then Sasuke's whole set,
## Katon, Chidori, Kirin and Tsukuyomi.

func routine() -> void:
	# --- 1. Kage Bunshin: the clone barrage, jumped into -------------------
	place(640.0, 760.0)
	await wait(14)
	await press("p1_jump")
	await wait(9)
	await press("p1_special")
	await wait(80)

	# --- 2. Rising Oodama Rasengan: up + special, a launcher ---------------
	place(700.0, 762.0)
	await wait(12)
	Input.action_press("p1_up")
	await press("p1_special")
	await wait(6)
	Input.action_release("p1_up")
	await wait(100)

	# --- 3. Kuchiyose no Jutsu: down + special -----------------------------
	place(700.0, 756.0)
	await wait(12)
	Input.action_press("p1_down")
	await press("p1_special")
	await wait(6)
	Input.action_release("p1_down")
	await wait(80)

	# --- 4. Kyuubi Chakra Mode, then the rush only that form has -----------
	place(640.0, 860.0)
	await wait(12)
	Input.action_press("p1_guard")
	await press("p1_special")
	await wait(6)
	Input.action_release("p1_guard")
	await wait(56)
	await press("p1_special")
	await wait(70)

	# --- 5. and up again into Kurama mode, throwing the Rasen Shuriken -----
	stage.p1.global_position = Vector2(600.0, stage.ground_y)
	stage.p2.global_position = Vector2(830.0, stage.ground_y)
	stage.p2.health = stage.p2.max_health
	stage.p1._set_state(Fighter.S.IDLE, true)
	await wait(14)
	Input.action_press("p1_guard")
	await press("p1_special")
	await wait(6)
	Input.action_release("p1_guard")
	await wait(110)
	stage.p1.enter_form("")

	# --- 6. Sasuke: Katon, forward + special -------------------------------
	place(680.0, 770.0)
	await wait(12)
	Input.action_press("p2_left")
	await press("p2_special")
	await wait(6)
	Input.action_release("p2_left")
	await wait(85)

	# --- 7. Chidori: neutral special, he charges the gap -------------------
	place(640.0, 840.0)
	await wait(12)
	await press("p2_special")
	await wait(90)

	# --- 8. Kirin: up + special --------------------------------------------
	place(700.0, 772.0)
	await wait(12)
	Input.action_press("p2_up")
	await press("p2_special")
	await wait(6)
	Input.action_release("p2_up")
	await wait(100)

	# --- 9. Tsukuyomi: down + special, the long hold -----------------------
	place(700.0, 760.0)
	await wait(12)
	Input.action_press("p2_down")
	await press("p2_special")
	await wait(6)
	Input.action_release("p2_down")
	await wait(100)
