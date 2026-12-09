class_name AnimKeys
extends RefCounted
## The complete vocabulary of logical animation keys used by this prototype.
##
## Movement code and the clash director reference ONLY these constants. A
## FighterSpriteSet maps them onto whatever the supplied sheet is really called.
## Adding a character means authoring a map, not editing gameplay code.

# --- Movement (Phase 2-4) ---
const IDLE := "idle"
const WALK := "walk"  ## Retained for future characters; unused by this design.
const RUN := "run"          ## Naruto: his signature forward-lean arms-back run.
const TURN := "turn"        ## Optional; skipped cleanly when absent.
const SKID := "skid"        ## Optional run->stop deceleration.

# --- Clash (Phase 6) ---
# A hand-to-hand exchange needs attack, block/deflect and counter poses on BOTH
# characters, plus a win/lose resolution. These are the frames a stock
# "idle/walk/run" sprite sheet will almost never contain.
const CLASH_WINDUP := "clash_windup"      ## braced, about to connect
const CLASH_STRIKE := "clash_strike"      ## throwing the blow
const CLASH_BLOCK := "clash_block"        ## absorbing / guarding
const CLASH_DEFLECT := "clash_deflect"    ## parrying the blow aside
const CLASH_COUNTER := "clash_counter"    ## turning defence into offence
const CLASH_CLINCH := "clash_clinch"      ## locked fists, the iconic hold
const CLASH_WIN := "clash_win"            ## decisive final blow landed
const CLASH_LOSE := "clash_lose"          ## taking the decisive blow
const KNOCKBACK := "knockback"            ## airborne / driven backwards
const RECOVER := "recover"                ## getting back up

## Required for the movement milestone to be considered complete.
const REQUIRED_MOVEMENT: Array[String] = [IDLE, RUN]

## Optional movement polish — absence degrades gracefully, never blocks.
const OPTIONAL_MOVEMENT: Array[String] = [TURN, SKID]

## The minimum set the special Sprint Clash needs before it can honestly play.
## If any of these is missing the sequence refuses to run (README section 6:
## "Do not fake the sequence using ordinary idle animations").
const REQUIRED_CLASH: Array[String] = [
	CLASH_WINDUP,
	CLASH_STRIKE,
	CLASH_BLOCK,
	CLASH_DEFLECT,
	CLASH_COUNTER,
	CLASH_CLINCH,
	CLASH_WIN,
	CLASH_LOSE,
	KNOCKBACK,
]


static func all_keys() -> Array[String]:
	var keys: Array[String] = []
	keys.append_array(REQUIRED_MOVEMENT)
	keys.append_array(OPTIONAL_MOVEMENT)
	keys.append_array(REQUIRED_CLASH)
	keys.append(RECOVER)
	return keys
