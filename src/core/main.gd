extends Node2D
##
## Entry point. Builds the level and prints an animation readiness report
## so you can see at a glance which sheets loaded and which are missing.
##

var level: Level


func _ready() -> void:
	randomize()
	level = Level.new()
	level.name = "Level"
	add_child(level)
	await get_tree().process_frame
	_print_readiness()


func _print_readiness() -> void:
	if level.player == null or level.player.anim == null:
		return
	var missing := level.player.anim.missing_states()
	print("\n=== NIGHTFALL PROTOCOL - animation readiness ===")
	if level.player.anim.library != null:
		print(level.player.anim.library.report())
	if missing.size() > 0:
		print("--- supply these sheets next ---")
		for m in missing:
			print("  * ", m)
	print("================================================\n")
