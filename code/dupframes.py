# Detector 2, independent of neighbour comparison: the corruption splices a COPY of part of the
# picture into the same frame, so a band of rows appears twice at different heights. A clean frame
# of this film never contains a near-exact duplicate of a 32-row band somewhere else in itself.
# (A horizontal-seam test does not work here: the wall chart's own borders are seams.)
import sys, glob, os
import numpy as np
from PIL import Image
H, W, B = 256, 144, 32
rows=[]
for f in sorted(glob.glob(sys.argv[1]+'/element-*.png')):
    a=np.asarray(Image.open(f).convert('L').resize((W,H)),dtype=np.float32)
    best=1e9
    for top in (24, 72, 120):                      # three probe bands down the frame
        band=a[top:top+B]
        for off in range(0, H-B, 4):
            if abs(off-top) < B*1.5: continue      # ignore the band overlapping itself
            d=float(np.abs(band-a[off:off+B]).mean())
            if d<best: best=d
    rows.append((os.path.basename(f), best))
v=np.array([r[1] for r in rows])
thr=float(np.median(v))*0.30
bad=[r for r in rows if r[1]<thr]
print('frames %d  median self-duplication distance %.2f  threshold %.2f  flagged %d'%(len(rows),np.median(v),thr,len(bad)))
print(','.join(str(int(r[0].split('-')[1].split('.')[0])) for r in bad))
