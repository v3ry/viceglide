from pathlib import Path
import numpy as np, json, math
from scipy.spatial.transform import Rotation as R
axes=np.array([[[.502426,.102481,-.024727],[.101379,-.502951,-.020317],[-.028432,.015174,-.512497]],[[-.502569,.102386,-.024727],[-.101521,-.503022,-.020317],[-.028241,-.014969,.512504]]])
clav=[R.from_matrix(np.diag([-1,-1,1])@m.T/.5135).as_matrix() for m in axes]
def unit(a):return a/np.linalg.norm(a)
s=json.loads(Path('../rider079/mr01_079.vanim.json').read_text())
names=['skel_'+side+'_'+part for side in ['l','r'] for part in ['upperarm','forearm']]
def row(q):return '{'+','.join(f'{x:.8f}' for x in q)+'}'
def rest(n):
 c=next(c for c in s['clips'] if c['name']==n)
 return np.array([next(t for t in c['tracks'] if t['bone']==b)['keyframes'][0] for b in names])
# Rest local poses, and shoulder basis for the VISE post-animation pass.
# Parent shoulder is fixed in the wheel basis in 079. Width measured on MR01.
l=clav[1]
# Twist the elbow outwards. Hand X runs down the forearm; target axis +Y.
side=unit(np.array([-.45,0,1.0]));f=np.array([0,1.,0]);frame=R.from_matrix(np.stack([f,side,np.cross(f,side)],axis=1))
B=R.from_euler('z',-.215);E=R.from_euler('z',.465);W=R.from_euler('z',-.250)
q=lambda r:row(r.as_quat())
print('local rightRest={'+','.join('{'+row(rest(name)[2])+','+row(rest(name)[3])+'}' for name in ['support','glide'])+'}')
print('local clavInv,upperBase,elbow,handBase='+','.join(map(q,[R.from_matrix(l.T),frame*B,E,W])))
# Validate the right elbow, wrist, gun direction for all integer angles.
for yaw in range(-45,46):
 for pitch in range(-32,33):
  aim=R.from_euler('ZX',[yaw,pitch],degrees=True);upper=aim*frame*B;fore=upper*E;hand=fore*W
  arm=upper.apply([.307,0,0]);wrist=arm+fore.apply([.266,0,0])
  assert arm[1]>.10 and wrist[1]>.29 and wrist[0]+.191>-.23
  assert np.linalg.norm(hand.apply([1,0,0])-aim.apply([0,1,0]))<1e-6
