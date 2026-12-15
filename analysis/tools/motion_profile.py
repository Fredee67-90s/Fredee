"""Per-frame global motion energy = mean |frame - prev| on a downscaled grey copy.
Shows where the camera accelerates, holds and eases, and confirms it never stops."""
import subprocess, sys, numpy as np
SRC=sys.argv[1]; W,H,FPS=180,320,30
raw=subprocess.run(["ffmpeg","-v","error","-i",SRC,"-vf",f"scale={W}:{H}",
    "-f","rawvideo","-pix_fmt","gray","-"],capture_output=True).stdout
n=len(raw)//(W*H)
a=np.frombuffer(raw[:n*W*H],dtype=np.uint8).reshape(n,H,W).astype(np.int16)
d=np.abs(np.diff(a,axis=0)).mean(axis=(1,2))
print(f"frames={n}  motion energy (mean abs diff, 0-255 scale)")
print(f"  overall mean={d.mean():.2f}  min={d.min():.2f} @t={d.argmin()/FPS:.2f}s  max={d.max():.2f} @t={d.argmax()/FPS:.2f}s")
print("\n  per 0.5s bucket:")
for i in range(0,len(d),15):
    ch=d[i:i+15]
    bar="#"*int(ch.mean()*2.2)
    print(f"   {i/FPS:5.1f}s  {ch.mean():5.2f}  {bar}")
