# Reference notes — Naruto to Boruto: Shinobi Striker

Behavioural reference for the movement and traversal feel we are aiming at.

## How this reference was gathered — and its limits

Read this first, because it determines how much weight each line below deserves.

| Route | Status |
|---|---|
| Watching gameplay footage | **Not possible.** I cannot watch video of any kind. Nothing in this document comes from footage. |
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

## Open questions I could not answer, and would like from you

These change the tuning directly, and I have no reachable source for them:

1. **Does the ninja run (sprint) drain chakra, or is it free?** Our build currently drains it. Easy to change.
2. **Is there a ground dash separate from the air dash**, or is the ground dash just the guard-dodge (L2 + stick)?
3. **Wall running: does it have a time limit**, and does it cost chakra?
4. **Wall climbing** — is it a distinct move, or just wall running aimed upward?
5. Roughly **how fast does a ninja run feel** — "crosses the arena in a few seconds", or more grounded?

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
