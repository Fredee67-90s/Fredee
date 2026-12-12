extends "res://tools/testing/CombatDemo.gd"
## The clash as a rhythm contest: hold the beat and it continues, miss it
## and you are staggered while the other player punishes.

func start_clash() -> bool:
	Input.action_press("p1_attack")
	Input.action_press("p2_attack")
	await wait(2)
	Input.action_release("p1_attack")
	Input.action_release("p2_attack")
	for i in 26:
		await get_tree().physics_frame
		if stage.beat_active():
			return true
	return false


func beat(who: Array) -> void:
	while stage.beat_active() and stage.beat_tick() < stage.beat_opens_at():
		await get_tree().physics_frame
	if not stage.beat_active():
		return
	for p in who:
		Input.action_press("%s_attack" % p)
	await get_tree().physics_frame
	await get_tree().physics_frame
	for p in who:
		Input.action_release("%s_attack" % p)
	var was := stage.beat_tick()
	var guard := 0
	while stage.beat_active() and stage.beat_tick() >= was and guard < 60:
		await get_tree().physics_frame
		guard += 1


func routine() -> void:
	# 1. a long exchange: both hold the beat as it tightens
	place(692.0, 742.0)
	await wait(14)
	if await start_clash():
		for i in 6:
			await beat(["p1", "p2"])
	await wait(20)

	# 2. Sasuke drops the rhythm, Naruto punishes the stagger
	for i in 3:
		await beat(["p1", "p2"])
	await beat(["p1"])                 # Sasuke misses
	await wait(6)
	for i in 3:
		await press("p1_attack")
		await wait(8)
	await wait(60)

	# 3. the other way round: Naruto mashes early and loses the lock
	place(692.0, 742.0)
	await wait(12)
	if await start_clash():
		await press("p1_attack")       # far too early
		await beat(["p2"])
	await wait(10)
	for i in 3:
		await press("p2_attack")
		await wait(9)
	await wait(50)
