import subprocess, numpy as np
SRC="references/clipA.mp4"

def frame(t):
    raw=subprocess.run(["ffmpeg","-v","error","-ss",str(t),"-i",SRC,"-frames:v","1",
        "-f","rawvideo","-pix_fmt","rgb24","-"],capture_output=True).stdout
    return np.frombuffer(raw,dtype=np.uint8).reshape(1280,720,3).astype(np.int16)

f0, fl = frame(0.0), frame(31.3)
print(f"loop check: mean|first-last| = {np.abs(f0-fl).mean():.1f} / 255  -> "
      f"{'similar (loops)' if np.abs(f0-fl).mean()<18 else 'different (does NOT loop)'}")

# caption bounding boxes: bright desaturated pixels, static vs neighbour frame
def bbox(t):
    a,b = frame(t), frame(t+1/30)
    r,g,bl = a[...,0],a[...,1],a[...,2]
    m = (r>215)&(g>215)&(bl>215)&(abs(r-g)<20)&(abs(g-bl)<20)
    m &= np.abs(a-b).max(axis=2) < 9
    ys,xs = np.where(m)
    if len(ys)<200: return None
    return xs.min(),xs.max(),ys.min(),ys.max(),len(ys)

for t,label in [(0.8,"hook line1+2"),(3.0,"'Water main'"),(8.5,"'Power cables'"),
                (12.0,"'Tunnel ventilation'"),(17.0,"'Storm drain'")]:
    r_ = bbox(t)
    if r_:
        x0,x1,y0,y1,c = r_
        print(f"  t={t:5.1f}s {label:22s} x {x0:3d}-{x1:3d} ({(x0/720)*100:.0f}%-{(x1/720)*100:.0f}%)"
              f"  y {y0:4d}-{y1:4d} ({(y0/1280)*100:.0f}%-{(y1/1280)*100:.0f}%)  px={c}")
    else:
        print(f"  t={t:5.1f}s {label:22s} no text found")
