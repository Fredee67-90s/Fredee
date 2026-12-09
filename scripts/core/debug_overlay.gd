extends CanvasLayer
## Live readout for tuning. Shows each fighter's state and speed, and — most
## importantly — the Sprint Clash checklist, so it is obvious WHY a clash did
## or did not trigger, and whether the once-per-match flag has been spent.

@export var detector_path: NodePath
@export var sequence_path: NodePath
@export var fighter_a_path: NodePath
@export var fighter_b_path: NodePath

var _detector: SprintClashDetector
var _sequence: ClashSequence
var _a: Fighter
var _b: Fighter
var _label: Label
var _refusal_text: String = ""


func _ready() -> void:
	layer = 100
	_detector = get_node_or_null(detector_path) as SprintClashDetector
	_sequence = get_node_or_null(sequence_path) as ClashSequence
	_a = get_node_or_null(fighter_a_path) as Fighter
	_b = get_node_or_null(fighter_b_path) as Fighter

	_label = Label.new()
	_label.position = Vector2(8, 6)
	_label.add_theme_color_override("font_color", Color(0.92, 0.94, 1.0))
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_label.add_theme_constant_override("outline_size", 4)
	_label.add_theme_font_size_override("font_size", 11)
	add_child(_label)

	if _sequence != null:
		_sequence.sequence_refused.connect(_on_refused)
		_sequence.sequence_finished.connect(_on_finished)


func _on_refused(missing: Dictionary) -> void:
	var parts: PackedStringArray = PackedStringArray()
	for key in missing:
		var list: PackedStringArray = missing[key]
		if list.size() > 0:
			parts.append("%s needs: %s" % [key, ", ".join(list)])
	_refusal_text = "CLASH DETECTED but NOT PLAYED - missing frames\n  " + "\n  ".join(parts)


func _on_finished(winner: Fighter, loser: Fighter) -> void:
	_refusal_text = "Clash resolved: %s won, %s knocked back" % [_label_of(winner), _label_of(loser)]


func _unhandled_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and event.is_action("debug_toggle_overlay"):
		_label.visible = not _label.visible


func _process(_delta: float) -> void:
	if not _label.visible:
		return
	var lines: PackedStringArray = PackedStringArray()
	lines.append("P1 WASD + Shift sprint   |   P2 Arrows + Numpad0 (or /) sprint")
	lines.append("F1 overlay   F2 toggle AI for P2   R new match")
	lines.append("")
	lines.append(_fighter_line(_a))
	lines.append(_fighter_line(_b))
	lines.append("")
	lines.append("special_sprint_clash_used = %s   (match #%d)"
		% [str(MatchState.special_sprint_clash_used), MatchState.match_index])
	if _detector != null:
		var reason := _detector.last_failure_reason()
		lines.append("clash check: %s" % ("ALL CONDITIONS MET" if reason.is_empty() else reason))
		if _a != null and _b != null:
			lines.append("arena distance: %.0f" % _a.arena_position().distance_to(_b.arena_position()))
	if not _refusal_text.is_empty():
		lines.append("")
		lines.append(_refusal_text)
	_label.text = "\n".join(lines)


func _fighter_line(f: Fighter) -> String:
	if f == null:
		return "-"
	return "%-8s %-9s speed %5.0f  facing %d%s" % [
		_label_of(f), f.describe_state(), f.arena_speed(), f.facing_bucket(),
		"  [LOCKED]" if f.clash_locked else "",
	]


func _label_of(f: Fighter) -> String:
	if f == null:
		return "-"
	if f.sprite_set != null and not f.sprite_set.display_name.is_empty():
		return f.sprite_set.display_name
	return str(f.name)
