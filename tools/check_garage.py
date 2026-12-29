"""Validate the authored fleet offline. Run from an ordinary Python 3 interpreter."""
from pathlib import Path
import hashlib, re
from build_garage import KEYS, PALETTE, check

ROOT=Path(__file__).resolve().parents[1]
code=(ROOT/'scripts/viceglide.luau').read_text('utf-8')
profiles=re.findall(r"id='([^']+)',name='([^']+)',make='([^']+)',asset='([^']+)',limit=(\d+)",code)
check([p[0] for p in profiles]==['mr01']+KEYS,'wrong order or duplicate profile')
check([int(p[4]) for p in profiles]==[25,35,45,55,60,70,90,107,50,58,89,108],'unexpected speed cap')
check([p[2] for p in profiles]==['Leonida','InMotive','InMotive','NoxFet','KingTone','KingTone','InMotive','KingTone','BeGlide','BeGlide','BeGlide','InMotive'],'unexpected HUD brand')
allowed={x.split('=')[0] for x in PALETTE}
folder=ROOT/'model/garage'
check({f.stem for f in folder.glob('*.obj')}=={p[3] for p in profiles[1:]},'wrong fleet')
shapes=set();pedals=set();total=0
for key,name,brand,asset,cap in profiles[1:]:
    check(asset=='v3_mr_'+key,key)
    obj=folder/(asset+'.obj');mtl=obj.with_suffix('.mtl')
    declarations=mtl.read_text('utf-8').splitlines()
    check(not any(l.startswith(('map_','bump','disp')) for l in declarations),'external materials')
    palette={l[7:] for l in declarations if l.startswith('newmtl ')}
    lines=obj.read_text('utf-8').splitlines()
    check([l[7:] for l in lines if l.startswith('mtllib ')]==[mtl.name],asset)
    used={l[7:]for l in lines if l.startswith('usemtl ')}
    check(used and used<=palette and used<=allowed,(asset,used-palette,used-allowed))
    coords=[];decks=[];part='';n=0;normals=0;pieces=set()
    for l in lines:
        if l.startswith('o '):part=l[2:].split('.')[0];pieces.add(part)
        elif l.startswith('vn '):normals+=1
        elif l.startswith('v '):
            v=tuple(map(float,l.split()[1:]));x,y,z=v
            check(abs(x)<.24 and abs(y)<.36 and -.055<z<.73,asset+' outside VFS bounds')
            coords.append(v)
            if part=='Plate':decks.append(v)
        elif l.startswith('f '):
            face=[k.split('/') for k in l.split()[1:]]
            ids=[int(k[0]) for k in face]
            check(len(ids)==len(set(ids))==3 and 0<min(ids)<=max(ids)<=len(coords),asset+' invalid face')
            check(all(0<int(k[-1])<=normals for k in face),asset+' invalid normal')
            n+=1
    check({'Hub','Rim','Plate','Hinge','Grip','Guard','Casing'}<=pieces,asset+' missing part')
    check(max(v[0] for v in decks)>.12 and min(v[0] for v in decks)<-.12,asset+' pedals')
    pedals.add(tuple((min(v),max(v)) for v in zip(*decks)))
    check(abs(min(v[2] for v in coords))<.003 and n>0,asset+' ground contact')
    shapes.add(hashlib.sha256(repr(sorted(coords)).encode()).hexdigest());total+=n
    print(f'{brand} {name}: {cap} km/h; {n} triangles, {len(used)} materials')
check(len(shapes)==len(KEYS),'duplicate geometry')
check(len(pedals)==1,('different pedal envelopes',pedals))
print('PASS',len(shapes),'distinct wheels, matching pedals,',total,'triangles')