extends Node
## Match-level state (autoload: MatchState).
##
## Owns the strict rule from README section 7: the special Naruto vs Sasuke
## Sprint Clash may happen EXACTLY ONCE per match.
##
## The flag is deliberately NOT reset when the clash animation finishes, nor
## when the arena scene reloads mid-match. It is only cleared by an explicit
## start_new_match() call, which is what "a completely new match" means.

signal match_started
signal special_sprint_clash_consumed

## Strict gameplay flag. Read-only from outside; mutate via the methods below.
var special_sprint_clash_used: bool = false

## Incremented per match, useful for logging / future round handling.
var match_index: int = 0


func _ready() -> void:
	# A fresh process is a fresh match.
	start_new_match()


## Call this ONLY when a completely new match begins.
func start_new_match() -> void:
	special_sprint_clash_used = false
	match_index += 1
	match_started.emit()
	print("[MatchState] New match #%d — special_sprint_clash_used = false" % match_index)


func can_trigger_special_sprint_clash() -> bool:
	return not special_sprint_clash_used


## Atomically claims the once-per-match clash.
## Returns true only for the single caller that successfully claims it;
## every later call in the same match returns false.
func consume_special_sprint_clash() -> bool:
	if special_sprint_clash_used:
		return false
	special_sprint_clash_used = true
	special_sprint_clash_consumed.emit()
	print("[MatchState] Special Sprint Clash consumed — cannot trigger again this match")
	return true
