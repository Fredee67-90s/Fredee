import sys; sys.path.insert(0,'/home/user/Fredee/tools')
from PIL import Image, ImageDraw
import sheet_tools as st

SHEETS={'naruto':'/home/user/Fredee/AssetsSource/SpriteSheets/naruto_sheet_ORIGINAL.png',
        'sasuke':'/home/user/Fredee/AssetsSource/SpriteSheets/sasuke_sheet_ORIGINAL.png'}
_cache={}
def sheet(n):
    if n not in _cache: _cache[n]=st.load(SHEETS[n], st.KEY[n])
    return _cache[n]

def strip(name, specs, out, scale=3, maxw=1400):
    im,a,m = sheet(name)
    panels=[]
    for title,y0,y1 in specs:
        sub=m[y0:y1]
        fr=st.frames_by_overlap(sub)
        x1max=max(f[1] for f in fr)
        c=im.crop((0,y0,min(im.width,x1max+6),y1)).convert('RGB')
        c=c.resize((c.width*scale,c.height*scale),Image.NEAREST)
        d=ImageDraw.Draw(c)
        for i,(fx0,fx1,fy0,fy1) in enumerate(fr):
            d.rectangle([fx0*scale,0,fx1*scale-1,c.height-1],outline=(255,0,0))
            d.text((fx0*scale+2,2),str(i),fill=(255,255,0))
        panels.append((title,c,len(fr)))
    W=max(p[1].width for p in panels)+10
    H=sum(p[1].height+22 for p in panels)+10
    cv=Image.new('RGB',(W,H),(255,255,255)); dd=ImageDraw.Draw(cv); y=5
    for t,c,n in panels:
        dd.text((4,y),f"{t}  [{n} frames]",fill=(0,0,0)); y+=14
        cv.paste(c,(4,y)); y+=c.height+8
    cv.save(out); print(out, cv.size, [(t,n) for t,_,n in panels])

if __name__=='__main__':
    strip('naruto',[('STANCE',575,647),('RUN',669,722),('WALK',755,825),
                    ('DASH',863,925),('JUMP+GUARD',944,1015)],
          '/tmp/claude-0/s/911959872998/scratchpad/nar_move.png')
    strip('sasuke',[('STANCE',270,359),('RUN',365,439),('DASH',465,531),
                    ('JUMP+GUARD',555,631)],
          '/tmp/claude-0/s/911959872998/scratchpad/sas_move.png')
