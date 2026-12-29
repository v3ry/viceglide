"""Create the 0.9.6 fleet in a NEW directory using the local VISE 1.2 SDK.
Requires the original 0.9.4 or 0.9.5 VFS catalogue and
private donor files. The game folder is never opened for writing here.
"""
from pathlib import Path
from hashlib import sha256
import argparse, struct, subprocess, sys, tempfile

KEYS=['v8s', 'v9', 'aero', 's16', 's22', 'v13', 'f18', 'falko', 't4x', 'xr30', 'p6']
ADDED=['falko', 't4x', 'xr30']
V095='a41ba434e5dadfe05b59ad91c43cb65493577620e33afa3a888c449effa1becb'
PALETTE='Ice=2,4 Pad=0,0 Rim=0,2 Grip=4,1 Alloy=1,1 Cobalt=3,2 Light=3,4 Stop=4,4'.split()
OLD='f76836c54ace2bfc3c0260a4e30e532840927e008eb7173283b51f600558e4d4'
DONOR='prop_am_camera_action_01a'

def check(ok,msg):
 if not ok: raise ValueError(msg)

def pin(p,want):
 data=p.read_bytes();check(sha256(data).hexdigest()==want,str(p));return data

def catalogue(mt,old,names,count):
 # Grow the two data blocks once, not once per wheel. All stock entries and
 # the earlier MR01 keep their exact packed pointer, order and record bytes.
 m=mt.Meta(old[16:]);arr,ptrs=mt._archetypes(m)
 src=mt._find(m,ptrs,DONOR);check(src and mt._find(m,ptrs,'v3_mr01'),'base records')
 block=src & mt.BLOCK_MASK;listing=m.u64(arr)&mt.BLOCK_MASK
 size,fields=m.structs[m.blocks[block-1][0]]
 check(size==184 and block!=listing and len(ptrs)==count,'base structure')
 check([fields[mt.meta_hash(k)][0]for k in ('bbMin','bbMax','bsCentre','bsRadius')]==[64,76,88,100],'bounds layout')
 def records(v,ps):return [bytes(v.s[v.where(p):v.where(p)+v.structs[v.blocks[(p&mt.BLOCK_MASK)-1][0]][0]]) for p in ps]
 before=records(m,ptrs);check(all(mt._find(m,ptrs,n) is None for n in names),'duplicate model')
 offset=mt._grow_block(m,block,size,bytes(m.s[m.where(src):m.where(src)+size])*len(names))
 new=list(ptrs)
 for i,name in enumerate(names):
  p=block|((offset+i*size)<<20);new.append(p);at=m.where(p,size)
  mt._rename(m,at,DONOR,name)
  struct.pack_into('<10f',m.s,at+64,-.24,-.36,-.055,.24,.36,.73,0,0,.33,.60)
 index=mt._grow_block(m,listing,8,struct.pack(f'<{len(new)}Q',*new))
 struct.pack_into('<QHH',m.s,arr,listing|(index<<20),len(new),len(new))
 raw=mt.resource(bytes(m.s),0x000B0000,3)
 v=mt.Meta(raw[16:]);_,got=mt._archetypes(v)
 check(list(got)==new and len(set(new))==len(new),'pointers')
 check(records(v,got[:len(ptrs)])==before,'stock or MR01 data changed')
 for name,p in zip(names,got[len(ptrs):]):
  check(mt._find(v,got,name)==p and all(v.u64(v.where(p)+o)==mt.mm3_64(name)for o in (8,32)),name)
  check(all(v.u32(v.where(p)+v.field('CBaseArchetypeDef',f))==mt.joaat(name) for f in ('name','assetName')),name)
 print('CATALOGUE',len(before),'unchanged +',len(names),'new =',len(got),flush=True)
 return raw

def drawable(raw,zdr,rsc8,triangles):
 data=bytearray(raw);magic,version,sf,gf=struct.unpack_from('<4I',raw)
 size=sf&rsc8.SYSTEM_SIZE_MASK
 check(magic==rsc8.MAGIC and 16+size+(gf&rsc8.GRAPHICS_SIZE_MASK)==len(raw),'RSC8 size')
 lo,hi=(-.38,-.43,-.25),(.38,.43,.86)
 struct.pack_into('<7f',data,48,0,0,.305,.81,*lo);struct.pack_into('<3f',data,80,*hi)
 for pos in (14736,14768,14864,14896,14992,15024,15120,15152):
  check(raw[pos:pos+32]==raw[64:76]+raw[64:68]+raw[80:92]+raw[80:84],'LOD layout')
  struct.pack_into('<8f',data,pos,*lo,lo[0],*hi,hi[0])
 dr=zdr.Drawable(zdr.Resource(data[16:],size))
 check(len(dr.lods)==4 and all(dr.lods),'LODs')
 for lod in dr.lods:
  first=lod[0].geometries[0]
  cluster,used,refs=struct.unpack_from('<3I',raw,16+size+first.ib.data)
  desc=struct.unpack_from('<I',raw,16+first.desc+8)[0]
  check(cluster>>31==1 and cluster&0x7fffffff==desc&0xffff and used==desc>>16==triangles and first.vertices>0 and refs>=first.vertices,('clusters',cluster,used,refs,desc,first.vertices,triangles))
  for mesh in lod:
   for geom in mesh.geometries:
    for buf in (geom.ib,geom.vb):check(0<=buf.data and buf.data+buf.stride*buf.count<=len(raw)-16-size,'buffer outside graphic section')
 return bytes(data)

def main():
 ap=argparse.ArgumentParser(description=__doc__)
 for arg in ('sdk','donors','catalogue','meshes','out'):ap.add_argument(arg,type=Path)
 a=ap.parse_args();check(not a.out.exists(),'use a fresh directory')
 tools=a.sdk.resolve()/'scripts/stream-prop';sys.path.insert(0,str(tools))
 import map_types as mt, zdr, rsc8
 typ=a.donors.resolve()/'am_electronics.#typ';dr=a.donors.resolve()/'Prop_Am_Camera_Action_01a.#dr'
 pin(typ,'526138731e9a0b957205a81d0009cf285dbbeaa093d238bb3b25009bb1e38cdb');pin(dr,'8889e8337ccc65ce6a00e4323aebbffafe09c01989eda6349f3153627502b7de')
 base=a.catalogue.read_bytes()
 def assets(keys):return ['v3_mr_'+key for key in keys]
 fresh=sha256(base).hexdigest()==OLD
 if fresh:
  # Replay 095 before appending, keeping the indices of resident assets.
  base=catalogue(mt,base,assets([k for k in KEYS if k not in ADDED]),296)
 check(sha256(base).hexdigest()==V095,'unrecognised catalogue or wrong builder')
 names=assets(KEYS if fresh else ADDED)
 result={'am_electronics.ztyp':catalogue(mt,base,assets(ADDED),304)}
 for n in names:
  obj=a.meshes/(n+'.obj');lines=obj.read_text('utf-8').splitlines()
  coords=[tuple(map(float,l.split()[1:4]))for l in lines if l.startswith('v ')]
  check(coords and all(abs(x)<.24 and abs(y)<.36 and -.055<z<.73 for x,y,z in coords),'archetype bounds')
  check(abs(min(z for x,y,z in coords))<.004,'wheel ground')
  check({l[7:] for l in lines if l.startswith('usemtl ')}<={p.split('=')[0] for p in PALETTE},'material')
  tris=sum(1 for l in lines if l.startswith('f '))
  with tempfile.TemporaryDirectory() as work:
   subprocess.run([sys.executable,'-I',str(tools/'stream_prop.py'),'--obj',str(obj.resolve()),'--name',n,'--out',work,'--donor-dr',str(dr),'--donor-typ',str(typ),'--stock-typ','--palette',*PALETTE],check=True,stdout=subprocess.DEVNULL)
   rel='addon/'+n+'.zdr';result[rel]=drawable((Path(work)/rel).read_bytes(),zdr,rsc8,tris)
   print(n,tris,'triangles, 4 LOD buffers checked',flush=True)
 check(len(set(result.values()))==len(names)+1,'duplicate output')
 a.out.mkdir(parents=True,exist_ok=False);(a.out/'addon').mkdir()
 for n,data in result.items():
  p=a.out/n
  with p.open('xb') as f:f.write(data)
  check(p.read_bytes()==data,'write '+n);print(n,sha256(data).hexdigest())
if __name__=='__main__':main()