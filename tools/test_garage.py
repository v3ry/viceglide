"""Exercise the unmodified VISE 1.2 BodyProp queue with mock game natives.
Usage: python tools/test_garage.py <luau> <path-to-SDK-body_prop.luau>
"""
from pathlib import Path
import hashlib,sys,subprocess,tempfile
repo=Path(__file__).resolve().parents[1]
if not (repo/'scripts/viceglide.luau').is_file():repo=Path.cwd()
path=repo/'scripts/viceglide.luau'
if not path.is_file():path=repo/'viceglide.luau'
lib=Path(sys.argv[2]).read_text(encoding='utf8')
assert hashlib.sha256(lib.encode()).hexdigest()=='9898f19c24f38551536dc85e1f38d90ad1da841aa39be5fc5bddf85a938b7de3'
fixture={}
exec((repo/'test.py').read_text(encoding='utf8').split('script=Path(')[0],fixture)
mock=fixture['mock'];tests=fixture['tests']
mock=mock[:mock.index('local function require(n)')]+mock[mock.index('local valid=true'):]
mock=mock.replace('==77','==fixture.obj').replace("assert(id=='garage_id');return fixture.stored", "if id=='garage_id' then return fixture.stored end;return nil")
mock+="""
local world,delays,serial,deleted={},{},0,0
local native=vise.native.call
vise.native.handle_valid=function(h) return type(h)=='string' and #h==16 end
vise.native.call=function(n,sig,p,a,b,z,out,...)
 if n=='ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS' then return x+a,y+b,z+1 end
 if n=='VISE::_CREATE_OBJECT' then
  serial+=1
  local id=string.format('MR01:%011d',serial)
  world[id]={model=p,at=t+(delays[p] or 1)}
  return 1
 elseif n=='OBJECT::GET_CLOSEST_OBJECT_OF_TYPE' then
  for id,obj in pairs(world) do if obj.model==out and t>=obj.at then return id end end
  return string.rep(string.char(0),16)
 elseif n=='ENTITY::GET_ENTITY_MODEL' and p~=player then return world[p].model
 elseif n=='ENTITY::DOES_ENTITY_EXIST' and p~=player then return world[p]~=nil
 elseif n=='ENTITY::SET_ENTITY_COLLISION' then assert(world[p]);fixture.obj=p;return
 elseif n=='ENTITY::DETACH_ENTITY' and p~=player then assert(world[p]);return
 elseif n=='OBJECT::DELETE_OBJECT' then
  local id=buffer.tostring(p);assert(world[id]);world[id]=nil;deleted+=1;return
 end
 return native(n,sig,p,a,b,z,out,...)
end
local function require(n)
 assert(n=='body_prop')
"""+lib+"""
end
"""
run=tests[tests.index('local function go('):tests.index('valid=false;go(')]+"""
local function verify(i)
 assert(ride and attached and ride.checked and ride.index==i,'not mounted '..i)
 assert(world[ride.obj].model==fleet[i].asset,'wrong object for '..fleet[i].id..' : '..world[ride.obj].model)
 assert(prop.model==world[ride.obj].model and prop.models[1]==prop.model)
end
go({NUMPAD5=true},1);go({},35);verify(1)
for j=1,3 do
 for i=1,#fleet do
  go({NUMPAD3=true},1);go({},60);verify(i%#fleet+1)
  assert(fixture.stored==fleet[ride.index].id and not next(prop.asked) and not next(prop.leftover))
 end
end
go({NUMPAD5=true},1);go({},4);assert(not next(world) and serial==deleted and not attached)
print('PASS real BodyProp, all models, three garage cycles, storage and deletion')
-- A previously cancelled request can arrive before the current wheel.
delays[fleet[1].asset]=450;delays[fleet[2].asset]=650
go({NUMPAD5=true},1);go({},1);go({NUMPAD5=true},1);go({},1);assert(not rider and #prop.asked==1)
selected=2;go({NUMPAD5=true},1);go({},46);verify(2)
assert(serial==deleted+1)
go({NUMPAD5=true},1);go({},30);assert(not next(world) and serial==deleted and not attached and not next(prop.asked))
print('PASS real BodyProp reversed delivery and no orphaned props',serial,deleted)
"""
with tempfile.TemporaryDirectory() as td:
 p=Path(td)/'garage.luau';p.write_text(mock+path.read_text(encoding='utf8')+run,encoding='utf8')
 r=subprocess.run([sys.argv[1],str(p)],text=True,capture_output=True,encoding='utf8')
 if r.returncode:print(r.stderr[:280]);print(*r.stdout.splitlines()[-7:],sep='\n')
 else:print(*[s for s in r.stdout.splitlines() if s.startswith('PASS ')],sep='\n')
 sys.exit(r.returncode)