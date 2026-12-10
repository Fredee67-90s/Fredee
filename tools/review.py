import sys, json, os
sys.path.insert(0,'/home/user/Fredee/tools')
from PIL import Image, ImageDraw
import sheet_tools as st

SHEETS={'naruto':'/home/user/Fredee/AssetsSource/SpriteSheets/naruto_sheet_ORIGINAL.png',
        'sasuke':'/home/user/Fredee/AssetsSource/SpriteSheets/sasuke_sheet_ORIGINAL.png'}

def analyse(name):
    im,a,m = st.load(SHEETS[name], st.KEY[name])
    bands = st.row_bands(m)
    rows=[]
    for y0,y1 in bands:
        sub=m[y0:y1]
        ov=st.frames_by_overlap(sub)
        gp=st.frames_by_gap(sub)
        rows.append(dict(y0=y0,y1=y1,n_ov=len(ov),n_gap=len(gp),
                         ov=[[int(v) for v in g] for g in ov]))
    return im, rows

if __name__=='__main__':
    for name in SHEETS:
        im, rows = analyse(name)
        json.dump(rows, open(f'/tmp/claude-0/s/911959872998/scratchpad/{name}_ov.json','w'))
        print('='*60); print(name, len(rows),'rows')
        for i,r in enumerate(rows):
            flag='  <-- differs' if r['n_ov']!=r['n_gap'] else ''
            print(f"{i:3d} y={r['y0']:5d}-{r['y1']:5d} ov={r['n_ov']:3d} gap={r['n_gap']:3d}{flag}")
