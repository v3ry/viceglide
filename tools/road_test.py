"""Deterministic mixed-clock rides. Uses the real script, mock world, no game.
From the repository: python tools/road_test.py /path/to/luau --seconds 800
The duration is SIMULATED per wheel; results are not a physical road test.
"""
from pathlib import Path
import argparse, sys, tempfile, subprocess
ap=argparse.ArgumentParser(description=__doc__)
ap.add_argument('luau',type=Path);ap.add_argument('--seconds',type=int,default=80)
ap.add_argument('--mode',choices=('mixed','city','keyboard','legacy','sonde'),default='mixed')
ap.add_argument('--seed',type=int,default=96);ap.add_argument('--first',type=int,default=1);ap.add_argument('--last',type=int,default=12)
a=ap.parse_args();assert 1<=a.first<=a.last<=12 and 35<=a.seconds<=7200
repo=Path(__file__).resolve().parents[1]
if not (repo/'scripts/viceglide.luau').is_file():repo=Path.cwd()
path=repo/'scripts/viceglide.luau'
if not path.is_file():path=repo/'viceglide.luau'
fixture={}
exec((repo/'test.py').read_text(encoding='utf8').split('script=Path(')[0],fixture)
mock=fixture['mock'].replace('log=print,',"log=function(msg)fixture.note=msg end,")
tests=fixture['tests']
runner=tests[tests.index('local function go('):tests.index('valid=false;go(')]+tests[tests.index('local function mounted('):tests.index('-- 095: instrument')]
runner+=f"local mode='{a.mode}';local first,lastModel,seed,ms={a.first},{a.last},{a.seed},{a.seconds*1000}\n"
runner+="""
fixture.addon=true
if mode=='legacy' then
 vise.ui.draw_text_px=nil;vise.ui.draw_text=function(x1,y1,t1,r,g,b,a1) fixture.basicText=t1;assert(g<=1 and y1>0) end
end
for i=first,lastModel do
 math.randomseed(seed*11+i)
 selected=i;mounted();local f=fleet[i];assert(ride.profile==f)
 local cap=f.limit
 if mode=='city' and i~=1 then
  go({DECIMAL=true},2);go({},2);cap=25;assert(ride.city)
 end
 local start=t;local nextCorner=0;local turn=0;local frames=0;local metres=0;local events=0;local top=0;local stops=0
 local epoch=-1;local obstacle=0;local nextChange=0;local clock=16
 while t-start<ms do
  local elapsed=t-start;local lap=math.floor(elapsed/40000);local phase=elapsed%40000
  if lap~=epoch then epoch=lap;obstacle=math.random(1,4) end
  if elapsed>=nextChange then
   clock=({7,8,11,13,16,17,20,25,33,40,50,67,77})[math.random(1,13)]
   nextChange=elapsed+math.random(400,1900)
  end
  local dt=math.clamp(clock+math.random(-4,4),5,80);fixture.dt=dt
  if elapsed>=nextCorner then nextCorner=elapsed+math.random(480,3800);turn=math.random(-100,100)/100 end
  local keys={LY=1,LX=turn}
  if phase>13700 and phase<17500 then keys.RMB=true;keys.scoped=true end
  if phase>=18300 and phase<21200 then keys.LY=.65 end
  if phase>=26000 and phase<27100 then
   scene.car=obstacle==1;wall=obstacle==2;npc=obstacle==3;scene.noProbe=obstacle==4
  end
  if phase>=27500 and phase<30800 then keys={} end
  if phase>=37000 then keys={S=true} end
  if mode=='keyboard' then
   local left,right=keys.LX and keys.LX<-.45,keys.LX and keys.LX>.45
   if keys.LY then
    keys.LX=nil;keys.LY=nil
    if lap%2==0 then keys.W=true;keys.A=left else keys.Z=true;keys.Q=left end
    keys.D=right
   end
  elseif mode=='legacy' then
   if lap%2==0 then fixture.width,fixture.heightPx=1280,720 else fixture.width,fixture.heightPx=3840,2160 end
  elseif mode=='sonde' then
   scene.pending=phase>=20100 and phase<20220
  end
  local beforeX,beforeY=x,y;local maxStep=dt*cap/3600
  local before=ride.trip;local old=ride.safety
  go(keys,1);frames+=1;hud()
  assert(ride and attached and ride.profile==f and not ride.dialFault,fixture.note)
  assert(speed>=0 and speed<=cap/3.6 and ride.kmh>=0 and ride.kmh<=cap and ride.kmh%1==0)
  local step=math.sqrt((x-beforeX)^2+(y-beforeY)^2)
  assert(ride.trip>=before and step<=maxStep+.00001 and math.abs(metres-ride.trip)<.0001,'readback drift')
  metres+=step;top=math.max(top,ride.kmh)
  if ride.safety and not old then events+=1 end
  if phase>=26000 and phase<27500 then
   assert(step==0 and ride.safety and ride.kmh==0,'obstacle ignored '..f.id..' '..phase..' '..obstacle..' '..step..' '..tostring(ride.safety)..' '..ride.kmh);stops+=1
  end
  wall=false;npc=false;scene.car=false;scene.noProbe=false
 end
 if mode=='legacy' then assert(fixture.basicText) end
 assert(top==cap and events>0 and stops>0 and scene.writes==0 and fixture.lookBlocks==0 and fixture.bus==0 and not fixture.invalidRead)
 fixture.dt=nil;go({S=true},115);go({},20);assert(speed==0 and ride.kmh==0 and ride.checked and ride.clip=='support')
 leave();print(string.format('ROAD %s %d %s %d %d %.3f %d %d %d',mode,seed,f.id,ms,frames,metres,top,events,stops))
end
"""
with tempfile.TemporaryDirectory() as td:
 p=Path(td)/'road.luau';p.write_text(mock+path.read_text(encoding='utf8')+runner,encoding='utf8')
 r=subprocess.run([str(a.luau.resolve()),str(p)],text=True,capture_output=True,encoding='utf8')
 for row in r.stdout.splitlines():
  if row.startswith('ROAD '):print(row)
 if r.returncode:print(r.stderr[:410],*r.stdout.splitlines()[-4:],sep='\n',file=sys.stderr)
 sys.exit(r.returncode)