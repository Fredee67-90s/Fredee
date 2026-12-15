import subprocess, numpy as np
SRC="references/clipA.mp4"; Y0,Y1=800,1040
def frame(t):
    raw=subprocess.run(["ffmpeg","-v","error","-ss",str(t),"-i",SRC,"-frames:v","1",
        "-f","rawvideo","-pix_fmt","rgb24","-"],capture_output=True).stdout
    return np.frombuffer(raw,dtype=np.uint8).reshape(1280,720,3).astype(np.int16)
for t,label in [(0.8,"hook (2 lines)"),(3.0,"Water main"),(8.5,"Power cables"),
                (12.0,"Tunnel ventilation"),(17.0,"Storm drain")]:
    a,b=frame(t),frame(t+1/30)
    a_,b_=a[Y0:Y1],b[Y0:Y1]
    r,g,bl=a_[...,0],a_[...,1],a_[...,2]
    m=((r>215)&(g>215)&(bl>215)&(abs(r-g)<20)&(abs(g-bl)<20))
    m|=((r>190)&(g>125)&(g<200)&(bl<100)&((r-bl)>95))      # include gold line
    m&=np.abs(a_-b_).max(axis=2)<9
    ys,xs=np.where(m)
    if len(ys)<150: print(f"  t={t:5.1f}s {label:20s} none"); continue
    x0,x1,y0,y1=xs.min(),xs.max(),ys.min()+Y0,ys.max()+Y0
    cx=((x0+x1)/2/720)*100
    print(f"  t={t:5.1f}s {label:20s} x {x0:3d}-{x1:3d} ({x0/720*100:4.1f}%-{x1/720*100:5.1f}%, centre {cx:4.1f}%)"
          f"  y {y0}-{y1} ({y0/1280*100:4.1f}%-{y1/1280*100:4.1f}%)  capheight~{(y1-y0)}px")
