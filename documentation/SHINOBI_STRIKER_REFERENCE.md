# Reference notes — Naruto to Boruto: Shinobi Striker

Behavioural reference for the movement and traversal feel we are aiming at.

## How this reference was gathered — and its limits

Read this first, because it determines how much weight each line below deserves.

| Route | Status |
|---|---|
| Gameplay walkthrough video | **Read, via frame extraction.** You supplied a 41-minute Ninja Training walkthrough. I cannot play video, but I split it into stills with ffmpeg and read them. Everything marked WALKTHROUGH below comes from on-screen tutorial panels and control bars in that file. |
| Shinobi Striker fan wiki (`shinobi-striker.fandom.com`) | **HTTP 403** — blocks automated readers. Only reachable second-hand, through search-engine summaries. |
| PSNProfiles tips guide | **HTTP 403** — same. |
| speedrun.com movement guide | **HTTP 403** — same. |
| defkey, Spottis, Outsider Gaming control tables | **Read directly.** These are the source of the confirmed button table. |
| Web search summaries | **Used,** and labelled as such. Second-hand. |

So: the button mapping is solid. The *feel* numbers — speeds, durations, chakra costs — are **not** confirmed by any source I could reach. They are marked UNCONFIRMED and are currently guesses in our implementation.

## What we are actually building

An original game. Our own name, our own arena, a CC0 character, our own code. What we take from the reference is
**mechanics and feel** — how wall running triggers, how a chakra jump charges, how fast a ninja run reads — which is
game design, not something that belongs to anyone. We are not reproducing the reference game's characters, art,
audio, levels or files, and we are not shipping anything of theirs.

## Confirmed control scheme (PS4/PS5)

Agreed across the three control tables that were readable.

| Action | Input |
|---|---|
| Move | Left stick |
| Pan camera | Right stick |
| Jump / double jump | Cross, Cross again in midair |
| Close-range attack | Square |
| Strong attack | Triangle |
| Ninja tools | Circle |
| Ninjutsu 1 | L1 |
| Ninjutsu 2 | R1 |
| Secret Technique Ninjutsu | D-pad Up |
| Guard / dodge | L2, L2 + left stick |
| Deflect | R2 just after a successful guard |
| Chakra jump | R2, **hold for more distance** |
| Wire kunai (grapple) | R2 **in midair** |
| Substitution jutsu | R2 **while flinching** |
| Lock-on | R3 |

The single most important structural fact: **R2 is one context-sensitive button.** Grounded it charges a chakra
jump; airborne it throws the wire kunai; while flinching it is substitution; after a guard it deflects. That is a
deliberate design choice and we should copy the *shape* of it, not spread these across four separate buttons.

## Movement behaviour

### Wall running — second-hand, consistent across sources
- Triggered by **running or jumping into a wall**; the ninja starts running along it automatically. There is no
  dedicated wall-run button.
- Works on vertical walls *and* horizontal beams.
- Reported that jumping onto a wall **from the ground** plays a proper ninja animation, whereas arriving via a double
  jump or a wall-to-wall jump does not.
- UNCONFIRMED: duration, whether it drains chakra, what ends it.

### Chakra jump
- Hold R2 on the ground; **the longer the hold, the further you go**. One source puts a full charge at roughly
  **2 seconds** (UNCONFIRMED).
- A later update added a **vertical** chakra jump (UNCONFIRMED detail).
- **Cancels landing recovery** — the wiki states the landing animation can be cancelled with chakra jump, and the
  wind-up can then itself be cancelled into jump, dash, ninjutsu and others. This is the backbone of the movement tech.

### Wire kunai
- R2 in midair. Acts as a grappling hook: latches to a wall and **zips the player toward it**. Used for scaling and
  for covering ground quickly.

### Dash
- **Air dash is once per jump** — a consumable air resource, not a free repeat.
- The air dash **cancels the falling animation** after being knocked into a wall, unless already spent.
- Dash has **i-frames**.

### Landing
- There is a **bad landing** state if you do nothing. Press R2 just before touchdown to avoid it. Guarding with L2 is
  also reported as an easy way to avoid it.
- Fast movement loop reported by the speedrun guide: *jump → dash → jump → chakra jump on landing → immediately jump,
  dash, repeat.*

### Overall pacing
- The developers reportedly **tuned character velocity down deliberately** so players can read the battlefield during
  eight-player fights. Worth remembering: faster is not automatically more faithful.

## Second research pass — findings that change our design

### There is no sprint button

None of the three control tables I read directly lists a sprint or run modifier. The left stick alone drives speed
("moves the player at various speeds" — stick pressure gives the walk/run distinction). One Steam forum reply says a
player who could not stay running was told to **click the left stick (L3)**, which suggests L3 is a run toggle rather
than a held sprint. Single forum reply, so: LIKELY, not confirmed.

**What this means for us.** Our build currently has a held RUN button that switches into a separate sprint state. That
is a third speed tier the reference does not appear to have. Two consequences:

- Touch has no stick-click, so a button is a fair mobile adaptation — but it should probably be a **toggle**, not a hold.
- More importantly, if there are only two speeds, then the ninja run is **the normal run**, not a special sprint pose.
  That would mean our `Ninja_Run` cycle should be the default full-stick locomotion, with the ordinary run clip dropped
  or demoted to a jog. UNCONFIRMED — I could not find a source describing which pose the default run uses, and I cannot
  watch footage to check. **This is the single most valuable thing you could tell me.**

### Speed is a stat, not a constant

- Outfit skills modify movement speed (one listed at **+10%**; a Ranged/Defense skill trades movement speed for easier
  combos). So movement speed is a **character stat we should keep as a variable from the start**, not a hard-coded number.
- The **High Speed Movement** buff gives a movement-speed and jump-height boost for **10 seconds**.
- Status effects scale **movement, jump power and chakra jump distance together by 1.5x** (and a debuff halves all three).
  That is a strong hint they are driven off one shared speed/power multiplier internally. Worth mirroring: one
  `mobility_multiplier` feeding all three, rather than three separate buff systems.

### Air dash and falling recovery (Steam thread, read directly)

Clearer than the earlier summary, from players with heavy hours:

- The air dash is **one per jump**. If available, it **cancels any falling animation** from being knocked into a wall.
- Dash recovers you from a wall-hit fall **only when a substitution is loaded** — reported as working "every single
  time" under that condition, and unreliable without it. Odd coupling, but two posters independently confirm it.
- The wire kunai **fails when no surface is in range**, so it is not a universal recovery.
- There is **no dedicated recovery animation** — a long-standing community complaint. Pits are instant-death hazards.

**What this means for us.** When we build the arena hazards and the dash, recovery should be a *resource* the player
can spend and run out of, not a guaranteed save. That is where the tension in this game's movement lives.

### Still unanswered after two passes

- Whether the ninja run drains chakra. I searched specifically for this and found **nothing** — the search engine
  returned results for unrelated games. Genuine dead end.
- Actual movement speed in m/s, wall-run duration, chakra costs.
- Whether wall climbing is distinct from wall running.
- Per-class movement differences (no class stat table exists anywhere I could reach).

## Third pass — read directly off the walkthrough you supplied

Source: the 41-minute "Ninja Training" walkthrough, sampled as frames. These are the game's own tutorial panels and
control-hint bars, so this is the most reliable material in this document.

### Confirmed control bar, as the game displays it

| Segment | On-screen hint |
|---|---|
| Basic movement | `L: Move`  `R: Adjust Camera`  `X: Jump` |
| Chakra jump | `Hold R2: Charge Chakra`  `Release R2: Chakra Jump` |
| Mid-air | `R2 in mid-air: Wire Kunai` |
| Melee | `Close-Range Attack`  `Strong Attack` |
| Ninja tools | `Ninja Tools` |
| Lock-on | `R3: Lock on` |
| Guard | `L2: Guard`  `R2: Deflect` |
| Dash | `L2 + L: Dash` |
| Substitution | `R2 when flinching: Substitution` |
| Ninjutsu | `L1: Ninjutsu 1`  `R1: Ninjutsu 2` |

**There is no sprint or run button.** Across the whole movement tutorial the hint bar shows only Move, Adjust Camera
and Jump. Speed comes from stick pressure. This is now CONFIRMED, not inferred.

**The ground dash is the guard button plus a stick direction** (`L2 + L`), not a separate dash button. That answers an
earlier open question outright — there is no dedicated ground dash.

### Tutorial text, quoted from the panels

- **Chakra Jump** — "Charge your legs with chakra to perform a Chakra Jump!" and "The longer you charge your chakra,
  the higher and farther you'll leap!" A blue ring builds at the feet while charging, and the launch throws off blue
  particles.
- **Wire Kunai** — "You can throw Wire Kunai mid-jump!" and "When the Wire Kunai sticks into a wall, you'll be able to
  quickly slide over there. You can also use this as a recovery when falling!"
- **Guard** — "Guarding allows you to block enemy attacks! But you can only guard a certain amount of attacks in
  succession, so be careful! You can also use Deflect to knock attacks back toward the enemy!"
- **Substitution** — "When you get attacked, perform a Substitution to greatly reduce the damage! Once you use it,
  it'll have to cool down before you can use it again, so be careful!"
- **Normal Attack** — close-range attacks are quick and connect easily; strong attacks take longer but deal a lot of
  damage; each role's attacks have their own special effects.
- **Lock-on** — "Lock onto an enemy and stay glued to them!"

### The running pose

At full stick the character runs with **arms held low and trailing slightly behind**, torso roughly upright. It is
**not** the extreme arms-straight-back pose, and it is **not** a high-pumping athletic run either — it sits between
the two. CONFIDENCE: moderate. The source is 360p and the character is small in frame, so fine arm detail is not
resolvable; the overall silhouette is clear enough to rule out both extremes.

### What this changes in our build

1. **Drop the third speed tier.** We had walk / run / sprint. The reference has walk / run driven by stick pressure.
2. **The run pose is the normal run**, so the authored cycle belongs on default locomotion, not gated behind sprint.
3. **Tone the arms down** from fully swept back to low-and-trailing.
4. **Keep a run control on touch anyway** — a phone has no L3 and no reliable analog pressure — but as a *toggle* that
   forces full-stick speed, not as a third gear.
5. **Chakra jump is charge-and-release**, with distance scaling on hold time and a ring VFX at the feet. Build it that
   way in Milestone 3 rather than as a tap.
6. **Dash is guard + direction**, so guard and dash should be one input pair, not two separate buttons.

## Open questions I could not answer, and would like from you

These change the tuning directly, and I have no reachable source for them:

Answered by the walkthrough: the ground dash (guard + direction), the chakra jump input, and the absence of a sprint
button. Still open:

1. **Does running drain chakra, or is it free?** Searched specifically, found nothing; the tutorial never shows a
   meter draining from movement alone. Our build currently drains it — I suspect that is wrong.
2. **Wall running: time limit, and does it cost chakra?** The walkthrough climbs a cliff face but no tutorial panel
   covers wall running, which fits the reports that it is automatic on contact.
3. **Wall climbing** — distinct move, or wall running aimed upward?
4. Roughly **how fast does movement feel** in metres per second.

If you can describe any of these from playing it, that is worth more than anything I can reach. Pasted text from a
guide also works.

## Sources

- [defkey — gamepad controls](https://defkey.com/naruto-to-boruto-shinobi-striker-shortcuts) (read directly)
- [Spottis — controls](https://www.spottis.com/games/naruto-to-boruto-shinobi-striker-controls/) (read directly)
- [Outsider Gaming — complete controls guide](https://outsidergaming.com/naruto-to-boruto-shinobi-striker-complete-controls-guide-for-ps4-ps5-and-gameplay-tips-for-beginners/) (read directly)
- [Shinobi Striker wiki — Controls](https://shinobi-striker.fandom.com/wiki/Controls) (403; via search summary only)
- [PSNProfiles — Tips & Tricks](https://psnprofiles.com/guide/22454-naruto-to-boruto-shinobi-striker-tips-tricks) (403; via search summary only)
- [speedrun.com — movement guide](https://www.speedrun.com/shinobi_striker/guides/l7b7m) (403; via search summary only)
- [Steam discussion — air dash and substitution recovery](https://steamcommunity.com/app/633230/discussions/0/2912094978040522281/) (via search summary)
- [Siliconera — early hands-on](https://www.siliconera.com/naruto-boruto-shinobi-strikers-starts-flag-capturing/) (via search summary)
- [Shinobi Striker wiki — Outfit Skills](https://shinobi-striker.fandom.com/wiki/Outfit_Skills) (403; via search summary)
- [Shinobi Striker wiki — Status Effects](https://shinobi-striker.fandom.com/wiki/Status_Effects) (403; via search summary)
- [Shinobi Striker wiki — High Speed Movement](https://shinobi-striker.fandom.com/wiki/High_Speed_Movement) (403; via search summary)
- [Steam discussion — movement bug / L3 run](https://steamcommunity.com/app/633230/discussions/0/1647665620935087821/) (via search summary)
