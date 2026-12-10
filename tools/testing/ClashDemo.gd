extends "res://tools/testing/CombatDemo.gd"
## Sprint clash: both fighters run flat out at each other, brace on impact,
## and the shockwave throws them apart.

func run_in(gap_a: float, gap_b: float, frames: int) -> void:
	place(gap_a, gap_b)
	stage.reset_clash()      # each demo pass stands for its own match
	await wait(10)
	Input.action_press("p1_right")
	Input.action_press("p2_left")
	await wait(frames)
	Input.action_release("p1_right")
	Input.action_release("p2_left")


func routine() -> void:
	# 1. long run-up from opposite sides of the stage
	await run_in(430.0, 1010.0, 150)
	await wait(70)

	# 2. again, closer in, so the impact is centre screen
	await run_in(520.0, 920.0, 130)
	await wait(70)

	# 3. one side only sprints: no clash, he just gets shoved
	place(560.0, 880.0)
	stage.reset_clash()
	await wait(10)
	Input.action_press("p1_right")
	await wait(120)
	Input.action_release("p1_right")
	await wait(60)
