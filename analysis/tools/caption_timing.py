"""Measure caption on-screen timings. The camera moves continuously for the whole
clip (verified: zero scene cuts), so scene pixels change every frame while caption
pixels do not. Text = bright, desaturated, AND unchanged from the previous frame."""
import subprocess, sys, numpy as np

SRC = sys.argv[1]
W, FPS = 720, 30
Y0, Y1 = 820, 1020
bh = Y1 - Y0

raw = subprocess.run(
    ["ffmpeg","-v","error","-i",SRC,"-vf",f"crop={W}:{bh}:0:{Y0}",
     "-f","rawvideo","-pix_fmt","rgb24","-"], capture_output=True).stdout
n = len(raw)//(W*bh*3)
a = np.frombuffer(raw[:n*W*bh*3], dtype=np.uint8).reshape(n,bh,W,3).astype(np.int16)

r,g,b = a[...,0],a[...,1],a[...,2]
bright = (r>215)&(g>215)&(b>215)&(abs(r-g)<20)&(abs(g-b)<20)   # white text
goldm  = (r>190)&(g>125)&(g<200)&(b<100)&((r-b)>95)            # amber text

d = np.abs(np.diff(a,axis=0)).max(axis=3)        # per-pixel change vs previous frame
static = d < 9
wt = (bright[1:] & static).sum(axis=(1,2))
gt = (goldm[1:]  & static).sum(axis=(1,2))

TW, TG = 1200, 700
print(f"frames={n}  band y={Y0}..{Y1}")
prev=None
for i in range(len(wt)):
    st = ("W" if wt[i]>TW else "")+("G" if gt[i]>TG else "") or "-"
    if st!=prev:
        print(f"  t={(i+1)/FPS:6.2f}s  white={wt[i]:6d} gold={gt[i]:6d}   {prev or 'start'} -> {st}")
        prev=st
