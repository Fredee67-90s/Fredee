# v3 — the voiced cut

Commit: see versions/README.md. 54.39 s, 1632 frames, Full light, narration on the track.

## What changed from v2

**The voice.** Piper neural TTS, en_US-ryan-high, `--length-scale 0.80
--sentence-silence 0.14`, then loudnorm I=-16 TP=-1.5 LRA=11. 54.392 s,
3.38 words/s — inside the 3.3–3.8 band in 02_STORY_FORMULA.md. The earlier
espeak/mbrola attempts were rejected as robotic and are not kept.

**The timeline is now built from the real voice, not an estimate**, and the
alignment tool was rewritten to do it safely. Whisper supplies timings, but it is
only a stopwatch: it mis-heard "forty-four" as "four to four" and "the dearer one"
as "the dealer once", and it splits every hyphenated word into two tokens
("ninety", "-nine"). Those wrong words were being burnt into the captions AND used
as the anchors every camera key is timed to, so a mis-hearing silently moved the
lens. `engine/tools/timeline.py` now emits the SCRIPT's tokens carrying the HEARD
times — a misheard span is shared out over the written tokens by letter count, and
hyphenated words are glued back before alignment. 184 words, 0 unmapped.

**noproof is now two takes.** The arc from the grocer to the newspaper orbited
through him: his hat and face swept across the bottom of frame for ~8 frames and
read as a glitch. It is a hard cut on "printing" instead — claim, then proof, is an
edit, not a camera move. ASL 12 takes / 54.4 s = 4.5 s (band 3.4–5.0).

**karma "billion" tightened to ECU.** At CU it was the same image of the ONE FAIR
PRICE board the viewer had already read six seconds earlier on "became twenty".

## What the checks said

    GATES: PASS  hard=0  waived=0   3 distinct warnings / 24 warning-frames
      EDGE myth1, EDGE mythprice0 — the grocer framed hard left on purpose
      OFFC everywhere2 — one single mid-travel frame
    shake: rms 0.53 px, p95 1.13, max 3.93 px @1080x1920

## What the contact sheets said

Both sheets read clean. Slowest stretch in the whole film is 2.0 s (43.5–45.0 s,
the slow push on the board) and the minimum frame-to-frame change is 12.1 against
a median of 43 — nothing is frozen, so the v2 dead-hold fixes survived the retime.
The two defects found here were the grocer face-wipe and the repeated board, both
fixed above.

## Render notes (this container only)

The software-GL renderer corrupts ~3 % of frames at random (the picture tiled 3x
vertically). 44 were caught by `fixframes.sh` and re-rendered one at a time.

A neighbour-difference test alone is NOT sufficient: this render contained runs of
consecutive corrupt frames (473–475, 699–701), and frame 866 sat inside a fast whip
where the neighbours legitimately differ enough to hide it. It was found only by a
second, independent test for the corruption's actual signature — on a bad frame the
top and middle thirds of the picture are near-identical. Both detectors are clean in
the shipped cut; frames 866/867 still sit near that test's threshold because they
are flat, low-detail whip frames, and were confirmed correct by eye.

This is specific to this container. On a real GPU `render.command` is unaffected.
