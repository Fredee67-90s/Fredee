from PIL import Image, ImageDraw
import numpy as np, json

def find(path, prefix, scale=3, per=16):
    im = Image.open(path).convert('RGB'); a=np.array(im).astype(int)
    m = (a[:,:,0]==250)&(a[:,:,1]==250)&(a[:,:,2]==250)
    rows = m.sum(axis=1)
    lines=[]; inb=False; s=0; gap=0
    for y,v in enumerate(rows):
        if v>=5:
            if not inb: inb=True; s=y
            gap=0
        else:
            if inb:
                gap+=1
                if gap>=3:
                    lines.append((s,y-gap+1)); inb=False
    if inb: lines.append((s,len(rows)))
    res=[]
    for y0,y1 in lines:
        if y1-y0<5 or y1-y0>20: 
            res.append((y0,y1,'SKIP-h%d'%(y1-y0))); continue
        xs=np.nonzero(m[y0:y1].sum(axis=0))[0]
        res.append((y0,y1,(int(xs[0]),int(xs[-1]+1))))
    keep=[r for r in res if not isinstance(r[2],str)]
    print(prefix,'text lines:',len(keep),' skipped:',[(r[0],r[2]) for r in res if isinstance(r[2],str)])
    json.dump([[r[0],r[1],r[2][0],r[2][1]] for r in keep], open(prefix+'_text.json','w'))
    chunks=[keep[i:i+per] for i in range(0,len(keep),per)]
    for ci,ch in enumerate(chunks):
        crops=[]
        for y0,y1,(x0,x1) in ch:
            c=im.crop((max(0,x0-3), y0-3, min(im.width,x1+6), y1+3))
            c=c.resize((c.width*scale,c.height*scale),Image.NEAREST); crops.append((y0,c))
        W=max(70+c.width for _,c in crops); H=sum(c.height+14 for _,c in crops)+10
        cv=Image.new('RGB',(W,H),(255,255,255)); d=ImageDraw.Draw(cv); y=5
        for y0,c in crops:
            d.text((3,y+c.height//2-6), f"y{y0}", fill=(0,0,0)); cv.paste(c,(66,y))
            y+=c.height+14; d.line([(0,y-7),(W,y-7)],fill=(220,0,0))
        cv.save(f"{prefix}_t{ci}.png"); print('  ',f"{prefix}_t{ci}.png",cv.size)

find('naruto_raw.png','nar')
find('sasuke_raw.png','sas')
