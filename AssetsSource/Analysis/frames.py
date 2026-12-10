from PIL import Image
import numpy as np, json

def mask_of(path,bg,tol=14):
    im=Image.open(path).convert('RGB'); a=np.array(im).astype(int)
    m=(np.abs(a-np.array(bg)).sum(axis=2)>tol)
    # remove label text (exact 250 white) rows handled by caller
    return im,a,m

def runs(vec, thresh, gap):
    out=[];inb=False;s=0;g=0
    for i,v in enumerate(vec):
        if v>thresh:
            if not inb: inb=True;s=i
            g=0
        else:
            if inb:
                g+=1
                if g>=gap: out.append((s,i-g+1)); inb=False
    if inb: out.append((s,len(vec)))
    return out

def report(path,bg,labels,colgap=5,rowgap=5):
    im,a,m=mask_of(path,bg)
    H,W=m.shape
    # zero-out label text rows
    txt=json.load(open(labels))
    for y0,y1,x0,x1 in txt:
        m[max(0,y0-2):y1+2, :]=False
    rowruns=runs(m.sum(axis=1),0,rowgap)
    res=[]
    for y0,y1 in rowruns:
        sub=m[y0:y1]
        cols=sub.sum(axis=0)
        fr=runs(cols,0,colgap)
        boxes=[]
        for x0,x1 in fr:
            s=sub[:,x0:x1]; ys=np.nonzero(s.sum(axis=1))[0]
            boxes.append((x0,x1,int(y0+ys[0]),int(y0+ys[-1]+1)))
        res.append(dict(y0=y0,y1=y1,n=len(fr),boxes=boxes))
    return res

for path,bg,lab,out in [('naruto_raw.png',(0,127,14),'nar_text.json','naruto_rows.json'),
                        ('sasuke_raw.png',(0,64,128),'sas_text.json','sasuke_rows.json')]:
    r=report(path,bg,lab)
    json.dump(r,open(out,'w'))
    print('='*70); print(path,'sprite rows:',len(r))
    for i,b in enumerate(r):
        ws=[x1-x0 for x0,x1,_,_ in b['boxes']]
        print(f"{i:3d} y={b['y0']:5d}-{b['y1']:5d} frames={b['n']:3d} widths={ws[:14]}")
