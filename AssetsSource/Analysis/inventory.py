import json
NAR=[(44,'HEADER: MENU ICONS / Creditos'),(263,'COLOR PALETTES'),(350,'INTRODUCTION'),(557,'STANCE'),
(652,'RUN'),(739,'WALK'),(839,'DASH'),(934,'JUMP  [+GUARD right]'),(1030,'TAKING DAMAGE [+TAKING SPECIAL DAMAGE]'),
(1127,'TAKING HEAVY DAMAGE 1/2/3'),(1222,'KNOCKED DOWN'),(1325,'CHAKRA CHARGE'),(1433,'THROW WEAPON'),
(1527,'ATTACK COMBO'),(1860,'ATTACK COMBO (AIR)'),(2042,'STRONG ATTACK'),(2155,'STRONG ATTACK (FORWARD)'),
(2250,'STRONG ATTACK (UP)'),(2358,'STRONG ATTACK (DOWN)'),(2483,'STRONG ATTACK (AIR)'),
(2582,'WINNING POSE [+FX:]'),(2698,'SPECIAL MOVE 1 (WEAK): RASENGAN'),(3007,'SPECIAL MOVE 2 (STRONG): KAGE BUNSHIN NO JUTSU'),
(3332,'SPECIAL MOVE 3 (STRONG): RISING OODAMA RASENGAN'),(3551,'SPECIAL MOVE 4 (WEAK/STRONG): FUUTON RASEN SHURIKEN'),
(3786,'SPECIAL MOVE 5 (WEAK): KYUUBI TRANSFORMATION (3 TAILS)'),(3984,'SPECIAL MOVE 6: KUCHYIOSE NO JUTSU (GAMAKICHI)'),
(4030,'FX: (summon)'),(5538,'Unused')]
SAS=[(3,'INTRODUCTION'),(257,'STANCE'),(361,'RUN'),(447,'DASH'),(541,'JUMP [+GUARD right]'),
(639,'TAKING DAMAGE [+TAKING SPECIAL DAMAGE]'),(742,'TAKING HEAVY DAMAGE 1/2/3'),(853,'KNOCKED DOWN'),
(944,'ATTACK COMBO'),(1258,'ATTACK COMBO (AIR)'),(1487,'STRONG ATTACK'),(1606,'STRONG ATTACK (FORWARD)'),
(1716,'STRONG ATTACK (UP)'),(1833,'STRONG ATTACK (DOWN)'),(1938,'STRONG ATTACK (BACK)'),(2067,'WINNING POSE'),
(2192,'SPECIAL MOVE 1 (WEAK/STRONG): KATON'),(2306,'SPECIAL MOVE 2 (WEAK/STRONG): CHIDORI'),
(2446,'SPECIAL MOVE 3 (WEAK/STRONG): KIRIN o chibaku tensei'),(2559,'SPECIAL MOVE 5 (WEAK): TSUKUYOMI OR AMATERASU'),
(2669,'SPECIAL MOVE 6 (STRONG): [NAME BLANK]'),(2792,'UNUSED ATTACK 1'),(2893,'UNUSED ATTACK 2'),
(2999,'UNUSED ATTACK 3'),(3111,'MISC'),(3242,'amenotejikara (+"intercambiar posicion con la espada")'),
(3573,'chidori combo'),(3791,'example (diagram)'),(4193,'Shinra tensei with amaterasu'),
(4361,"susano'o: chidori Eisou  + susano'o stages"),(5486,'Katon no jutsu'),(5836,'amaterasu'),
(6257,'Banshou tenin'),(6600,"Susano'o large artwork"),(7375,'author note (text)')]

for rowsf,labels,title in [('naruto_rows.json',NAR,'NARUTO (green sheet)'),('sasuke_rows.json',SAS,'SASUKE (blue sheet)')]:
    rows=json.load(open(rowsf))
    print('='*78); print(title); print('='*78)
    for i,(ly,name) in enumerate(labels):
        nxt = labels[i+1][0] if i+1<len(labels) else 10**9
        sec=[r for r in rows if ly<=r['y0']<nxt]
        tot=sum(r['n'] for r in sec)
        print(f"\n### {name}   (label y={ly})  rows={len(sec)} total_frames~{tot}")
        for r in sec:
            ws=[(x1-x0,y1b-y0b) for x0,x1,y0b,y1b in r['boxes']]
            print(f"    y{r['y0']}-{r['y1']}  n={r['n']}  sizes={ws[:16]}")
