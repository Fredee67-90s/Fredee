"""Word timings for 'The Long Way to Tsushima'.

Unlike the reference script, these are exact: the voiceover was generated beat by beat
through the ElevenLabs with-timestamps endpoint, which returns character-level alignment,
and build_vo assembled the beats with known gaps. vo_timing.json therefore holds the real
start frame of every spoken word, so nothing here is spread by syllable estimate.
One span per beat.
"""
import os
HERE = os.path.dirname(os.path.abspath(__file__))
import json, re

FPS = 30
SRC = json.load(open(os.path.join(HERE, "vo_timing.json")))

# tts token -> cue key, where the spoken form differs from the written one
ALIAS = {"nineteenohfour": "1904"}

BEATS = list(range(len(SRC["spans"])))          # one span per beat
SPANS = [(s["start"], s["end"],
          " ".join(c["w"] for c in SRC["cues"][str(s["beat"])]))
         for s in SRC["spans"]]

words = []
for i, s in enumerate(SRC["spans"]):
    for c in SRC["cues"][str(s["beat"])]:
        key = re.sub(r"[^a-z0-9]", "", c["w"].lower())
        words.append({"w": ALIAS.get(key, key), "raw": c["w"],
                      "t": c["t"], "f": c["f"], "span": i})

# the hold after the last word is already baked into vo.mp3; scene.py adds its own 1.3 s,
# so report the duration up to the final word and let it do the arithmetic.
DURATION = max(s["end"] for s in SRC["spans"])

json.dump({"words": words, "beats": BEATS, "spans": SPANS, "duration": DURATION},
          open(os.path.join(HERE, "timing.json"), "w"), indent=1)

if __name__ == "__main__":
    for i, s in enumerate(SRC["spans"]):
        ws = [w for w in words if w["span"] == i]
        print(f'\nbeat {i:2d}  f{ws[0]["f"]:4d}-{round(s["end"]*FPS):4d}')
        print("   " + "  ".join(f'{w["w"]}@{w["f"]}' for w in ws))
    print(f'\n{len(words)} words, duration to last word {DURATION:.2f}s, '
          f'DUR will be {int(__import__("math").ceil((DURATION+1.3)*FPS))+4} frames')
