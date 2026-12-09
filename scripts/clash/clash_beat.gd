class_name ClashBeat
extends Resource
## One moment of the hand-to-hand exchange.
##
## The sequence is authored as data, not hard-coded, so the choreography can be
## retimed in the inspector once real frames exist without touching the
## director. "initiator" and "responder" are roles, swapped between beats so the
## exchange reads as a back-and-forth rather than one character attacking.

## Logical AnimKeys played by whoever is initiating this beat.
@export var initiator_key: String = AnimKeys.CLASH_STRIKE
## Logical AnimKeys played by whoever is responding.
@export var responder_key: String = AnimKeys.CLASH_BLOCK
## Seconds this beat occupies, before hit-stop.
@export var duration: float = 0.18
## Swap which fighter is the initiator for this beat.
@export var swap_roles: bool = false
## Arena-space separation between the two bodies during this beat.
@export var separation: float = 34.0
## Does this beat land a visible hit?
@export var is_impact: bool = false
## Real-time freeze on impact. Short — this is punctuation, not a pause.
@export var hit_stop: float = 0.055
@export var camera_shake: float = 2.2
## Optional impact SFX. Left null until audio assets exist.
@export var sfx: AudioStream
