"""Assemble the hook-first beats with known gaps and emit exact word frames."""
import json, subprocess, os
HERE = os.path.dirname(os.path.abspath(__file__))
P = os.path.join(HERE, "vo_parts")
meta = json.load(open(f"{P}/meta.json"))
TAIL, GAP, HOLD, FPS = 0.10, 0.25, 1.30, 30
os.makedirs(f"{P}/wav", exist_ok=True)
t = 0.0; spans = []; cues = {}
for k, m in enumerate(meta):
    last = max(w["e"] for w in m["words"]); length = last + TAIL
    pad = GAP if k < len(meta) - 1 else HOLD
    w = f"{P}/wav/{m['beat']:02d}.wav"
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", m["file"],
                    "-af", f"atrim=0:{length:.3f},apad=pad_dur={pad}",
                    "-ar", "44100", "-ac", "1", w], check=True)
    spans.append((t, t + last))
    cues[m["beat"]] = [{"w": x["w"], "t": round(t + x["s"], 3), "f": round((t + x["s"]) * FPS)}
                       for x in m["words"]]
    t += length + pad
open(f"{P}/wav/list.txt", "w").write("".join(f"file '{P}/wav/{m['beat']:02d}.wav'\n" for m in meta))
subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "concat", "-safe", "0",
                "-i", f"{P}/wav/list.txt", "-c:a", "libmp3lame", "-b:a", "192k",
                f"{HERE}/vo.mp3"], check=True)
dur = float(subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration",
                            "-of", "csv=p=0", f"{HERE}/vo.mp3"], capture_output=True, text=True).stdout)
json.dump({"fps": FPS, "duration": dur,
           "spans": [{"beat": m["beat"], "start": round(a, 3), "end": round(b, 3),
                      "f0": round(a * FPS), "f1": round(b * FPS)} for (a, b), m in zip(spans, meta)],
           "cues": cues}, open(f"{HERE}/vo_timing.json", "w"), indent=1)
print(f"vo.mp3  {dur:.2f}s -> {round(dur*FPS)} frames")
for (a, b), m in zip(spans, meta):
    print(f"  beat {m['beat']:2d}  f{round(a*FPS):4d}-{round(b*FPS):4d}  {m['display'][:52]}")
