class_name ClashChoreography
extends Resource
## The full Sprint Clash exchange as an ordered list of beats.
##
## Default below describes the shape asked for in README section 6: a braced
## contact, a rapid exchange of strikes that are blocked, deflected and
## countered by BOTH fighters, a locked clinch, then one decisive blow. It is a
## timing skeleton — it only becomes a real sequence once the frames it names
## exist in both characters' sprite sets.

enum WinnerRule {
	HIGHER_IMPACT_SPEED,  ## whoever arrived faster wins — rewards commitment
	RANDOM,
	ALWAYS_A,
	ALWAYS_B,
}

@export var beats: Array[ClashBeat] = []
@export var winner_rule: WinnerRule = WinnerRule.HIGHER_IMPACT_SPEED
## Time taken to square the two bodies up at contact. Short, so it reads as
## impact rather than as a cutscene.
@export var settle_duration: float = 0.09
## Final decisive blow.
@export var finish_hit_stop: float = 0.14
@export var finish_camera_shake: float = 7.0
@export var knockback_hold: float = 0.35


## Builds the default exchange in code so the prototype has a working timeline
## without requiring a hand-authored .tres first.
static func create_default() -> ClashChoreography:
	var c := ClashChoreography.new()
	c.beats = [
		_beat(AnimKeys.CLASH_WINDUP, AnimKeys.CLASH_WINDUP, 0.10, 40.0, false, 0.0, 0.0, false),
		_beat(AnimKeys.CLASH_STRIKE, AnimKeys.CLASH_BLOCK, 0.13, 32.0, true, 0.05, 2.4, false),
		_beat(AnimKeys.CLASH_STRIKE, AnimKeys.CLASH_DEFLECT, 0.12, 30.0, true, 0.045, 2.0, true),
		_beat(AnimKeys.CLASH_COUNTER, AnimKeys.CLASH_BLOCK, 0.12, 30.0, true, 0.05, 2.6, false),
		_beat(AnimKeys.CLASH_STRIKE, AnimKeys.CLASH_DEFLECT, 0.10, 28.0, true, 0.04, 2.0, true),
		_beat(AnimKeys.CLASH_CLINCH, AnimKeys.CLASH_CLINCH, 0.22, 24.0, true, 0.09, 4.5, false),
		_beat(AnimKeys.CLASH_COUNTER, AnimKeys.CLASH_BLOCK, 0.11, 28.0, true, 0.05, 3.0, true),
	]
	return c


static func _beat(
	initiator: String, responder: String, duration: float, separation: float,
	impact: bool, hit_stop: float, shake: float, swap: bool
) -> ClashBeat:
	var b := ClashBeat.new()
	b.initiator_key = initiator
	b.responder_key = responder
	b.duration = duration
	b.separation = separation
	b.is_impact = impact
	b.hit_stop = hit_stop
	b.camera_shake = shake
	b.swap_roles = swap
	return b


## Every logical animation key this choreography will ask for.
func required_keys() -> Array[String]:
	var keys: Array[String] = []
	for beat in beats:
		if beat == null:
			continue
		if not keys.has(beat.initiator_key):
			keys.append(beat.initiator_key)
		if not keys.has(beat.responder_key):
			keys.append(beat.responder_key)
	for k in [AnimKeys.CLASH_WIN, AnimKeys.CLASH_LOSE, AnimKeys.KNOCKBACK]:
		if not keys.has(k):
			keys.append(k)
	return keys


func total_duration() -> float:
	var total := settle_duration
	for beat in beats:
		if beat != null:
			total += beat.duration
	return total + knockback_hold
