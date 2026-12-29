"""Exercise ViceGlide's actual Luau rotations against the 079 arm geometry.
Run from arm/ with python balance.py <luau>. This is not a game capture.
"""
from pathlib import Path
import subprocess, sys, tempfile
import numpy as np
from scipy.spatial.transform import Rotation as R
from arm import clav, rest

repo = Path(__file__).resolve().parents[1]
fixture = {}
exec((repo/'test.py').read_text(encoding='utf-8').split('script=Path(')[0], fixture)
mock, tests = fixture['mock'], fixture['tests']
runner = tests[tests.index('local function go('):tests.index('valid=false;go(')]
runner += tests[tests.index('local function mounted('):tests.index('-- 095: instrument')]
runner += """
fixture.addon=true;selected=#fleet;mounted()
local b=ride.balance
local function emit(phase,drive,turn,atRest)
 speed=if atRest then 0 else 17
 local f=ride.profile;local dt=.02
 local prior=speed-dt*drive*(if drive>=0 then f.accel else f.brake)
 b.phase=phase-dt*(if speed==0 then 1.55 else 2)
 b.spread,b.pitch,b.bank,b.drive,b.curve,b.fade=0,0,0,0,0,1
 for n=1,55 do
  balance.apply(player,ride,dt,prior,turn,.50,drive>0,drive<0,speed>0)
 end
 local out={speed,drive,turn}
 for _,name in ipairs({'spine0','spine1','l_upperarm','l_forearm','r_upperarm','r_forearm','l_hand','r_hand'}) do
  local r=fixture.bal['skel_'..name].rot
  for _,v in ipairs({r.x,r.y,r.z,r.w}) do table.insert(out,v) end
 end
 print('FK '..table.concat(out,' '))
end
for mode=1,2 do
scene.armed=mode==2;b.gearAt=nil
for n=1,48 do
 for j=-2,2 do for k=-2,2 do emit(n*.31,j*.5,k*.5) end end
end
-- Sample consecutive time points over the long and short gesture periods.
for j=1,480 do emit(j*.125,0,0,false);emit(j*.125,0,0,true) end
end
leave()
"""
with tempfile.TemporaryDirectory() as d:
    path=Path(d)/'balance.luau'
    path.write_text(mock+(repo/'scripts/viceglide.luau').read_text(encoding='utf-8')+runner,encoding='utf-8')
    out=subprocess.check_output([sys.argv[1],str(path)],text=True)
values=np.array([[float(x) for x in line.split()[1:]] for line in out.splitlines() if line.startswith('FK ')])
assert values.shape==(4320,35) and np.isfinite(values).all()
armed=np.arange(len(values))>=2160
# Convert the two different mock bone frames back to wheel axes.
speed,drive,curve=values[:,:3].T
low=R.from_quat(values[:,[5,3,4,6]])
high=R.from_quat(values[:,[8,7,9,10]]*[1,-1,1,1])
chest=low*high
up=chest.apply([0,0,1])
angles=np.degrees(np.arctan2(np.c_[up[:,1],-up[:,0]], up[:,2,None]))
assert np.all(angles[drive==1,0]>12) and np.all(angles[drive==-1,0]<-10)
assert np.all(angles[curve==1,1]>7) and np.all(angles[curve==-1,1]<-7)
print('Torso degrees (forward/left):',angles.min(0).round(2),angles.max(0).round(2))
hands=[]
for j,side in enumerate((-1,1)):
    # Two link lengths and shoulder spacing measured for the neutral 079 fit.
    q,el=[R.from_quat(np.where((speed>0)[:,None],rest('glide')[i],rest('support')[i])) for i in [2*j,2*j+1]]
    offset=11+j*8
    upper=chest*R.from_matrix(clav[j])*q*R.from_quat(values[:,offset:offset+4])
    fore=upper*el*R.from_quat(values[:,offset+4:offset+8])
    shoulder=low.apply([0,0,.11])+chest.apply([side*.191,-.039,.284])+[0,-.036,.07]
    elbow=shoulder+upper.apply([.307,0,0])
    wrist=elbow+fore.apply([.266,0,0])
    wrist[:,0]+=np.where(speed>0,.005,-.006)
    print('Wrist xyz (m)',side,wrist.min(0).round(3),wrist.max(0).round(3))
    assert np.min(side*elbow[:,0])>.14 and np.min(side*wrist[:,0])>.14 and np.max(side*wrist[:,0])<.51
    assert np.max(abs(wrist[:,1]))<.28 and np.min(wrist[:,2])>-.24 and np.max(wrist[:,2])<.10
    hand=values[:,27+j*4:31+j*4]
    assert np.max(np.degrees(R.from_quat(hand).magnitude()))<12
    for parked in (True,False):
        mask=(drive==0)&(curve==0)&((speed==0)==parked)&~armed
        if j==1:
            carry=wrist[armed&(drive==0)&(curve==0)&((speed==0)==parked)]
            print("Armed right wrist range",carry.min(0).round(3),carry.max(0).round(3))
            assert np.min(carry[:,1])>.015 and np.max(carry[:,1])<.20
        arc=np.ptp(wrist[mask],axis=0)
        roll=np.ptp(np.degrees(R.from_quat(hand[mask]).as_rotvec()[:,0]))
        print('Idle' if parked else 'Cruise',side,'travel xyz (m)',arc.round(3),'wrist roll (deg)',round(roll,2))
        assert arc[0]>(.045 if parked else .024) and arc[1]>(.095 if parked else .06)
        assert roll>(10 if parked else 6)
    hands.append(wrist)
gap=np.max(abs((hands[1]-hands[0])[:,2]))
print('Max wrist height difference:',round(gap,3))
assert gap<.175
print('PASS',len(values),'balance poses under the two-link model')