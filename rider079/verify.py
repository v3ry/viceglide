"""MR01 single-task pose. No SDK or existing VFS resources are modified."""
from pathlib import Path
import sys,struct,math,json
import numpy as np
from scipy.spatial.transform import Rotation as R,Slerp
here=Path(__file__).resolve().parent
base=here.parent
sdk=Path(sys.argv[1]).resolve()/'scripts/stream-anim'
sys.path.insert(0,str(sdk))
import zcd_write as w,zcd_inspect as chk
spec=json.loads((base/'mr01_071.vanim.json').read_text())
original=(base/'mods/stream/addon/v3_mr01_rider071.zcd').read_bytes()
assert w.compile_spec(spec)[0]==original
# Measured clavicle frames in the rider's forward basis. Fit two bones, not hands.
axes=np.array([[[.502426,.102481,-.024727],[.101379,-.502951,-.020317],[-.028432,.015174,-.512497]],[[-.502569,.102386,-.024727],[-.101521,-.503022,-.020317],[-.028241,-.014969,.512504]]])
clav=[R.from_matrix(np.diag([-1,-1,1])@m.T/.5135).as_matrix() for m in axes]
def unit(a):return a/np.linalg.norm(a)
spec['dict']='v3_mr01_rider079'
for c in spec['clips']:
    c['root_space']='native'
    # Small, constant elbow bend and lateral clearance; no wrist or spine track.
    ride=c['name']!='support'
    for i,side in enumerate(('l','r')):
        sign=2*i-1
        x=unit(np.array([sign*(.155 if not ride else .19),-.135,-1.]))
        y=unit(np.array([0.,1.,0.])-x*x[1])
        A=clav[i].T@np.stack([x,y,np.cross(x,y)],axis=1)
        for bone,q in [('upperarm',R.from_matrix(A)),('forearm',R.from_euler('z',22 if not ride else 27,degrees=True))]:
            v=q.as_quat(canonical=True);assert v[3]>.3
            c['tracks'].append(dict(bone='skel_'+side+'_'+bone,kind='boneRotation',keyframes=[v.round(9).tolist()]))
# Local-only port of VISE dddfe2fb (#355), static channels only. Reject any other format.
oldblock=w._block_bytes
def padded(channels,indices):
    blob,n=oldblock(channels,indices);buf=bytearray(blob)
    count=1+max(t.track for t in channels);assert count==15
    off=32+struct.unpack_from('<I',buf,12)[0]
    counts=struct.unpack_from('<11H',buf,off);assert counts==(14,0,3)+(0,)*8
    off+=22
    for k in counts:
        off+=2*k
        for _ in range(-k%4):
            assert buf[off:off+2]==bytes(2)
            struct.pack_into('<H',buf,off,count<<2);off+=2
    assert off==len(buf)
    return bytes(buf),n
w._block_bytes=padded
try: binary,dictname,names=w.compile_spec(spec)
finally:w._block_bytes=oldblock

def decode(blob,num):
    r=chk.inspect_bytes(blob);assert r['valid'] and len(r['clips'])==12
    poses={};pads=[]
    for clip in r['clips']:
        name=clip['name'][6:-5];a,=clip['anims'];b,=a['blocks'];tracks=a['tracks']
        assert len(tracks)==num and b['frame_len']==0 and b['bit_width']==0 and a['frames']==31
        data={};pos=16+b['offset']+32+b['frame_off']+22
        for count in b['counts']:
            pos+=2*count
            for _ in range(-count%4):
                pads.append(struct.unpack_from('<H',blob,pos)[0]);pos+=2
        for ch in b['channels']:
            idx,slot=divmod(ch['item'],4);t=tracks[idx];key=(t['bone'],t['kind'],t['format'],slot)
            assert idx<num and key not in data and ch['kind'] in (0,2)
            data[key]=ch.get('xyz',ch.get('value'))
        assert len(data)==num+2 and name not in poses
        poses[name]=data
    return poses,pads
old,_=decode(original,11);new,pads=decode(binary,15)
assert new.keys()==old.keys() and len(pads)==36 and set(pads)=={60}
for name,tracks in old.items():assert all(new[name][k]==v for k,v in tracks.items())
def decoded(name,side,part):
    xyz=new[name][w.joaat('skel_'+side+'_'+part),w.TRACKS['boneRotation'][0],0,0]
    return R.from_quat([*xyz,math.sqrt(1-np.dot(xyz,xyz))])
spans=[];heights=[]
for name in new:
    result=[]
    for i,side in enumerate('lr'):
        sign=2*i-1;shoulder=np.array([sign*.191,-.039,.464]);U,V=[Slerp([0,1],R.concatenate([decoded(n,side,bone) for n in ('support',name)]))(np.linspace(0,1,51)).as_matrix() for bone in ('upperarm','forearm')]
        upper=clav[i]@U;elbow=shoulder+upper[:,:,0]*.307
        wrist=elbow+(upper@V)[:,:,0]*.266
        assert np.all(elbow[:,0]*sign>.22) and np.all(wrist[:,0]*sign>.25) and np.all(abs(wrist[:,1])<.10)
        result.append(wrist);heights.extend(wrist[:,2])
    spans.extend(result[1][:,0]-result[0][:,0])
assert min(heights)>-.14 and max(heights)<0 and min(spans)>.50 and max(spans)<.66
print('Verified decoded base poses:',len(new),'identical 071 tracks per clip: 11; pads:',len(pads),set(pads))
print('Predicted wrist spacing/relative height (m),',len(spans),'samples:',*(round(v,4) for v in (min(spans),max(spans),min(heights),max(heights))))
assert json.loads((here/'mr01_079.vanim.json').read_text())==spec
assert (base/'mods/stream/addon'/(dictname+'.zcd')).read_bytes()==binary