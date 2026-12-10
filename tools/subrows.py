import sys; sys.path.insert(0,'.')
import sheet_tools as st
SHEETS={'naruto':'/home/user/Fredee/AssetsSource/SpriteSheets/naruto_sheet_ORIGINAL.png',
        'sasuke':'/home/user/Fredee/AssetsSource/SpriteSheets/sasuke_sheet_ORIGINAL.png'}
def show(name, ranges):
    im,a,m=st.load(SHEETS[name],st.KEY[name])
    print('==',name)
    for title,y0,y1 in ranges:
        sub=m[y0:y1]
        bands=st.row_bands(sub,gap=2)
        print(' %-22s y%d-%d -> %d sub-rows'%(title,y0,y1,len(bands)))
        for b0,b1 in bands:
            fr=st.frames_by_overlap(m[y0+b0:y0+b1])
            print('      y%d-%d  %2d frames  %s'%(y0+b0,y0+b1,len(fr),[(f[0],f[1]) for f in fr]))
show('naruto',[('ATTACK COMBO',1527,1860),('ATTACK COMBO AIR',1860,2042),('STRONG ATTACK',2042,2155),
               ('SA FORWARD',2155,2250),('SA UP',2250,2358),('SA DOWN',2358,2483),('SA AIR',2483,2582),
               ('TAKING DAMAGE',1030,1127),('HEAVY DAMAGE',1127,1222),('KNOCKED DOWN',1222,1325)])
show('sasuke',[('ATTACK COMBO',944,1258),('ATTACK COMBO AIR',1258,1487),('STRONG ATTACK',1487,1606),
               ('SA FORWARD',1606,1716),('SA UP',1716,1833),('SA DOWN',1833,1938),('SA BACK',1938,2067),
               ('TAKING DAMAGE',639,742),('HEAVY DAMAGE',742,853),('KNOCKED DOWN',853,944)])
