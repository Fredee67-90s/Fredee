from PIL import Image
import numpy as np, sys, json

def analyze(path, bg, tol=12, gap=4):
    im = Image.open(path).convert('RGB')
    a = np.array(im).astype(int)
    bg = np.array(bg)
    mask = (np.abs(a-bg).sum(axis=2) > tol)
    rows = mask.sum(axis=1)
    bands=[]
    inb=False; start=0; empty=0
    for y,v in enumerate(rows):
        if v>0:
            if not inb: inb=True; start=y
            empty=0
        else:
            if inb:
                empty+=1
                if empty>=gap:
                    bands.append((start, y-empty+1))
                    inb=False
    if inb: bands.append((start,len(rows)))
    out=[]
    for (y0,y1) in bands:
        sub = mask[y0:y1]
        cols = sub.sum(axis=0)
        xs = np.nonzero(cols)[0]
        out.append(dict(y0=int(y0),y1=int(y1),h=int(y1-y0),x0=int(xs[0]),x1=int(xs[-1]+1),px=int(sub.sum())))
    return im.size, out

for path,bg in [('naruto_raw.png',(0,127,14)),('sasuke_raw.png',(0,64,128))]:
    size, bands = analyze(path,bg)
    print('='*60); print(path, size, 'bands:', len(bands))
    for i,b in enumerate(bands):
        print(f"{i:3d} y={b['y0']:5d}-{b['y1']:5d} h={b['h']:4d} x={b['x0']:4d}-{b['x1']:4d} px={b['px']}")
    json.dump(bands, open(path.replace('_raw.png','_bands.json'),'w'))
