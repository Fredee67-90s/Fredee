import sys, os, json, glob
from PIL import Image, ImageDraw
ROOT='/home/user/Fredee/Characters'
def build(char,out,scale=2):
    rows=[]
    for aj in sorted(glob.glob(f'{ROOT}/{char}/*/*/anim.json')):
        m=json.load(open(aj)); d=os.path.dirname(aj)
        imgs=[Image.open(os.path.join(d,f['file'])).convert('RGBA') for f in m['frames']]
        rows.append((f"{m['animation']}  <{m['sheet_label']}>  {len(imgs)}f", imgs, m['ground_y']))
    W=max(sum(i.width*scale+6 for i in im)+12 for _,im,_ in rows)
    H=sum(max(i.height for i in im)*scale+28 for _,im,_ in rows)+8
    cv=Image.new('RGBA',(W,H),(38,42,50,255)); d=ImageDraw.Draw(cv); y=6
    for title,imgs,g in rows:
        d.text((6,y),title,fill=(255,225,110,255)); y+=14
        h=max(i.height for i in imgs)*scale; x=6
        for im in imgs:
            big=im.resize((im.width*scale,im.height*scale),Image.NEAREST)
            cv.alpha_composite(big,(x,y))
            d.rectangle([x,y,x+big.width,y+big.height],outline=(95,105,125,255))
            d.line([(x,y+g*scale),(x+big.width,y+g*scale)],fill=(255,70,70,190))
            x+=big.width+6
        y+=h+14
    cv.convert('RGB').save(out); print(out,cv.size)
build('Naruto','/tmp/claude-0/s/911959872998/scratchpad/nar_extract.png')
build('Sasuke','/tmp/claude-0/s/911959872998/scratchpad/sas_extract.png')
