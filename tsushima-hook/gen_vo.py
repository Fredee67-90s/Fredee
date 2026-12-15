"""Hook-first voiceover: four new lines generated, seven beat clips reused from the
chronological cut, reassembled in the new order with exact word timings."""
import json, base64, urllib.request, os, sys, subprocess
HERE = os.path.dirname(os.path.abspath(__file__))
VOICE = "onwK4e9ZLuTAKqWW03F9"          # Daniel - Steady Broadcaster, same as before
MODEL = "eleven_multilingual_v2"
P = os.path.join(HERE, "vo_parts")
OLD = json.load(open(os.path.join(HERE, "..", "tsushima", "vo_parts", "meta.json")))
oldmap = {m["beat"]: m for m in OLD}

# (display, tts text or None, reuse file / old beat)
SCRIPT = [
    ("In the North Sea, a Russian fleet opened fire on a fleet of fishing boats.",
     "In the North Sea, a Russian fleet opened fire on a fleet of fishing boats.", None),
    ("They were certain the trawlers were Japanese torpedo boats.",
     "They were certain the trawlers were Japanese torpedo boats.", None),
    ("The Oryol fired five hundred shells and hit nothing.", None, 5),
    ("Japan was nearly five thousand nautical miles away.",
     "Japan was nearly five thousand nautical miles away.", None),
    ("Britain nearly went to war.", None, 6),
    ("The fleet had left the Baltic six days before, bound for Port Arthur.",
     "The fleet had left the Baltic six days before, bound for Port Arthur.", None),
    ("No neutral port would coal them. Sixty German colliers followed them around Africa.", None, 7),
    ("They were off Madagascar when Port Arthur fell.", None, 8),
    ("Admiral Togo was waiting at Tsushima.", None, 9),
    ("Seven months. Eighteen thousand nautical miles. Thirty-eight ships.", None, 10),
    ("Three reached Vladivostok.", None, 11),
]


def tts(text):
    body = json.dumps({"text": text, "model_id": MODEL,
                       "voice_settings": {"stability": 0.55, "similarity_boost": 0.75,
                                          "style": 0.0, "use_speaker_boost": True}}).encode()
    req = urllib.request.Request(
        f"https://api.elevenlabs.io/v1/text-to-speech/{VOICE}/with-timestamps?output_format=mp3_44100_128",
        data=body, headers={"xi-api-key": "placeholder", "Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=120) as r:
        return json.loads(r.read())


def words_from(al):
    ch = al["characters"]; st = al["character_start_times_seconds"]; en = al["character_end_times_seconds"]
    words = []; cur = ""; s = None; prev_b = 0
    for c, a, b in zip(ch, st, en):
        if c.strip() == "":
            if cur: words.append((cur, s, prev_b)); cur = ""; s = None
        else:
            if not cur: s = a
            cur += c; prev_b = b
    if cur: words.append((cur, s, prev_b))
    return words


meta = []
for i, (disp, txt, reuse) in enumerate(SCRIPT, 1):
    path = f"{P}/h{i:02d}.mp3"
    if reuse is not None:
        o = oldmap[reuse]
        subprocess.run(["cp", o["file"].replace("/home/user/Fredee/tsushima/vo_parts",
                                                os.path.join(HERE, "..", "tsushima", "vo_parts")), path], check=True)
        w = [(x["w"], x["s"], x["e"]) for x in o["words"]]
        print(f"beat {i:2d}  reused old {reuse:2d}  {disp[:44]}")
    else:
        r = tts(txt)
        open(path, "wb").write(base64.b64decode(r["audio_base64"]))
        al = r.get("normalized_alignment") or r["alignment"]
        w = words_from(al)
        print(f"beat {i:2d}  GENERATED      {disp[:44]}")
    meta.append({"beat": i, "display": disp, "file": path,
                 "words": [{"w": a, "s": round(b, 3), "e": round(c, 3)} for a, b, c in w]})
json.dump(meta, open(f"{P}/meta.json", "w"), indent=1)
print("\ntotal speech %.2fs" % sum(max(x["e"] for x in m["words"]) for m in meta))
