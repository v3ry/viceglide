from pathlib import Path
from subprocess import run
from sys import argv
from tempfile import NamedTemporaryFile

mock = """
local t,k,x,y,h,c,water,available,attached=0,{},0,0,0,0,false,true,false
local tick,unload,wall,busy,count=nil,nil,false,0,0
local function require(n) return {new=function() return {asked={},leftover={},hold=function(self,o) self.obj=o end,target=function() return {},{} end,clock=0,next_spawn=0,stage='none',call=function(self,what,sig,hash) assert(hash==self.model and hash==self.models[1] and self.model_i==1);count+=1;return true,if count<=busy then 0 else 1 end,update=function(self,dt,want) self.clock+=dt;if want and self.clock>=self.next_spawn then local _,q=self:call('VISE::_CREATE_OBJECT','u64,v3,b->i32',self.model,1,2,3,false);if q==1 then self:take(77) end end end,remove=function(self) self.obj=nil;self.stage='none' end} end} end
local valid=true
local fixture={dict='v3_mr01_rider071',plays={},owned=false,clip=nil,delay=0,stops=0}
local ids={'skel_l_foot','skel_l_thigh','skel_l_calf','skel_r_foot','skel_r_thigh','skel_r_calf','skel_l_hand','skel_r_hand','skel_spine0','skel_spine1','skel_l_upperarm','skel_r_upperarm'}
local function mockBone(i)
 if i==9 or i==10 then return 0,0,fixture.z+(if i==9 then .07 else .18) end
 if i==11 or i==12 then return if i==11 then -.19 else .19,0,fixture.z+.465 end
 if fixture.batch and (i==7 or i==8) and not fixture.bad then return if i==7 then -.046 else .046,.37,fixture.z+.48 end
 if i==7 or i==8 then
  local sign=if i==7 then -1 else 1
  if fixture.gesture and i==7 then
   if fixture.gesture==1 then return -.226,.362,fixture.z+.410 end
   return -.301,.342,fixture.z+.524
  end
  if fixture.bad=='aim' then return if i==7 then .051 else .324,.21,fixture.z+.07 end
  if fixture.bad=='T' then return .578*sign+fixture.ox,.132,fixture.z+.108 end
  if fixture.bad=='twist' then return .173*sign,0,if sign>0 then 1.77 else .671 end
  if fixture.bad=='cross' then return -.277*sign,0,fixture.z-.09 end
  return sign*(if fixture.clip=='support' then .277 else .295)+fixture.ox,.03,fixture.z-.09
 end
 local left=i==1
 if fixture.drift14 and (i==1 or i==4) then
  if fixture.drift14=='rest' then
   if left then return -.352,.146,.105 else return -.231,-.369,.160 end
  end
  if left then return .688,.526,1.001 else return .870,-.487,1.138 end
 end
 if fixture.air087 and (i==1 or i==4) then
  if left then return .70,.41,.67 else return .82,-.32,.61 end
 end
 if fixture.air086 and (i==1 or i==4) then
  if left then return .60,.62,.79 else return .88,.07,.78 end
 end
 if fixture.air085 and (i==1 or i==4) then
  if fixture.clip=='support' then
   if left then return .306,-.852,1.001 else return -.714,-.717,1.138 end
  else
   if left then return .005,-.944,1.156 else return -.703,-.717,1.282 end
  end
 end
 if fixture.twisted==fixture.clip then
  if fixture.clip=='support' then
   if left then return .780,.484,.653 end
   return -.606,.669,.617
  end
  if left then return .806,.563,.977 end
  return -.586,.778,1.022
 end
 if fixture.ignored then return if left then -.238 else .238,-.055,.10 end
 local base=if fixture.clip=='support' then .985 else 1.129
 local z=(if fixture.clip=='glide' and fixture.glideOffset then fixture.glideOffset else (fixture.offset or 0))+fixture.z-base
 if i==2 then return -.10,0,.96 end
 if i==3 then return -.12,.12,.55 end
 if fixture.clip=='support' then
  if left then return -.133+(fixture.ox+.010),-.055,.228+z end
  return .251+(fixture.ox+.010),-.055,.099+z
 end
 if left then return -.129,-.072,.228+z end
 return .129,-.073,.226+z
end
local refuse,render,blocked,locked=false,false,0,false
local camTest={x=0,y=0,z=0,active=false,valid=false,cut=false,on=0,creates=0,other=false,fail=false,near=false}
local npc,protected,impacts,pitch=false,false,0,0
local player=string.char(42,0,0,0,0,0,0,128)..string.rep('x',8)
local passer=string.rep('v',16)
local gear=string.rep('g',16);local weapon=string.rep('w',16);local crate=string.rep('x',16);local car=string.rep('c',16);local scene={read=0,writes=0,probes=0}
fixture.enabled={};fixture.writes=0;fixture.fires=0;fixture.vx=0;fixture.vy=0;fixture.motion=0;fixture.ik=1;fixture.detaches=0
local hud
fixture.direct=0;fixture.reloads=0;fixture.refills=0;fixture.lookBlocks=0
fixture.lookReads=0;fixture.bus=0
local function noCameraBus() fixture.bus+=1;error('unexpected camera event') end
local vise={events={on=noCameraBus,emit=noCameraBus},weapon={tuning={get_field=function(key,field)
  assert(key==fixture.spec and field=='time_between_shots')
  if fixture.interval then return {value=fixture.interval} end
 end}},gameui={phone={is_open=function() return k.phone end}},storage={get=function(id) assert(id=='garage_id');return fixture.stored end,
 set=function(id,value) assert(id=='garage_id');if fixture.writeError then return false end;fixture.stored=value;fixture.saves=(fixture.saves or 0)+1;return true end},
 ui={on_hud=function(fn) hud=fn end,viewport_size=function() return fixture.width or 1920,fixture.heightPx or 1080 end,
 draw_rect=function(x1,y1,w1,h1,r,g,b,a,round)
  assert(x1>0 and y1>0 and w1>0 and h1>0 and x1+w1<=(fixture.width or 1920) and y1+h1<=(fixture.heightPx or 1080))
  assert(r>=0 and r<=1 and g>=0 and g<=1 and b>=0 and b<=1 and a>=0 and a<=1)
  if fixture.capture then table.insert(fixture.capture,{'rect',x1,y1,w1,h1,r,g,b,a,round}) end
 end,draw_text_px=function(x1,y1,text,size,r,g,b,a,wt,align)
  assert(type(text)=='string' and x1>0 and y1>0 and r<=1 and g<=1 and b<=1 and a<=1 and wt<=2 and align<=2 and size>0)
  if fixture.capture then table.insert(fixture.capture,{'text',x1,y1,text,size,r,g,b,a,wt,align}) end
  return true
 end,draw_line=function(s,t) fixture.dot={s,t} end},joaat=function(n) return if n=='gun_muzzle' then 9901 elseif n=='gun_barrel' then 9902 else table.find(ids,n) or n end,anim={
 pose={is_available=function() return not fixture.noAPI end,
 set_many=function(p,rows,o)
  if o.additive then
   assert(p==player and #p==16 and o.ttl==180 and o.weight==1 and attached and fixture.dict=='v3_mr01_rider079')
   if fixture.brokenAxis then assert(not rows.skel_spine0 and not rows.skel_spine1)
   else assert(rows.skel_spine0 and rows.skel_spine1) end
   assert(not fixture.batch and rows.skel_l_upperarm and rows.skel_l_forearm and rows.skel_r_upperarm and rows.skel_r_forearm)
   local n=0
   for _,v in pairs(rows) do
    n+=1;local u=v.rot
    assert(not v.pos and not v.scale and math.abs(u.x^2+u.y^2+u.z^2+u.w^2-1)<.00001 and u.w>(if (scene.armed or fixture.stowing) and v==rows.skel_r_forearm then .95 else .98))
   end
   assert(rows.skel_l_hand and rows.skel_r_hand and n==(if fixture.brokenAxis then 6 else 8))
   if fixture.balanceRefuse then return false,'refused' end
   fixture.bal=rows;return true
  end
  assert(not fixture.bal)
  assert(p==player and #p==16 and o.ttl==180 and not o.additive and o.weight==1 and not locked and render)
  assert(not rows.skel_l_upperarm and not rows.skel_l_forearm and rows.skel_r_hand and rows.skel_r_upperarm and rows.skel_r_forearm and fixture.dict=='v3_mr01_rider079' and attached)
  local n=0
  for name,row in pairs(rows) do
   n+=1;local u=row.rot;assert(math.abs(u.x^2+u.y^2+u.z^2+u.w^2-1)<.00001)
   assert(not row.pos and not row.scale)
  end
  assert(n==3)
  if fixture.fkRefuse then return false,'not_found' end
  fixture.batch=rows;return true
 end,
 clear_all=function()
  if fixture.blockClear then return false end
  fixture.batch=nil;fixture.bal=nil;return true
 end},
 dict_exists=function(d) return not refuse and (d=='v3_mr01_rider071' or (fixture.addon and d=='v3_mr01_rider079')) end,
 request_dict=function(d) if fixture.owned then assert(not fixture.alt and d=='v3_mr01_rider071' and d~=fixture.dict);fixture.alt=true;return true end;fixture.dict=d;fixture.owned=true;return true end,
 has_dict_loaded=function(d) fixture.delay-=1;return fixture.owned and fixture.delay<0 end,
 play=function(p,d,name,o)
  assert(not o.filter and not o.secondary and not o.upper_body and not o.additive)
  assert(o.block_ik)
  assert(p==player and #p==16 and d==fixture.dict and fixture.owned and o.block_ik and o.ik_flags==1 and not o.auto_request)
  assert(not o.hold_last_frame and o.loop and not o.secondary and o.blend_in>=.08 and o.blend_in<=.18)
  if fixture.deny then return {status='unavailable'} end
  table.insert(fixture.plays,name);fixture.clip=name;return {status='playing'}
 end,
 is_playing=function(p,d,n,flag) assert(flag==3 and p==player);return fixture.clip==n and not fixture.ignored end,
 stop=function(p,d,n,blend) assert(p==player and d==fixture.dict and n~=nil and fixture.owned);fixture.stops+=1;if n==fixture.clip then fixture.clip=nil end;return true end,
 release_dict=function(d) if d~=fixture.dict then assert(fixture.alt);fixture.alt=false;return true end;assert(fixture.owned and d==fixture.dict);fixture.owned=false;return true end},mm3_64=function(s) return s end,on_tick=function(f) tick=f end,on_unload=function(f) unload=f end,log=print,input={pad_type=function() return 'dualsense' end,pad_backend=function() return 'hid' end,pad_is_down=function(b) return k[b] end,pad_axis=function(b) return k[b] or 0 end,is_down=function(b) return k[b] end},native={call=function(n,s,p,a,b,z,out,...)
 if scene.prop and p==crate then
  local v=scene.prop
  if n=='ENTITY::GET_ENTITY_MODEL' and v.model then assert(s=='h->u64');return v.model end
  if n=='ENTITY::IS_ENTITY_AN_OBJECT' then return not v.unknown end
  if n=='ENTITY::IS_ENTITY_ATTACHED' then return v.attached or false end
  if n=='ENTITY::DOES_ENTITY_HAVE_PHYSICS' then return not v.ghost end
  if n=='ENTITY::IS_ENTITY_STATIC' then return v.static or false end
  if n=='ENTITY::_IS_ENTITY_FROZEN' then return v.frozen or false end
  if n=='ENTITY::GET_ENTITY_COORDS' then return scene.target.x+(if v.stale then 5 else 0),scene.target.y,.57 end
  if n=='ENTITY::GET_ENTITY_VELOCITY' then return 0,if v.fast then 7 else 0,0 end
  if n=='OBJECT::_IS_PROP_A_DOOR' then assert(s=='h->b');return v.door end
  if n=='OBJECT::_GET_DOOR_FROM_ENTITY' then
   v.resolved+=1;assert(v.door and not v.attached and not v.ghost and not protected and s=='h->u64')
   return if v.badId then '0x0000000000000000' else '0xabc00000fed01234'
  end
  if n=='OBJECT::_IS_DYNAMIC_OBJECT' then assert(not v.door);return not v.solid end
  if n=='ENTITY::APPLY_FORCE_TO_ENTITY' then
   local ox,oy,oz,bone,localDir,scale,byMass,audio,timeScale=...
   v.pulses+=1;v.gap=scene.target.y-y;v.impulse=z
   assert(not v.door and not protected and s=='h,i32,v3,v3,i32,b,b,b,b,b->' and a==1 and math.abs(b)<.001 and z>0 and z<=3.2 and out==0)
   assert(ox==0 and oy==0 and oz==0 and bone==0 and not localDir and scale and byMass and not audio and timeScale)
   if v.reject then error('refused') end;return
  end
  if string.find(n,'::SET_') or string.find(n,'::DELETE') or string.find(n,'ACTIVATE_PHYSICS') then v.forbidden=true;error(n) end
 end
 if scene.prop and p=='0xabc00000fed01234' then
  local v=scene.prop;assert(v.door and v.resolved==1)
  if n=='OBJECT::_HAS_DOOR_BEEN_REGISTERED' then return not v.unregistered end
  if n=='OBJECT::_IS_LOCKED_DOOR' then return v.lock or false end
  if n=='OBJECT::_IS_BARRED_DOOR' then return v.bar or false end
  if n=='OBJECT::_IS_STUCK_DOOR' then return v.stuck or false end
  if n=='OBJECT::DOOR_SYSTEM_GET_IS_PHYSICS_LOADED' then return not v.unloaded end
  if n=='OBJECT::_GET_DOOR_OPEN_RATIO' then return if v.limit then -.99 else v.ratio or 0 end
  if n=='OBJECT::_START_DOOR_SWING_AWAY_FROM_PLAYER' then
   v.swings+=1;v.gap=scene.target.y-y
   assert(s=='u64,f32,b->' and a>=.58 and a<=.96 and b==false and not v.lock and not v.bar)
   if v.reject then error('refused') end;return
  end
  v.forbidden=true;error(n)
 end
 if p==weapon and not scene.axes and n=='ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME' then return -1 end
 if p==weapon and scene.axes then
  if n=='ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME' then return if scene.axes=='bones' then a else -1 end
  if n=='ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE' then return 0,if a==9901 then .21 else 0,.3 end
  if n=='ENTITY::GET_ENTITY_FORWARD_VECTOR' then return 1,0,0 end
  if n=='ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS' then return 10,20+(if scene.axes=='other' then 0 else a),30 end
 end
 if p==passer or p==car then
  if (string.find(n,'::SET_') and n~='ENTITY::SET_ENTITY_VELOCITY') or string.find(n,'::DELETE') or string.find(n,'::CLEAR_') then scene.writes+=1 end
 end
 if p==passer or p==car then
  if n=='ENTITY::IS_ENTITY_ATTACHED' then return scene.linked or false end
  if n=='ENTITY::IS_ENTITY_DEAD' then return scene.dead or false end
  if n=='ENTITY::DOES_ENTITY_HAVE_PHYSICS' then assert(s=='h->b' and p==car);return not scene.noBody end
  if n=='ENTITY::_IS_ENTITY_FROZEN' then assert(s=='h->b' and p==car);return scene.iced or false end
  if n=='PED::_REQUEST_RAGDOLL_FOR_PED' then
   assert(p==passer and s=='h,buf->b' and buffer.len(a)==128 and buffer.readu32(a,0)==0x4349E22B)
   local lo,hi=buffer.readi32(a,4),buffer.readi32(a,8)
   assert(lo>=290 and lo<=740 and hi>=700 and hi<=1450 and lo<hi and buffer.readi32(a,12)==0)
   assert(not protected and not (scene.seated or scene.dead or scene.linked or scene.otherPlayer or scene.animal or scene.hidden))
   scene.trips=(scene.trips or 0)+1
   if scene.tripError then error('unavailable') end
   if scene.immediate then scene.loose=true end
   return not scene.denied
  end
  if n=='PED::IS_PED_RAGDOLL' then assert(s=='h->b' and p==passer);return scene.loose or false end
  if n=='PED::IS_PED_A_PLAYER' then return scene.otherPlayer or false end
  if n=='PED::IS_PED_IN_ANY_VEHICLE' then return scene.seated or false end
  if n=='PED::IS_PED_HUMAN' then return p==passer and not scene.animal end
  if n=='ENTITY::GET_ENTITY_COORDS' and scene.target then return scene.target.x+(if scene.stale then 9 else 0),scene.target.y,scene.rootZ or 1 end
  if n=='ENTITY::GET_ENTITY_VELOCITY' then
   assert(s=='h,i32->v3' and a==-1)
   local v=scene.live
   if v then return v.x,v.y,v.z end
   return scene.cross or 0,scene.flow or 0,scene.vertical or 0
  end
  if n=='PHYSICS::ACTIVATE_PHYSICS' then fixture.carViolation=n;error(n) end
  if n=='ENTITY::SET_ENTITY_VELOCITY' then
   assert(s=='h,v3->' and scene.target and scene.target.q==p and not protected and not scene.seated and not scene.dead)
   if p==car then fixture.carViolation=n;error(n) end
   assert(p==passer and scene.loose);scene.kicks=(scene.kicks or 0)+1
   scene.launch={x=a,y=b,z=z};if scene.accept then scene.live=scene.launch end;return
  end
  if n=='ENTITY::APPLY_FORCE_TO_ENTITY' then
   assert(s=='h,i32,v3,v3,i32,b,b,b,b,b->' and a==1 and scene.target and scene.target.q==p)
   local ox,oy,oz,bone,localDir,scale,byMass,audio,timeScale=...
   assert(ox==0 and oy==0 and oz==0 and bone==0 and not localDir and scale and byMass and not audio and timeScale)
   if scene.refuse then error('unavailable') end
   assert(p~=passer or scene.loose,'unsafe impulse on upright pedestrian')
   scene.thrust={q=p,x=b,y=z,z=out};impacts+=1;return
  end
 end
 if n=='WEAPON::_IS_WEAPON_SELECTION_DISABLED_FOR_PED' then assert(s=='h,i32->b' and p==player and a==0);return k.forbidden or false end
 if n=='PAD::SET_CONTROL_VALUE_NEXT_FRAME' and a=='INPUT_OPEN_WHEEL_MENU' then
  assert(p==0 and b==1 and s=='i32,u32,f32->b' and (k.TAB or k.LB or k.MULTIPLY) and not k.forbidden and not k.phone and not render)
  fixture.menu=(fixture.menu or 0)+1;return true
 end
 if n=='ENTITY::IS_ENTITY_A_VEHICLE' then return p==car end
 if n=='ENTITY::IS_ENTITY_VISIBLE' then scene.read+=1;return not scene.hidden end
 if n=='ENTITY::GET_ENTITY_ALPHA' then return if scene.hidden then 0 else 255 end
 if n=='ENTITY::IS_ENTITY_ON_SCREEN' then return not scene.hidden end
 if n=='CAMERA::CREATE_CAMERA_WITH_PARAMS' then
  assert(p==0x019286A9 and s=='u32,v3,v3,f32,b,i32->i32');camTest.creates+=1;camTest.valid=true;return 44
 elseif n=='CAMERA::CREATE_CAMERA' then assert(p==0x397ED48C);camTest.valid=true;camTest.creates+=1;return 45
 elseif n=='CAMERA::RENDER_SCRIPT_CAMS' then assert(not a and b==0);if p then assert(camTest.active and camTest.valid);camTest.on+=1 end;render=p
 elseif n=='CAMERA::SET_CAM_COORD' then camTest.x,camTest.y,camTest.z=a,b,z
 elseif n=='CAMERA::SET_CAM_ROT' then
  assert(p==44 or p==45);camTest.pitch=a;camTest.yaw=z
  local rel=math.atan2(math.sin(z-h),math.cos(z-h));assert(math.abs(rel)<=math.pi/4+.00001)
  local arm=math.atan2(camTest.x-x,y-camTest.y)-h
  assert(math.abs(math.atan2(math.sin(arm),math.cos(arm)))<=math.pi/4+.00001)
 elseif n=='CAMERA::SET_CAM_FOV' then camTest.fov=a
 elseif n=='CAMERA::SET_CAM_ACTIVE' then camTest.active=a
 elseif n=='CAMERA::IS_CAM_ACTIVE' then return camTest.active
 elseif n=='CAMERA::IS_CAM_RENDERING' then return render and not camTest.other
 elseif n=='CAMERA::DOES_CAM_EXIST' then return camTest.valid
 elseif n=='CAMERA::DESTROY_CAM' then camTest.valid=false
 elseif n=='CAMERA::GET_FINAL_RENDERED_CAM_COORD' then if camTest.fail or camTest.other or not render then return x,y-.45,1.7 end;return camTest.x,camTest.y,camTest.z
 elseif n=='CAMERA::GET_FINAL_RENDERED_CAM_ROT' then return camTest.pitch or 0,0,camTest.readYaw or camTest.yaw or 0
 elseif n=='ANIMSCENE::_IS_CUTSCENE_PLAYING' then return camTest.cut
 elseif n=='GRAPHICS::GET_SCREEN_COORD_FROM_WORLD_COORD' then if (p-x)^2+(a-y)^2>100 then
   local q=camTest.yaw;local f=-(p-camTest.x)*math.sin(q)+(a-camTest.y)*math.cos(q)
   local lateral=(p-camTest.x)*math.cos(q)+(a-camTest.y)*math.sin(q)
   local rise=b-camTest.z;local depth=f*math.cos(camTest.pitch)+rise*math.sin(camTest.pitch)
   if depth<=0 then return false end
   local scale=.5/math.tan(math.rad(camTest.fov*.5))/depth
   buffer.writef32(z,0,.5+lateral*scale*9/16);buffer.writef32(out,0,.5-(rise*math.cos(camTest.pitch)-f*math.sin(camTest.pitch))*scale) else buffer.writef32(out,0,.8-b*.27) end;return true
 elseif n=='PAD::GET_CONTROL_NORMAL' then
  assert((p==2 or p==0) and s=='i32,u32->f32')
  if p==2 then
   fixture.groupReads=(fixture.groupReads or 0)+1
   if not render or k.phone or k.TAB or k.LB then fixture.invalidRead='group 2 outside look' end
   if k.noLook2 then error('unavailable') end
   return k['bound2_'..a] or 0
  end
  return k['raw_'..a] or 0
 elseif n=='PAD::GET_CONTROL_UNBOUND_NORMAL' then assert((p==2 or p==0) and s=='i32,u32->f32');if p==0 then return k['group0_'..a] or 0 end;return k[a] or 0
 elseif n=='CAMERA::_CAM_SET_GAMEPLAY_RELATIVE_HEADING_AND_PITCH' then error("gameplay camera write")
 elseif n=='CAMERA::IS_SCREEN_FADED_IN' then return not k.faded
 elseif n=='ENTITY::GET_ENTITY_FORWARD_VECTOR' then assert(p==weapon);return -math.sin(h),math.cos(h),0
 elseif n=='WEAPON::_GET_CURRENT_PED_WEAPON_GUID' then assert(p==player and buffer.len(a)==16);buffer.writei32(a,0,if k.nullUid then 0 elseif k.swap then 71 else 72);if k.changedTail then buffer.writei32(a,12,53) end;return not k.noGuid
 elseif n=='WEAPON::GET_AMMO_IN_CLIP_BY_INVENTORY_UID' then assert(p==player and buffer.readi32(b,0)==(if k.nullUid then 0 elseif k.swap then 71 else 72));buffer.writei32(a,0,(k.swap and fixture.secondary) or fixture.rounds or (k.empty and 0 or 6))
 elseif n=='WEAPON::SET_CURRENT_PED_WEAPON_BY_GUID' then
  assert(s=='h,buf,b,i32,b,b,i32->' and p==player and buffer.len(a)==16 and buffer.readi32(a,0)==72)
  assert(b and z==0 and not out and not select(1,...) and select(2,...)==4)
  assert(k.notReady and fixture.rounds>0 and not k.swap and not k.loading and not k.air and not k.shot and not k.TAB and not k.phone)
  fixture.redraw=(fixture.redraw or 0)+1
 elseif n=='WEAPON::MAKE_PED_RELOAD' then assert(s=='h->b' and p==player and not k.loading and not k.TAB and not k.phone);fixture.reloads+=1;return true
 elseif n=='WEAPON::_RELOAD_PED_WEAPON_BY_GUID' then
  assert(s=='h,buf->b' and p==player and buffer.len(a)==16 and buffer.readi32(a,0)==72 and not k.loading and not k.TAB and not k.phone and not k.swap)
  fixture.refills+=1;return true
 elseif n=='WEAPON::GET_CURRENT_PED_WEAPON' then
  assert(p==player and s=='h,buf,i32,b->b' and b==0 and z==false)
  if k.noSpec then return false end
  buffer.writeu32(a,0,k.spec or fixture.spec or 0x362C337E);return true
 elseif n=='PED::_SHOOT_TRIGGER_AT_COORDS' then
  assert(p==player and s=='h,v3,i32,f32,i32,f32->' and out==1 and select(1,...)==-1 and select(2,...)==0 and select(3,...)==-1)
  assert(k.LMB or k.RT);assert(k.RMB or k.LT);assert(not k.scoped and not k.shot and not k.loading and not k.unarmed and not k.air)
  fixture.direct+=1;fixture.target={a,b,z}
  if fixture.spend then
   assert(not k.TAB and not k.phone)
   if k.swap then assert(fixture.secondary and fixture.secondary>0);fixture.secondary-=1
   else assert(fixture.rounds>0);fixture.rounds-=1 end
   table.insert(fixture.timeline,t)
  end
 elseif n=='PAD::DISABLE_CONTROL_ACTION' and (a=='INPUT_LOOK_LR' or a=='INPUT_LOOK_UD') then assert(p==0 and b and not k.TAB and not k.LB and not k.phone);fixture.lookBlocks+=1
 elseif n=='PAD::DISABLE_CONTROL_ACTION' then assert(b==true and (string.find(a,'INPUT_MOVE') or a=='INPUT_SPRINT' or a=='INPUT_JUMP' or a=='INPUT_ATTACK'));blocked+=1
 elseif n=='PAD::IS_CONTROL_PRESSED' then return k[a] or false
 elseif n=='PAD::ENABLE_CONTROL_ACTION' then assert(s=='i32,u32->' and p==0);fixture.enabled[a]=true
 elseif n=='CAMERA::IS_AIM_CAM_ACTIVE' then return k.scoped or false
 elseif n=='WEAPON::IS_PED_ARMED' then assert(p==player and a==4);return not k.unarmed
 elseif n=='WEAPON::IS_PED_WEAPON_READY_TO_SHOOT' then assert(p==player);return not k.notReady
 elseif n=='ENTITY::IS_ENTITY_IN_AIR' then return k.air or false
 elseif n=='PAD::SET_CONTROL_VALUE_NEXT_FRAME' then
  assert(p==0 and a=='INPUT_ATTACK' and b==1 and s=='i32,u32,f32->b' and (k.LMB or k.RT) and not k.air and not k.loading and not k.shot and not k.TAB and k.scoped and not locked and render)
  fixture.fires+=1;return true
 elseif n=='PED::IS_PED_SHOOTING' then return k.shot or false
 elseif n=='PED::IS_PED_RELOADING' then return k.loading or false
 elseif n=='ENTITY::IS_ENTITY_ATTACHED' then return attached
 elseif n=='PED::SET_PED_MAX_MOVE_BLEND_RATIO' then locked=true
 elseif n=='PED::_CLEAR_PED_MAX_MOVE_BLEND_RATIO' then locked=false
 elseif n=='CAMERA::GET_GAMEPLAY_CAM_ROT' then
  fixture.lookReads+=1
  if s~='i32->v3' or p~=2 or not render or k.phone or k.TAB or k.LB then fixture.invalidRead=string.format('render %s s %s p %s phone %s tab %s LB %s',tostring(render),tostring(s),tostring(p),tostring(k.phone),tostring(k.TAB),tostring(k.LB)) end
  if k.mirror then return camTest.pitch or 0,0,camTest.yaw or 0 end
  if k.missingRot then error('unavailable') end
  return k.nativePitch or 0,0,k.nativeYaw or 0
 elseif n=='CAMERA::IS_GAMEPLAY_CAM_RENDERING' then return not render and not camTest.other
 elseif n=='CAMERA::GET_GAMEPLAY_CAM_RELATIVE_PITCH' then return pitch
 elseif n=='CAMERA::GET_GAMEPLAY_CAM_RELATIVE_HEADING' then return 0
 elseif n=='ENTITY::IS_ENTITY_A_PED' or n=='PED::IS_PED_HUMAN' then return p==passer
 elseif n=='ENTITY::IS_ENTITY_A_MISSION_ENTITY' then return protected
 elseif n=='PED::SET_PED_LEG_IK_MODE' then assert(p==player and (a==2 or a==1) and s=='h,i32->');fixture.ik=a
 elseif n=='ENTITY::SET_ENTITY_VELOCITY' then
  if p==player then
   assert(not attached and s=='h,v3->' and z==(fixture.vz or 0) and a*a+b*b<=49)
   fixture.vx,fixture.vy=a,b;fixture.motion+=1
  else assert(p==passer and b>0);impacts+=1 end
 elseif n=='PED::GET_PED_BONE_COORDS' then
  assert(p==player and s=='h,i32,v3->v3' and (a==9 or a==10))
  fixture.readBasis=(fixture.readBasis or 0)+1
  local ix,iy,iz=mockBone(a)
  if fixture.brokenAxis then return ix,iy,iz end
  -- Deliberately different, non-axis-aligned bones relative to the wheel.
  if a==9 then return ix+out,iy+b,iz+z end
  return ix+z,iy-b,iz+out
 elseif n=='ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME' then return a
 elseif n=='ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE' then return mockBone(a)
 elseif n=='ENTITY::GET_OFFSET_FROM_ENTITY_GIVEN_WORLD_COORDS' then return a,b,z
 elseif n=='ENTITY::DOES_ENTITY_EXIST' then return not (scene.gone and p==car)
 elseif n=='STREAMING::IS_MODEL_VALID' then return valid and p~=fixture.missing
 elseif n=='STREAMING::REQUEST_MODEL' then fixture.requested=p
 elseif n=='STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED' then fixture.released=p
 elseif n=='STREAMING::HAS_MODEL_LOADED' then return available
 elseif n=='MISC::GET_GAME_TIMER' then return t
 elseif n=='PLAYER::PLAYER_PED_ID' then return player
 elseif n=='ENTITY::IS_ENTITY_IN_WATER' then return water
 elseif n=='ENTITY::GET_ENTITY_VELOCITY' then return fixture.vx,fixture.vy,fixture.vz or 0
 elseif n=='ENTITY::GET_ENTITY_HEADING' then return h
 elseif n=='ENTITY::SET_ENTITY_HEADING' then assert(p==77);h=a
 elseif n=='ENTITY::GET_ENTITY_COORDS' then if p==player and attached and fixture.dx then return x+fixture.dx,y,1 end;if p==player and not attached and fixture.px then return fixture.px+(fixture.dx or 0),fixture.py,fixture.height or 1 end;return x,y,if p==player then 1 else 0
 elseif n=='ENTITY::SET_ENTITY_COORDS_NO_OFFSET' then if p==player then assert(not attached and not render and out and select(1,...) and not select(2,...) and z==(fixture.height or 1));fixture.px,fixture.py=a,b;fixture.writes+=1 else assert(p==77);if not fixture.freezeWheel then x,y=a,b;fixture.placedZ=z end;c+=1 end
 elseif n=='ENTITY::ATTACH_ENTITY_TO_ENTITY' then assert(p==player and a==77 and b==-1);attached=true
  fixture.ox=z;fixture.oy=out;fixture.z=select(1,...);fixture.count=(fixture.count or 0)+1
 elseif n=='ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY' then if p==player then return attached end;return p==gear and a==player and scene.gear==true
 elseif n=='ENTITY::GET_ENTITY_MODEL' then return if scene.reuse and p==car then '0x000000000000002B' else '0x000000000000002A'
 elseif n=='ENTITY::DETACH_ENTITY' then assert(p==player);fixture.detaches+=1;attached=false;fixture.px,fixture.py=x,y;fixture.vx,fixture.vy=0,0
 elseif n=='MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD' then
  if fixture.map then
   local g,d=fixture.map(a)
   if not g or g>b+.001 then return false end
   buffer.writef32(z,0,g);local scale=1/math.sqrt(d*d+1)
   buffer.writef32(out,4,-d*scale);buffer.writef32(out,8,fixture.facet or scale);return true
  end
  if fixture.floorTests then fixture.floorTests+=1;if fixture.floorTests==fixture.hole then return false end end
  return true
 elseif n=='SHAPETEST::START_SHAPE_TEST_LOS_PROBE' then return 1
 elseif n=='WEAPON::GET_CURRENT_PED_WEAPON_ENTITY_INDEX' then return if scene.armed then weapon else string.rep(string.char(0),16)
 elseif n=='SHAPETEST::START_SHAPE_TEST_CAPSULE' then
  local _,radius,mask,ignore,options=...
  if radius==.24 then
   assert(mask==31 and ignore==player and options==7 and s=='v3,v3,f32,i32,h,i32->i32')
   if fixture.lookMode=='fault' then error('optional test') end
   if fixture.lookMode=='invalid' then return 0 end
   fixture.futureHit=fixture.stopY and fixture.stopY>=a and fixture.stopY<=out and {p,fixture.stopY}
   return 10
  end
  if mask==2 then
   assert(ignore==player and options==7 and radius==.39 and s=='v3,v3,f32,i32,h,i32->i32')
   scene.trafficEnd=out;scene.backupProbes=(scene.backupProbes or 0)+1
   return if scene.noTraffic then -1 else 9
  end
  assert(s=='v3,v3,f32,i32,h,i32->i32' and radius==.32 and mask==31 and (ignore==player or ignore==weapon or ignore==gear) and options==7)
  if ignore==player and b<1 then scene.mixedEnd=math.max(a,out) end
  if fixture.map then
   -- Distance to the slope along the actual pitched capsule; preserve launch
   -- coordinates until the next tick rather than synthesizing a hit at receipt.
   local endZ=select(1,...);local key=if b-(fixture.placedZ or 0)<.99 then 2 else 3
   if fixture.wall and key==3 then return key end
   if math.abs(b-endZ)>.01 then fixture.tilted=true end
   for j=0,32 do
    local yy=a+(out-a)*j/32;local g,d=fixture.map(yy)
    if g and b+(endZ-b)*j/32<=g+radius*math.sqrt(1+d*d) then
     fixture.ticket=(fixture.ticket or 40)+1;fixture.results[fixture.ticket]={p,yy,g,d};return fixture.ticket
    end
   end
   return key
  end
  if ignore==weapon then return 4 end
  if ignore==gear then return if b<1 then 5 else 6 end
  if b>1 then scene.front=math.min(math.sqrt((p-x)^2+(a-y)^2),math.sqrt((z-x)^2+(out-y)^2))-radius end
  if scene.noProbe then return 0 end
  if fixture.lookMode=='wall' then fixture.wallEnd=out end
  return if b<1 then 2 else 3
 elseif n=='SHAPETEST::GET_SHAPE_TEST_RESULT' then
  if p==10 then
   local m=fixture.lookMode
   if m=='pending' then return 1 end
   if fixture.futureHit then
    buffer.writei32(a,0,1);buffer.writef32(b,0,fixture.futureHit[1]+(if m=='edge' then .7 else 0));buffer.writef32(b,4,fixture.futureHit[2])
    if m=='ped' or m=='marked' then buffer.writestring(out,0,passer)
    elseif m=='flow' or m=='faster' or m=='park' then buffer.writestring(out,0,car) end
    if m=='bank' then buffer.writef32(z,8,.95) else buffer.writef32(z,4,-1) end
   end
  elseif p==9 then
   if scene.trafficWait then return 1 end
   if scene.backupHit and (not scene.bounded or scene.target.y<=scene.trafficEnd+.39) then
    buffer.writei32(a,0,1);buffer.writestring(out,0,car)
    buffer.writef32(b,0,scene.target.x);buffer.writef32(b,4,scene.target.y);buffer.writef32(b,8,.79)
   end
  elseif p==1 then
   if camTest.near then buffer.writei32(a,0,1);buffer.writef32(b,0,x);buffer.writef32(b,4,y-(camTest.depth or .6)) end
  else
   if scene.pending and p==3 then return 1 end
   if scene.bad then return 0 end
   if fixture.touch and wall and fixture.touch.first then
    buffer.writei32(a,0,1);buffer.writef32(z,4,-1)
   elseif fixture.touch then
    fixture.touch.first=true
    local e=fixture.touch
    buffer.writei32(a,0,1);buffer.writef32(b,0,x);buffer.writef32(b,4,y+.8);buffer.writef32(b,8,e.z);buffer.writef32(z,8,e.nz)
   elseif fixture.lookMode=='wall' and fixture.stopY and fixture.wallEnd and fixture.stopY<=fixture.wallEnd+.32 then
    buffer.writei32(a,0,1);buffer.writef32(b,0,x);buffer.writef32(b,4,fixture.stopY);buffer.writef32(b,8,.85);buffer.writef32(z,4,-1)
   elseif fixture.ambiguous and not (wall and p==3) then
    buffer.writei32(a,0,1);buffer.writef32(b,0,x);buffer.writef32(b,4,y+.42);buffer.writef32(b,8,.45);buffer.writef32(z,8,.99)
   elseif fixture.downward and p~=4 and p~=6 then
    buffer.writei32(a,0,1);buffer.writef32(b,0,x);buffer.writef32(b,4,y+.7);buffer.writef32(b,8,(fixture.placedZ or 0)+.71);buffer.writef32(z,8,-.96)
   elseif fixture.results and fixture.results[p] then
    local e=fixture.results[p];fixture.results[p]=nil;fixture.banks+=1
    buffer.writei32(a,0,1);buffer.writef32(b,0,e[1]);buffer.writef32(b,4,e[2]);buffer.writef32(b,8,e[3]+(fixture.offFace or 0));local f=1/math.sqrt(1+e[4]^2)
    if not fixture.stone then buffer.writef32(z,4,-e[4]*f);buffer.writef32(z,8,f) end
   elseif scene.target and not scene.noEcho and (p==2 or p==3 and scene.both) and (not scene.bounded or scene.target.y<=scene.mixedEnd+.32) then
    local e=scene.target
    buffer.writei32(a,0,1);buffer.writestring(out,0,e.q)
    buffer.writef32(b,0,scene.hitX or e.x);buffer.writef32(b,4,scene.hitY or e.y);buffer.writef32(b,8,scene.hitZ or (if p==2 then .58 else 1.17))
   elseif scene.otherCar and p==3 then buffer.writei32(a,0,1);buffer.writestring(out,0,car)
   elseif scene.gear and p==3 then buffer.writei32(a,0,1);buffer.writestring(out,0,gear)
   elseif (scene.real and p==3) or (scene.obscured and p==6) then buffer.writei32(a,0,1);buffer.writestring(out,0,crate)
   elseif scene.hitRider and p==4 then
    buffer.writei32(a,0,1);buffer.writestring(out,0,player);buffer.writef32(b,0,x+.21);buffer.writef32(b,4,y+.06);buffer.writef32(b,8,1.17)
   elseif scene.armed and not scene.cleanUpper and p==3 then buffer.writei32(a,0,1);buffer.writestring(out,0,weapon)
   elseif scene.crate and p==4 then buffer.writei32(a,0,1);buffer.writestring(out,0,crate)
   elseif wall or (npc and p==3) or (scene.car and p==2) then
    buffer.writei32(a,0,1)
    if npc then buffer.writestring(out,0,passer) elseif scene.car then buffer.writestring(out,0,car) end
   end
  end
  return 2 end
 return false end}}
"""
tests="""
do
 local prev=vise.gameui.notice
 vise.gameui.notice=function(kind,title,body) fixture.title=title;fixture.msg=body;fixture.kind=kind end
 tell('Garage');assert(fixture.title=='ViceGlide' and fixture.msg=='Garage' and fixture.kind=='tip')
 vise.gameui.notice=prev
 assert(fleet[1].id=='mr01' and fleet[1].asset=='v3_mr01' and #fleet==12)
 print('PASS 0912 ViceGlide notices, stable model IDs')
end
local function go(keys,n)
 k=keys;for i=1,n do
  local delta=fixture.dt or 50
  if fixture.px and not attached and not fixture.stuck then
   fixture.px+=fixture.vx*(delta/1000);fixture.py+=fixture.vy*(delta/1000)
  end
  t+=delta;tick()
 end
end
valid=false;go({NUMPAD5=true},1);assert(not rider);valid=true
go({K=true,I=true},2);assert(not rider)
go({NUMPAD5=true},3);assert(ready and attached)
go({I=true},5);assert(y==0)
go({},40);assert(not ride.noPose and ride.clip=='support' and ride.checked and #fixture.plays==1)
assert(ride.camGood and ride.cam==44 and camTest.on==1 and math.abs(camTest.y+3.65)<.01 and math.abs(camTest.z-1.3815)<.01)
local function projected(alt) return .5-.5*math.tan(math.atan2(alt-camTest.z,-camTest.y)-camTest.pitch)/math.tan(math.rad(camTest.fov*.5)) end
assert(projected(0)<.86 and projected(2.05)>.1)
render=false;camTest.active=false;go({},3);assert(ride.camGood and render and camTest.on==2 and camTest.creates==1)
camTest.cut=true;go({},2);assert(not render and not camTest.valid);camTest.cut=false;go({},3);assert(ride.camGood)
camTest.depth=2.3;camTest.near=true;go({},2);local short=ride.dist;assert(math.abs(short-2.12)<.001 and render)
for i=1,12 do camTest.near=(i%2==0);go({},1);assert(math.abs(ride.dist-short)<.00001 and render) end
camTest.near=false;camTest.depth=nil;go({},18);assert(ride.dist==3.65 and ride.camGood)
print('PASS rear camera does not pump when edge probe flickers, restores full framing')
camTest.near=true;go({},3);assert(render and camTest.valid and ride.dist<.5 and camTest.z>1.92)
camTest.near=false;go({},18);assert(ride.camGood and ride.dist==3.65)
camTest.other=true;go({},3);assert(not ride.cam and render);camTest.other=false;render=false;go({},3);assert(ride.camGood)
camTest.fail=true;go({},15);assert(ride.cam==45 and not ride.camGood);go({},20);assert(ride.camFail and not render and attached and not camTest.valid)
camTest.fail=false;go({NUMPAD0=true},1);go({},3);assert(ride.camGood and ride.cam==44);print('PASS rear framing, takeover, cutscene, wall, other cam, wrong rendered pose, retry')
assert(ride.clip=='support')
go({NUMPAD8=true},5);assert(ride.push>0 and ride.push<.24 and (ride.clip=='stroke' or ride.clip=='lift'))
go({NUMPAD8=true},75);assert(ride.clip=='glide' and ride.checked and table.concat(fixture.plays,',')=='support,stroke,lift,raise,edge,over,seat,glide');print('PASS named clips, kick on movement, no frame-by-frame restart');assert(y>10 and math.abs(speed-25/3.6)<.001)
local function endpoint(name,z,x)
 assert(ride and ride.clip==name and not ride.blend and not ride.noPose and not ride.warned)
 assert(math.abs(ride.height-z)<.00001 and math.abs(fixture.z-z)<.00001 and math.abs(fixture.ox-x)<.00001 and fixture.oy==-.036)
end
endpoint('glide',1.129,.005)
local still=fixture.count;go({NUMPAD8=true},40);assert(still==fixture.count)
go({NUMPAD2=true},46);endpoint('support',.985,-.006)
assert(table.concat(fixture.plays,',')=='support,stroke,lift,raise,edge,over,seat,glide,out,clear,drop,land,support')
print('PASS exact outgoing + landing sequence; no steady re-attach')
local function frame(keys,ms) k=keys;t+=ms;tick() end
local acc,brake={NUMPAD8=true},{NUMPAD2=true}
for _,ms in ipairs({12,16,24,33,50,78}) do
 local prev=fixture.z
 for j=1,math.ceil(2100/ms) do frame(acc,ms);assert(fixture.z>=prev and fixture.z<1.130);prev=fixture.z end
 endpoint('glide',1.129,.005)
 for j=1,math.ceil(2600/ms) do frame(brake,ms);assert(fixture.z<=prev and fixture.z>.984);prev=fixture.z end
 endpoint('support',.985,-.006)
end
print('PASS measured 070 offsets, six cadences, no floating after stops or height drift')
for j=1,18 do
 go(acc,j);go(brake,j+1);go(acc,3);go(brake,32);endpoint('support',.985,-.006)
end
print('PASS brake mid-push, restart during return, restore both feet')
go(acc,72);endpoint('glide',1.129,.005)
local old=c;tick();assert(old==c)
go({NUMPAD4=true},5);assert(x<0 and h>0)
go({NUMPAD6=true},6);assert(h<0)
assert(render and locked and blocked>0);local firstCam=camTest.creates;go({NUMPAD0=true},1);assert(render);go({},12);assert(ride.zoom>.95 and render);go({NUMPAD0=true},1);assert(render and not ride.closeView and camTest.creates==firstCam);print('PASS camera toggle retains both stops, signed 16B handle')
npc=true;old=c;go({NUMPAD8=true},5);assert(ride.safety and speed==0 and c==old and ride.contact.kind=='pieton')
scene.hidden=true;go({NUMPAD8=true},12);assert(not ride.contact and scene.read==2 and c==old);scene.hidden=false
npc=false;go({NUMPAD8=true},5);assert(c==old and speed==0);go({},6);go({NUMPAD8=true},15);assert(c>old)
scene.car=true;old=c;go({NUMPAD8=true},2);assert(ride.contact.kind=='vehicule' and ride.safety and c==old and speed==0)
scene.car=false;scene.gone=true;go({},11);assert(not ride.contact and scene.read==3);scene.gone=false
protected=true;npc=true;for j=1,12 do go(acc,1);assert(c==old);if ride.safety then break end end;assert(ride.safety and speed==0 and c==old);npc=false;protected=false;go({},6)
wall=true;go({NUMPAD8=true},9);assert(c==old and attached and speed==0);wall=false;go({},6)
scene.pending=true;go({NUMPAD8=true},4);assert(old==c);scene.pending=false;go({NUMPAD8=true},1);assert(c==old);go({},7)
scene.bad=true;go({NUMPAD8=true},5);assert(old==c and speed==0);scene.bad=false;go({},7)
scene.noProbe=true;go({NUMPAD8=true},6);assert(old==c and speed==0);scene.noProbe=false;go({},6)
go({NUMPAD8=true},20);assert(c>old and speed>0 and attached and scene.writes==0 and impacts==0)
print('PASS upper pedestrian / lower car, protected ped, wall, pending, invalid, retry, no foreign writes')
go({NUMPAD2=true},40);assert(speed==0 and ride.clip=='support')
go({NUMPAD5=true},1);assert(not render and not locked);assert(not attached and not rider and not fixture.clip and not fixture.owned)
go({},1);go({NUMPAD5=true},3);water=true;go({},1);assert(not attached and not rider and not fixture.clip and not fixture.owned)
water=false;available=false;old=c;go({NUMPAD5=true},1);go({},260);assert(c==old and not rider)
refuse=true;available=true;busy=3;count=0;go({NUMPAD5=true},1);go({},85);assert(not attached and count==4 and not fixture.owned and not locked and not rider);go({NUMPAD8=true},20);assert(speed==0);print('PASS missing dictionary: no movement')
busy=0;refuse=false;fixture.delay=200;go({NUMPAD5=true},5);go({},2);assert(fixture.owned and not fixture.clip);go({NUMPAD5=true},1);assert(not fixture.owned and not rider)
fixture.delay=0;fixture.deny=true;go({},1);go({NUMPAD5=true},5);go({},8);assert(not rider and not fixture.owned and not locked and not attached)
fixture.deny=false;fixture.ignored=true;fixture.plays={};go({NUMPAD5=true},3);go({},130);assert(#fixture.plays==1 and not rider and not fixture.clip and not fixture.owned)
fixture.ignored=false;fixture.twisted='support';fixture.plays={};go({NUMPAD5=true,NUMPAD8=true},3);assert(ride and not ride.checked and speed==0 and ride.travel==0);old=c;go(acc,35);assert(not rider and not locked and not attached and not render and not fixture.clip and not fixture.owned and #fixture.plays==1 and c==old)
print('PASS real 073 support coordinates: dismount before propulsion even with accelerator down')
fixture.twisted='glide';go({NUMPAD5=true},3);go({},30);assert(ride.checked);go(acc,45);assert(c>old and not rider and not attached and not render and not locked and not fixture.clip and not fixture.owned and speed==0)
old=c;go(acc,20);assert(c==old);fixture.twisted=nil
print('PASS real 073 glide coordinates: dismount and stop, no auto-remount')
fixture.ignored=false;fixture.offset=-.055;go({NUMPAD5=true},3);go({},35);assert(ride.trimmed.support and math.abs(ride.height-1.040)<.001)
fixture.glideOffset=.023;go(acc,55);endpoint('glide',1.106,.005);go(brake,65);endpoint('support',1.040,-.006)
print('PASS independent learned height corrections on transition back to rest')
fixture.offset=0;go(acc,6);assert(ride.blend);unload('reload');assert(not fixture.clip and not fixture.owned)
print('PASS delayed mount, refusal, invalid pose abort, trim only on matching shape, scoped cleanup')
fixture.addon=true;fixture.offset=0;fixture.glideOffset=0;go({},3);local old=c
for _,bad in ipairs({'T','cross','twist','feet'}) do
 quarantine=false;fixture.bad=bad;fixture.twisted=if bad=='feet' then 'support' else nil
 go({NUMPAD5=true,NUMPAD8=true},2);assert(ride.travel==0);old=c;go(acc,25);assert(c==old and not rider and not attached and not fixture.owned and quarantine and fixture.dict==FIT and not render)
 fixture.twisted=nil;go({NUMPAD5=true},2);go({},24);assert(ride.checked and fixture.dict==BASE);go({NUMPAD5=true},1);go({},2)
 print('PASS 079 rejects '..bad..' before propulsion; next mount 071')
end
quarantine=false;fixture.bad=nil;go({NUMPAD5=true,NUMPAD2=true},1);go({},25);assert(ride.checked and fixture.dict==BASE);go({NUMPAD5=true},1);go({},3)
print('PASS manual fallback held at toggle')
fixture.bad='T';go({NUMPAD5=true},1);go({},9);assert(ride.firstHands==false);fixture.bad=nil;go({},5);assert(ride.firstHands and not ride.checked);go({},6);assert(ride.checked and ride.validated);go({NUMPAD5=true},1);go({},3)
print('PASS one transient T-pose requires two fresh good pairs')
fixture.plays={};go({NUMPAD5=true,NUMPAD8=true},1);old=c;go(acc,9);assert(ride and ride.firstHands and not ride.checked and c==old and speed==0);go(acc,72);assert(ride.validated and ride.checked and ride.clip=='glide' and c>old and speed==25/3.6 and fixture.dict==FIT)
go(brake,64);assert(ride.checked and ride.clip=='support' and speed==0)
assert(table.concat(fixture.plays,',')=='support,stroke,lift,raise,edge,over,seat,glide,out,clear,drop,land,support')
print('PASS 079 double-check, full push and brake cycle')
go(acc,56);assert(ride.checked);fixture.bad='twist';go(acc,70);assert(not rider and quarantine and not fixture.owned and not attached and speed==0)
print('PASS asymmetric wrists in glide stop ride')
quarantine=false;fixture.bad=nil;go({NUMPAD5=true},1);go({},18);assert(ride.checked);unload('reload');assert(not fixture.owned and not fixture.clip)
print('PASS reload releases only 079')

local function mounted()
 go({},2);go({NUMPAD5=true},1);go({},18);assert(ride.checked and ride.validated and render and attached and fixture.owned)
end
local function leave()
 go({NUMPAD5=true},1);go({},2);assert(not rider and not attached and not fixture.owned and not fixture.alt and not fixture.bal and not fixture.batch and not render and not locked)
end
-- 095: instrument the shipped HUD rather than substitute the commanded speed.
do
 local function display(tag)
  fixture.capture={};hud();assert(not (ride and ride.dialFault),'dial exception')
  local result={}
  for _,row in ipairs(fixture.capture) do
   if tag then print('SCREEN '..tag..'|'..table.concat(row,'|')) end
   if row[1]=='text' then result[row[4]]=true end
  end
  fixture.capture=nil;return result
 end
 assert(not next(display()));mounted();assert(ride.canPick and ride.showMeter)
 assert(display()['0'] and display()['MAX  25']);print('PASS HUD only while riding, zero at rest')
 go({NUMPAD1=true},2);assert(ride.choice==#fleet and display()['108'] and display()[fleet[ride.choice].preview])
 go({NUMPAD8=true},2);assert(not ride.choice and ride.index==1);leave()
 mounted();go({NUMPAD3=true},18);assert(ride.choice==2)
 go({},36);assert(ride and ride.checked and ride.index==2 and ride.profile.id=='v8s' and fixture.stored=='v8s' and model=='v3_mr_v8s' and prop.model==model)
 assert(fixture.saves==1);leave();assert(preference()==2)
 mounted();assert(ride.index==2 and fixture.saves==1)
 go({LS=true,DPAD_RIGHT=true},1);go({},42);assert(ride.index==3 and fixture.stored=='v9')
 go({LS=true,LB=true,DPAD_RIGHT=true},1);assert(not ride.choice and not next(display()));go({},17)
 go({phone=true,NUMPAD1=true},3);assert(not ride.choice and not next(display()));go({},20)
 go({RMB=true,NUMPAD3=true},3);assert(not ride.choice);go({},15);leave()
 print('PASS garage wrap, cancellation, cached hash, saved choice, controller, phone, Taxi and aim')
 mounted();fixture.missing='v3_mr_aero';go({NUMPAD3=true},1);go({},36);assert(ride.index==3 and not ride.choice and not ride.pending and fixture.stored=='v9');fixture.missing=nil
 available=false;go({NUMPAD3=true},1);go({},26);assert(ride.pending=='v3_mr_aero' and display()['CHARGEMENT'])
 go({},110);assert(ride.index==3 and not ride.pending and fixture.released=='v3_mr_aero');available=true;leave()
 fixture.missing='v3_mr_v9';mounted();assert(ride.index==1 and fixture.stored=='mr01');leave();fixture.missing=nil
 fixture.stored='bogus';assert(preference()==1);fixture.stored='mr01'
 print('PASS VFS missing, timeout, cancellation and safe fallback')
 local vmax={25,35,45,55,60,70,90,107,50,58,89,108};assert(#fleet==#vmax)
 for i,f in ipairs(fleet) do
  for _,delta in ipairs({10,16,33,50,80}) do
   selected=i;mounted();fixture.dt=delta;assert(ride.index==i and f.limit==vmax[i] and model==f.asset)
   go({NUMPAD8=true},math.ceil(12500/delta))
   assert(ride and ride.checked and ride.kmh==f.limit and speed==f.limit/3.6 and ride.peak==f.limit,'cruise '..f.id..' '..delta..' '..tostring(ride and ride.kmh)..' '..tostring(speed*3.6))
   local oldx,oldy,trip=x,y,ride.trip
   local steps=math.ceil(1200/delta);go({W=true,NUMPAD3=true},steps)
   local dist=math.sqrt((x-oldx)^2+(y-oldy)^2)
   local kmh=dist*3600/(delta*steps)
   assert(math.abs(kmh-vmax[i])<.0001 and math.abs(ride.trip-trip-dist)<.001 and not ride.choice)
   assert(display()[tostring(f.limit)] and display()['MAX  '..f.limit])
   if delta==33 then print(string.format('MEASURE %s %.4f km/h, %d km/h displayed, %.2f m',f.id,kmh,ride.kmh,ride.trip)) end
   local h0=ride.h;go({Q=true,W=true},6);assert(ride.h>h0 and speed>0);go({D=true,W=true},12);assert(ride.h<h0)
   go({S=true},math.ceil(8000/delta));assert(speed==0 and ride.kmh==0 and ride.peak==f.limit and ride.clip=='support')
   fixture.dt=nil;leave();print('PASS measured cap, HUD, distance, turn, brake',f.id,delta)
  end
 end
 -- Clearance, readback, reticle, and degraded timing on the fastest model.
 local function fast()
  selected=#fleet;mounted();go({Z=true},220);assert(ride.kmh==108 and ride.trip>100)
 end
 local saveAdv=h;h=0
 for _,dt in ipairs({16,33,50,80}) do
  fast();fixture.dt=dt;fixture.stopY=y+45;fixture.lookMode='wall';local last=speed;local brakeSteps=0
  for j=1,math.ceil(5500/dt) do
   go({Z=true},1);assert(ride and y<fixture.stopY-.50,'wall at '..dt)
   if ride.safety then break end
   assert(last-speed<=21*dt/1000+.001,'jerk '..dt)
   if speed<last-.01 then brakeSteps+=1 end
   last=speed
  end
  assert(ride.safety and speed==0 and last<9 and brakeSteps>=9,'late '..dt..' last='..last..' decel='..brakeSteps..' gap='..(fixture.stopY-y))
  fixture.stopY=nil;fixture.wallEnd=nil;fixture.lookMode=nil;fixture.dt=nil;leave();print('PASS 0910 progressive wall braking',dt,last,brakeSteps)
 end
 for _,why in ipairs({'bank','ped','edge','invalid','pending','fault','reopen'}) do
  fast();local saved=y;fixture.dt=33;fixture.stopY=y+27;fixture.lookMode=why
  go({Z=true},7);assert(y>saved and not ride.safety)
  if why=='reopen' then
   assert(speed<29);fixture.stopY=nil;go({Z=true},45);assert(speed==30 and not ride.safety)
  else assert(speed==30,why) end
  assert((not not ride.warningOff)==(why=='fault'))
  fixture.stopY=nil;fixture.lookMode=nil;fixture.dt=nil;leave();print('PASS 0910 no advisory lock',why)
 end
 for _,dt in ipairs({16,33,50,80}) do
  for _,mode in ipairs({'marked','park','flow','faster'}) do
   fast();fixture.dt=dt;fixture.lookMode=mode;fixture.stopY=y+24;local i=impacts;local v=speed
   protected=mode=='marked';scene.flow=if mode=='flow' then -5 elseif mode=='faster' then 34 else 0
   local slowed=0
   for j=1,math.ceil(450/dt) do
    go({Z=true},1);assert(not ride.safety and not ride.warningOff and impacts==i and speed>=v-21*dt/1000-.001 and speed>3)
    if speed<v-.01 then slowed+=1 end;v=speed
   end
   assert(if mode=='faster' then speed==30 else slowed>=2 and speed<29)
   fixture.lookMode=nil;fixture.stopY=nil;protected=false;scene.flow=nil;fixture.dt=nil;leave();print('PASS 0911 long sweep',dt,mode)
  end
 end
 h=saveAdv
 fast()
 for n=1,360 do
  fixture.dt=({8,13,16,75,8,50,33,12,10,20,65})[n%11+1]
  go({Z=true},1);assert(ride and ride.kmh==108 and ride.peak==108,'variable dt '..n..' '..tostring(ride and ride.kmh))
 end
 local prev=ride.trip;fixture.dt=0;go({NUMPAD1=true},28);assert(ride.trip==prev and not ride.choice)
 fixture.dt=50;local ox,oy=x,y;scene.pending=true;go({Z=true},4);assert(x==ox and y==oy and ride.kmh==0)
 scene.pending=false;go({Z=true},2);assert(speed==0 and ride.safety and x==ox and y==oy)
 assert(display()['OBSTACLE']);go({},9);assert(not ride.safety);leave();fixture.dt=nil
 print('PASS variable FPS, frozen time, late capsule, no distance debt')
 fast();fixture.dt=80;fixture.floorTests=0;fixture.hole=4;ox,oy=x,y;go({Z=true},1)
 assert(ride.safety and ride.kmh==0 and x==ox and y==oy and fixture.floorTests==4)
 fixture.floorTests,fixture.hole,fixture.dt=nil,nil,nil;leave()
 print('PASS intermediate road failure at 108 km/h rejects entire step')
 fast();ox,oy=x,y;fixture.dt=201;go({Z=true},1);assert(ride.kmh==0 and x==ox and y==oy and ride.safety)
 fixture.dt=nil;leave();print('PASS frame hitch invalidates the sweep and speed sample')
 fast();scene.armed=true;go({Z=true,RMB=true,scoped=true},12);assert(ride.gun and display()['108'] and ride.marker and fixture.dot)
 scene.car=true;go({Z=true,RMB=true,scoped=true},2);assert(ride.safety and ride.kmh==0 and speed==0);scene.car=nil;scene.armed=nil;leave()
 print('PASS max speed + weapon + car: overlay, reticle, stop')
 fast();scene.noProbe=true;ox,oy=x,y;go({Z=true},1);assert(ride.safety and ride.kmh==0 and x==ox and y==oy);scene.noProbe=nil;leave()
 print('PASS no capsule handle at 108 km/h: stopped before travel')
 fast();wall=true;ox,oy=x,y;go({Z=true},5);assert(ride.safety and speed==0 and x==ox and y==oy);wall=false;leave()
 print('PASS wall at 108 km/h and held throttle')
 selected=6;mounted()
 for _,res in ipairs({{640,480},{1280,720},{1920,1080},{3440,1440},{3840,2160}}) do
  fixture.width,fixture.heightPx=res[1],res[2];assert(display()['KingTone  S22 Pro+'])
 end
 fixture.width,fixture.heightPx=nil,nil
 local before=fixture.saves;go({NUMPAD1=true},1);go({NUMPAD1=true},4);go({},1);go({NUMPAD3=true},1);assert(not ride.choice and fixture.saves==before)
 go({},1);go({NUMPAD1=true},1);available=false;go({},28);assert(ride.pending);unload('reload');assert(not rider and not attached and not next(display()))
 available=true;fixture.writeError=true;selected=1;mounted();assert(fixture.stored=='s22' and ride.index==1);leave();fixture.writeError=nil
 print('PASS HUD viewport scaling, cycle back, unload while waiting, storage failure')
 selected=#fleet;mounted();go({DECIMAL=true},5);assert(ride.city and display()['VILLE  25'])
 go({Z=true},220);go({DECIMAL=true,Z=true},6);assert(ride.city and speed==25/3.6 and ride.kmh==25)
 go({S=true},65);go({},15);go({LS=true,LB=true,DPAD_DOWN=true},3);assert(ride.city);go({},50);assert(ride.canPick)
 go({LS=true,DPAD_DOWN=true},2);assert(not ride.city and display()['MAX  108']);go({Z=true},180);assert(ride.kmh==108);leave()
 print('PASS optional stationary city limiter, held keys, no Taxi overlap and original ceiling restored')
 selected=#fleet;mounted();local modern=vise.ui.draw_text_px;local calls={}
 vise.ui.draw_text_px=function()return false end
 vise.ui.draw_text=function(a,b,msg,r,g,blue,alpha)assert(r<=1 and alpha<=1);calls[msg]=true end
 go({Z=true},195);hud();fixture.capture={};hud();assert(ride.basic and calls['InMotive  P6 piste'] and calls['KM/H'] and calls['MAX 108'] and calls['PIC 108'] and #fixture.capture==4+#segments[2]+#segments[1]+#segments[9],'segments '..#fixture.capture)
 fixture.capture=nil;vise.ui.draw_text_px=nil;go({S=true},100);go({},25);go({NUMPAD1=true},1);hud();assert(calls['Choix'] and calls['BeGlide  XR30']);leave()
 vise.ui.draw_text_px=modern;vise.ui.draw_text=nil;print('PASS primitive speedometer when the bridge rejects or lacks sized fonts')
 selected=2;mounted();go({NUMPAD1=true},1);go({NUMPAD1=true,NUMPAD3=true},26);assert(not ride.choice and ride.index==2)
 go({},2);go({LS=true,DPAD_RIGHT=true,DPAD_DOWN=true},25);assert(not ride.choice and not ride.city);leave()
 print('PASS reject ambiguous garage shortcuts')
 selected=#fleet;mounted();go({Z=true},220);local savedX=x;local savedY=y;local writes=c
 x+=7;go({Z=true},2);assert(not ride and not rider and not attached and x==savedX+7 and y==savedY and c==writes)
 print('PASS no pullback or odometer spike on external displacement')
 selected=2;mounted();fixture.freezeWheel=true;go({Z=true},11);assert(ride.kmh==0 and ride.trip==0 and speed>0)
 go({Z=true},20);assert(not ride and not rider and not attached);fixture.freezeWheel=false
 print('PASS ignored motion reads zero, cannot accumulate a delayed jump')
 selected=6;mounted();local orig=vise.ui.draw_text_px;vise.ui.draw_text_px=function()error('forced HUD outage')end
 hud();assert(ride.dialFault);go({Z=true},185);assert(ride.kmh==70 and ride.checked);leave();vise.ui.draw_text_px=orig
 print('PASS drawing error does not interrupt the ride or persist on next mount')
 selected=3;mounted();assert(not ride.dialFault and display()['MAX  45']);go({NUMPAD3=true},1);available=false;go({},28)
 assert(ride.pending);go({Z=true},2);assert(not ride.choice and not ride.pending and fixture.released=='v3_mr_aero' and ride.index==3);available=true;leave()
 print('PASS rolling during load releases only the preview model')
 selected=1
end

-- RC1: instrument actual drive input and measured bumper positions, not just commands.
do
 local save={x,y,h,selected,fixture.px,fixture.py};h=0
 local seen,eta={},{}
 for i,f in ipairs(fleet) do
  assert(not seen[f.launch] and not eta[f.preview] and f.sprint>0)
  seen[f.launch]=true;eta[f.preview]=true
  for _,dt in ipairs({16,33,50,80}) do
   selected=i;mounted();fixture.dt=dt
   local sec=0;local first=nil;local slots=ride.slots
   while speed<20/3.6 and sec<5 do
    local before=speed;go({Z=true},1);sec+=dt/1000
    slots=slots or ride.slots;assert(speed>before and ride.slots==slots);first=first or speed
   end
   assert(math.abs(first-f.launch*dt/1000)<.00001,'launch '..f.id..' '..first)
   assert(math.abs(sec-f.sprint)<.014+1.15*dt/1000,'0-20 '..f.id..' '..sec..' '..f.sprint)
   if dt==33 then print('SPRINT',f.id,f.preview,sec) end
   local a,b=slots[1].hit,slots[6].entity
   go({S=true},math.ceil(2100/dt));assert(speed==0 and a==slots[1].hit and slots[6].entity==b)
   fixture.dt=nil;leave();print('PASS RC1 drive and reused probes',f.id,dt)
  end
 end
 local function setup(dt,idx,gap,side)
  x,y,fixture.px,fixture.py=20,5,20,5;h=0;selected=idx;mounted();fixture.dt=dt
  scene.target={q=car,x=x+side,y=y+gap};scene.hitZ=.75;scene.flow=0;scene.both=true;scene.backupHit=true
  scene.thrust=nil;scene.wake=nil;scene.kicks=0;scene.launch=nil
  return impacts,y
 end
 local function close()
  fixture.dt=nil;scene.hitZ=nil;scene.target=nil;scene.flow=nil;scene.both=nil;scene.backupHit=nil;scene.noEcho=nil
  scene.thrust=nil;scene.kicks=nil;scene.hidden=nil;scene.reuse=nil;scene.gone=nil;protected=false;scene.trafficWait=nil
  scene.linked=nil;scene.dead=nil;scene.iced=nil;scene.noBody=nil;scene.real=nil;leave()
 end
 for _,dt in ipairs({16,33,50,80}) do
  for _,idx in ipairs({1,2,12}) do
   for _,keys in ipairs({{Z=true},{LY=.33},{Z=true,RMB=true,scoped=true}}) do
    local n,origin=setup(dt,idx,.86,.08)
    for j=1,3 do go(keys,1);if scene.thrust then break end end
    assert(impacts==n+1 and scene.thrust and scene.thrust.z==0 and scene.thrust.y>=1.85,'first crawl '..dt..' '..idx..' '..speed)
    local last=t;local events=impacts
    for j=1,math.ceil(1800/dt) do
     go(keys,1)
     if impacts>events then
      assert(impacts==events+1 and t-last>=140 and scene.thrust.z==0 and scene.thrust.y<=3.4 and scene.thrust.x==0)
      last=t;events=impacts
     end
     assert(y>=origin and scene.target.y-y>=.839 and not scene.wake and scene.kicks==0 and not ride.safety)
    end
    assert(impacts==n+4,'count '..(impacts-n)..' '..dt);close()
    print('PASS RC1 4 bounded pulses from rest',dt,idx,if keys.LY then 'pad' elseif keys.RMB then 'armed' else 'key')
   end
  end
  for _,mode in ipairs({'oncoming','catches','rolls','stops','exits','still','frozen','mission'}) do
   local n,origin=setup(dt,2,.63,.03)
   if mode=='oncoming' or mode=='frozen' or mode=='mission' then scene.flow=-1.25 end
   if mode=='frozen' then scene.iced=true elseif mode=='mission' then protected=true end
   if mode=='catches' or mode=='stops' then
    local target=scene.target;scene.target=nil;scene.backupHit=nil;go({Z=true},math.ceil(610/dt))
    scene.target=target;scene.backupHit=true;target.y=y+.68;scene.flow=.67
   end
   go({Z=true},2)
   if mode=='frozen' or mode=='mission' then assert(impacts==n and not scene.wake and scene.kicks==0)
   elseif mode=='rolls' or mode=='exits' or mode=='still' then
    assert(impacts==n+1 and not scene.wake)
    if mode=='rolls' then scene.flow=.70;go({Z=true},math.ceil(1700/dt));assert(impacts==n+1)
    elseif mode=='exits' then scene.target.x+=2;scene.backupHit=nil;scene.noEcho=true;go({Z=true},math.ceil(740/dt));assert(y>origin+.12 and impacts==n+1)
    else
     scene.target.y+=.71;scene.flow=1.2;go({Z=true},math.ceil(200/dt));scene.flow=0
     go({Z=true},math.ceil(2600/dt));assert(impacts==n+5 and y>origin+.46 and scene.target.y-y>.839)
    end
    assert(not scene.wake and scene.kicks==0)
   else
    assert(impacts==n+1 and not scene.wake and scene.kicks==0 and not scene.launch and scene.thrust.y>0 and scene.thrust.y<=2.4)
    if mode=='stops' then
     local writes=scene.kicks;scene.flow=0;go({Z=true},math.ceil(1100/dt));assert(scene.kicks==writes and impacts==n+1)
    end
   end
   close();print('PASS RC1 traffic at low rider speed',mode,dt)
  end
  for _,mode in ipairs({'coast','brake','pending','missing','hidden','model','gone','mission','attached','frozen','dead','body','wall','pullsAway','advanced','rearm','creeps','refused'}) do
   local n,origin=setup(dt,12,.84,-.12)
   if mode=='refused' then scene.iced=true;go({Z=true},2);assert(not scene.thrust and impacts==n and ride.safety);close();print('PASS RC1 frozen car',dt);continue end
   go({Z=true},2);assert(impacts==n+1 and scene.thrust.x<0)
   local keys={Z=true}
   if mode=='coast' or mode=='rearm' then keys={} elseif mode=='brake' then keys={S=true}
   elseif mode=='pending' then scene.trafficWait=true
   elseif mode=='missing' then scene.noEcho=true;scene.backupHit=nil
   elseif mode=='hidden' then scene.hidden=true elseif mode=='gone' then scene.gone=true
   elseif mode=='model' then scene.reuse=true elseif mode=='mission' then protected=true
   elseif mode=='attached' then scene.linked=true elseif mode=='frozen' then scene.iced=true
   elseif mode=='dead' then scene.dead=true elseif mode=='body' then scene.noBody=true
   elseif mode=='wall' then scene.real=true;scene.both=nil elseif mode=='pullsAway' then scene.flow=3.1
   elseif mode=='advanced' then scene.target.y+=.31;scene.flow=1.1
   elseif mode=='creeps' then scene.target.y+=.05;scene.flow=.11 end
   go(keys,math.ceil(1100/dt))
   if mode=='creeps' then assert(impacts==n+4 and y<=origin+.051 and y>origin)
   elseif mode=='advanced' then assert(impacts==n+1 and y<=origin+.311 and y>origin)
   else assert(impacts==n+1 and y<=origin+.001,'suppression '..mode..' '..dt..' '..(impacts-n)..' '..(y-origin)) end
   if mode=='rearm' then go({Z=true},3);assert(impacts==n+2) end
   assert(not scene.wake and scene.kicks==0);close();print('PASS RC1 contact guard',mode,dt)
  end
 end
 x,y,h,selected,fixture.px,fixture.py=table.unpack(save)
end
-- 0916: reproduce measured high left hand, guard the base and test contacts.
do
 local orig,prevHeading=selected,h;selected=12;h=0
 local function wave()
  mounted();go({RMB=true},9);go({},36);assert(ride.checked and fixture.bal)
  fixture.gesture=1;ride.wristAt=0;ride.sample=0;go({},1)
  assert(ride.handPause and not ride.checked and not fixture.bal and ride.balance)
  fixture.gesture=2;go({Z=true},8);assert(ride and not ride.checked and speed==0 and ride.travel==0)
 end
 wave();fixture.gesture=nil;go({},4);assert(not ride.checked);go({},8)
 assert(ride.checked and ride.validated and fixture.bal and not ride.handPause and not quarantine)
 go({Z=true},42);assert(speed>0 and ride.clip=='glide');leave();print('PASS 0916 one raised hand at rest recovers on two neutral samples')
 wave();go({Z=true},35);assert(not ride and not quarantine and not attached);fixture.gesture=nil
 mounted();assert(ride.dict==FIT);leave();print('PASS 0916 persistent gesture dismounts without poisoning remount')
 wave();fixture.gesture=nil;fixture.bad='cross';go({},8);assert(not ride and quarantine);quarantine=false;fixture.bad=nil
 print('PASS 0916 crossed hands are not a gesture')
 mounted();go({Z=true},60);fixture.gesture=1;ride.sample=0;ride.wristAt=0;go({Z=true},12)
 assert(not ride and quarantine);fixture.gesture=nil;quarantine=false;print('PASS 0916 no parked retry at speed')
 for _,axis in ipairs({'bones','X','other'}) do
  mounted();scene.armed=true;scene.axes=axis;go({},27)
  assert(ride.balance.carry>.97 and fixture.bal.skel_r_forearm.rot.z>.23 and math.abs(fixture.bal.skel_l_forearm.rot.z)<.18)
  camTest.pitch=0;camTest.yaw=h;go({RMB=true},16);assert(not fixture.bal and fixture.batch and ride.aimPoint)
  if axis=='other' then assert(not ride.wristFix and ride.barrel=='inconnu')
  else assert(ride.wristFix and ride.barrel==(if axis=='bones' then 'canon' else 'X') and ride.axisGap<16) end
  go({},32);assert(fixture.bal and ride.balance.carry>.9 and not fixture.batch)
  scene.armed=nil;scene.axes=nil;fixture.stowing=true;go({},25);assert(ride.balance.carry<.01);fixture.stowing=nil;leave()
  print('PASS 0916 low carry, aim feedback and release',axis)
 end
 mounted();scene.armed=true;go({},17);go({Z=true},48)
 assert(ride and ride.clip=='glide' and speed>0 and fixture.bal and fixture.bal.skel_r_forearm.rot.z>.15)
 assert(ride.weaponProbe and not ride.safety and not ride.gun)
 go({Z=true,RMB=true},15);assert(not fixture.bal and fixture.batch and ride.aimPoint)
 scene.armed=nil;leave();print('PASS 0916 right elbow stays bent under throttle and yields to aim')
 mounted();scene.armed=true;go({Z=true},27);scene.crate=true;go({Z=true},4)
 assert(ride and not ride.gun and ride.weaponProbe and ride.safety and speed==0);scene.crate=nil;scene.armed=nil;leave()
 print('PASS 0916 low carried gun cannot mask a crate')
 local function set(door,gap)
  mounted();scene.prop={door=door,resolved=0,swings=0,pulses=0};scene.target={q=crate,x=x,y=y+gap};scene.both=true
  return scene.prop
 end
 local function clean()
  assert(not scene.prop.forbidden);scene.prop=nil;scene.target=nil;scene.both=nil;scene.hitX=nil;scene.hitZ=nil;scene.hidden=nil;scene.otherCar=nil
  scene.noEcho=nil;scene.bounded=nil;protected=false;fixture.dt=nil;wall=false;leave()
 end
 -- RC2: the engine can report a loose marker asleep. Model and physics
 -- must both qualify; a successful impulse is never a pass-through.
 do
  local catalog={
   '0x3505FBFE0F42198F', -- prop_am_roadcone_01a
   '0x237A65B4760FE9FA', -- prop_am_roadcone_01b
   '0x036B1E8365AF9B3C', -- prop_am_roadcone_01c
   '0x084267254367D7AE', -- prop_am_roadcone_02a
   '0x123D45DDEF8C729E', -- prop_am_roadcone_02b
   '0x31AC414DE423DF90', -- prop_am_roadcone_02c
   '0xB4AD1980B0424D18', -- prop_am_roadcone_03a
   '0x2B5360A05A6D12FB', -- prop_am_trafficdrum_01a
   '0xC1F14D46B275CC5C', -- prop_am_trafficdrum_01b
   '0x8BE8F8EF3BD3B5B5', -- prop_am_trafficdrum_01c
   '0x4C5235DCECAE7C65', -- prop_am_trafficdrum_01d
   '0x06FB8F7881A05793', -- prop_am_training_cone_01a

  }
  for i,id in ipairs(catalog) do
   for _,dt in ipairs({16,33,67}) do
    local obj=set(false,.61);fixture.dt=dt;obj.static=true;obj.model=if dt==33 then string.lower(id) else id
    local start=y;go({Z=true},math.ceil(540/dt));assert(y==start and obj.pulses==2 and obj.impulse==1.35 and not ride.safety,id)
    go({Z=true},math.ceil(600/dt));assert(y==start and obj.pulses==2 and ride.safety);clean()
    print('PASS RC2 resistant dynamic marker, two requests then stop',i,dt)
   end
   local obj=set(false,.63);obj.model=id;obj.static=false;local start=y
   go({Z=true},4);assert(obj.pulses==1 and obj.impulse>=1.8 and obj.impulse<=3.2 and y==start)
   scene.target.y+=.49;scene.noEcho=true;go({Z=true},1);assert(y==start)
   go({Z=true},11);assert(y>start and obj.pulses==1 and not ride.safety and not ride.touchProp);clean()
   print('PASS RC2 cleared marker, resume only after clear sweeps',i)
  end
  for _,bad in ipairs({'solid','frozen','attached','ghost','protected','unknown','hidden','other','fast','stale'}) do
   local obj=set(false,.61);obj.model=catalog[8];obj.static=true;local start=y;obj[bad]=true
   if bad=='protected' then protected=true elseif bad=='hidden' then scene.hidden=true elseif bad=='other' then obj.model='0x000000000000007F' end
   go({Z=true},14);assert(obj.pulses==0 and y==start and ride.safety,bad);clean()
   print('PASS RC2 static marker refusal',bad)
  end
  for _,bad in ipairs({'frozen','attached','ghost','protected','change','hidden','fast','stale','throttle','moved','solid','sweep'}) do
   local obj=set(false,.61);obj.model=catalog[9];obj.static=true;local start=y
   go({Z=true},4);assert(obj.pulses==1 and y==start);obj[bad]=true
   if bad=='protected' then protected=true elseif bad=='hidden' then scene.hidden=true elseif bad=='change' then obj.model=catalog[10]
   elseif bad=='moved' then scene.target.x+=.12 elseif bad=='sweep' then scene.noEcho=true;go({Z=true},1);scene.noEcho=nil end
   go({Z=bad~='throttle'},15);assert(obj.pulses==1 and y==start,bad);clean()
   print('PASS RC2 marker retry guard',bad)
  end
 end
 for _,door in ipairs({true,false}) do
  for _,dt in ipairs({16,33,67}) do
   local v=set(door,.63);fixture.dt=dt;local start=y;go({Z=true},6)
   assert(ride and v.swings==(if door then 1 else 0) and v.pulses==(if door then 0 else 1) and not ride.safety and y==start)
   assert(v.gap<=.69 and v.gap>.5);scene.noEcho=true;go({Z=true},1);assert(y==start)
   go({Z=true},8);assert(y>start and not ride.safety and not ride.touchProp);clean()
   print('PASS 0916 single near request and two clear sweeps',door,dt)
  end
  local v=set(door,.61);local start=y;go({Z=true},5)
  assert(v.swings+v.pulses==1 and y==start and ride.touchProp)
  local saved=vise.log;local measured=false
  vise.log=function(m)
   saved(m)
   if string.find(m,if door then 'ouverture 0.000 => 0.750' else 'avance=0.470 m',1,true) then measured=true end
  end
  if door then v.ratio=.75 else scene.target.y+=.47 end
  scene.noEcho=true;go({Z=true},6);vise.log=saved
  assert(measured and y>start and not ride.safety and v.resolved==(if door then 1 else 0));clean()
  print('PASS 0916 readback on clear, no second resolver',door)
  v=set(door,.64);start=y;go({Z=true},40)
  assert(ride.safety and v.swings+v.pulses==1 and y==start and speed==0);scene.noEcho=true;go({Z=true},11);assert(y==start);clean()
  print('PASS 0916 ignored request is never clearance',door)
  v=set(door,.64);start=y;go({Z=true},1);go({},8)
  assert(not v.forbidden and v.swings==0 and v.pulses==0 and v.resolved==0 and y==start);clean()
  print('PASS 0916 no request when throttle released before hit',door)
  v=set(door,.60);v.reject=true;start=y;go({Z=true},15);assert(y==start and ride.safety and v.swings+v.pulses==1);clean()
  print('PASS 0916 rejected native stops',door)
  v=set(door,.94);start=y;go({Z=true},2);assert(v.resolved==0 and v.pulses==0);go({Z=true},25)
  assert(v.swings+v.pulses==1 and v.gap<=.69 and y>start and y<=start+.421);clean();print('PASS 0916 approach until actual contact',door)
 end
 for _,bad in ipairs({'unknown','attached','ghost','mission','hidden','stale','side','high','mixed','static','frozen','solid','fast','lock','bar','stuck','limit','unloaded','badId','unregistered'}) do
  local door=table.find({'lock','bar','stuck','limit','unloaded','badId','unregistered'},bad)~=nil
  local v=set(door,.62);local start=y;v[bad]=true
  if bad=='mission' then protected=true elseif bad=='hidden' then scene.hidden=true elseif bad=='high' then scene.hitZ=2
  elseif bad=='side' then scene.hitX=x+.65 elseif bad=='mixed' then scene.both=false;scene.otherCar=true end
  go({Z=true},14);assert(ride and ride.safety and v.swings==0 and v.pulses==0 and y==start and (door or v.resolved==0),bad)
  clean();print('PASS 0916 protected or invalid contact',bad)
 end
 selected=orig;h=prevHeading
end
-- 0915: two inventory items, first one empty. Receiving the request in the
-- mock does not imply a native shooting event. Check both outcomes separately.
do
 local orig=selected;selected=12
 local function aim(padMode,fire,more)
  local v={notReady=true,swap=true};v[if padMode then 'LT' else 'RMB']=true
  if fire then v[if padMode then 'RT' else 'LMB']=true end
  if more then for name,value in pairs(more) do v[name]=value end end
  return v
 end
 local function arm(key,n)
  fixture.spec=key or 0x362C337E;fixture.secondary=n or 20;fixture.rounds=0
  fixture.spend=true;fixture.timeline={}
 end
 local function finish()
  fixture.secondary=nil;fixture.rounds=nil;fixture.spec=nil;fixture.timeline=nil;fixture.spend=nil;fixture.dt=nil;leave()
 end
 for _,mode in ipairs({'TAB','LB','direct','remount','noReserve','moving'}) do
  mounted();arm(0x5875B5DC);local padMode=mode=='LB';local gas=mode=='moving'
  if gas then go({Z=true},50) end
  go({RMB=true,notReady=true,Z=gas},if mode=='noReserve' then 76 else 8)
  if mode=='noReserve' then assert(ride.dryId) else assert(ride.magazine) end
  local jobs,redraw,tries=fixture.refills,fixture.redraw,fixture.direct
  if mode=='TAB' or padMode then go({[mode]=true},6)
  elseif mode=='remount' then leave();mounted() end
  fixture.spec=0x362C337E;local rest=aim(padMode,false,{Z=gas});local fire=aim(padMode,true,{Z=gas})
  go(rest,13);assert(not ride.magazine and not ride.dryId and ride.aimClip and not ride.loadedClip,mode)
  for n=1,4 do
   go(fire,1);go(rest,6);assert(fixture.direct==tries+n and fixture.secondary==20-n and fixture.rounds==0 and not ride.requestShot,mode)
  end
  assert(fixture.refills==jobs and fixture.redraw==redraw and not ride.shot and not ride.reloadFault)
  if gas then assert(speed>0 and ride.clip=='glide') end
  finish();print('PASS 0915 four fresh requests on loaded secondary, dry primary untouched',mode)
 end
 for _,bad in ipairs({'swap','noGuid','noSpec','spec','phone','unarmed','loading','faded','air','shot','TAB','R','empty','nullUid','changedTail'}) do
  mounted();arm();go(aim(false,false),11);assert(ride.aimClip)
  local start=fixture.direct;local f=aim(false,true);f[bad]=true
  if bad=='swap' then f.swap=false;fixture.rounds=9 elseif bad=='spec' then f.spec=0x5875B5DC elseif bad=='empty' then fixture.secondary=0 end
  go(f,2);go(aim(false,true),10);assert(fixture.direct==start and not ride.burst,bad)
  finish();print('PASS 0915 no stray secondary dispatch',bad)
 end
 mounted();arm();local start=fixture.direct;go({TAB=true,RMB=true,LMB=true,notReady=true},6);go(aim(false,true),20)
 assert(fixture.direct==start);go(aim(false,false),8);go(aim(false,true),14);assert(fixture.direct==start+1 and not ride.burst)
 finish();print('PASS 0915 held through selection: release required, pistol never repeats')
 mounted();arm();fixture.spend=false;go(aim(false,false),8);start=fixture.direct;go(aim(false,true),22)
 assert(fixture.direct==start+1 and not ride.requestShot and not ride.shot and fixture.secondary==20)
 finish();print('PASS 0915 no fabricated shooting or retries on ignored request')
 mounted();arm(0x298D4E30,30);fixture.dt=20;go(aim(true,false),18);go(aim(true,true),52)
 assert(#fixture.timeline>=5 and fixture.secondary==30-#fixture.timeline and ride.burst)
 start=fixture.direct;go(aim(true,true,{spec=0x362C337E}),12);go(aim(true,true),12);assert(fixture.direct==start and not ride.burst)
 finish();print('PASS 0915 secondary automatic follows same UID, cadence and ammo feedback')
 for _,dt in ipairs({16,33,67}) do
  mounted();fixture.dt=dt
  local function motion(moving)
   local lo,hi={},{};local play=#fixture.plays;local hands=0
   for j=1,math.ceil(12500/dt) do
    go({Z=moving},1);local b=fixture.bal;assert(b and ride.checked and not fixture.batch and #fixture.plays==play)
    local a={b.skel_l_hand.rot.x,b.skel_r_hand.rot.x,b.skel_l_forearm.rot.z,b.skel_r_forearm.rot.z,b.skel_l_upperarm.rot.y,b.skel_r_upperarm.rot.y}
    for i,v in ipairs(a) do lo[i]=math.min(lo[i] or v,v);hi[i]=math.max(hi[i] or v,v) end
    hands=math.max(hands,math.abs(a[1]+a[2]))
   end
   for i=1,6 do assert(hi[i]-lo[i]>(if moving then .024 else .04),tostring(i)..' span='..(hi[i]-lo[i])) end
   assert(hands>.042 and (if moving then ride.clip=='glide' else ride.clip=='support'))
  end
  motion(false);go({RMB=true},9);assert(fixture.batch and not fixture.bal);go({},math.ceil(1350/dt));assert(fixture.bal and not fixture.batch)
  go({Z=true},math.ceil(8300/dt));motion(true);go({TAB=true},2);assert(not fixture.bal and not fixture.batch);go({},math.ceil(1400/dt));assert(fixture.bal)
  finish();print('PASS 0915 independent hands, elbows and upper arms at rest and cruising; yield to aim and wheel',dt)
 end
 selected=orig
end
-- 0914: replay the two observed wheel-local pairs, not just playback flags.
do
 local priorModel=selected
 local function parked()
  mounted();go({RMB=true},9);go({},20)
  assert(ride.checked and ride.validated and fixture.bal and not ride.gun and not ride.returning)
 end
 local function shift(which,keys)
  fixture.drift14=which;ride.sample=0;go(keys or {},1)
 end
 local function downSafe()
  assert(not ride and not rider and not attached and not fixture.owned and not fixture.clip)
  assert(speed==0 and not fixture.bal and not fixture.batch and not render and not locked)
 end
 selected=12
 parked();local first=ride.balance;local start=c;local n=#fixture.plays
 shift('rest',{Z=true});assert(ride and not ride.checked and not ride.validated and not fixture.bal and speed==0 and c==start)
 fixture.drift14=nil;go({Z=true},5);assert(ride.firstHands and not ride.checked and c==start and not fixture.bal)
 go({},6);assert(ride.checked and ride.validated and fixture.bal and first~=ride.balance and #fixture.plays==n)
 go({Z=true},25);assert(speed>0 and ride.clip=='glide');leave()
 print('PASS 0914 stationary drift after aim: no movement, two new pairs and fresh balance')
 parked();start=c;shift('rest');go({Z=true},14);downSafe();assert(not quarantine and c==start)
 fixture.drift14=nil;mounted();assert(fixture.dict==FIT and fixture.bal);leave()
 print('PASS 0914 persistent drift dismounts; explicit remount uses 079')
 parked();n=#fixture.plays;shift('rest');fixture.drift14=nil;go({},12);assert(ride.checked)
 shift('rest');downSafe();assert(not quarantine and #fixture.plays==n);fixture.drift14=nil
 print('PASS 0914 only one neutral retry per ride')
 parked();shift('high');downSafe();assert(not quarantine);fixture.drift14=nil
 print('PASS 0914 displaced airborne feet dismount immediately even after proof')
 fixture.drift14='high';go({NUMPAD5=true},1);go({Z=true},2);start=c;assert(ride.travel==0);go({Z=true},20);downSafe();assert(quarantine and fixture.dict==FIT and c==start)
 go({NUMPAD5=true},1);go({Z=true},2);start=c;assert(ride.travel==0);go({Z=true},20);downSafe();assert(not quarantine and fixture.dict==BASE and c==start)
 fixture.drift14=nil;go({},12);downSafe();mounted();assert(fixture.dict==FIT and fixture.bal);leave()
 print('PASS 0914 bad initial pair then failed automatic 071 never loops or sticks')
 quarantine=true;fixture.drift14='high';go({NUMPAD5=true,NUMPAD2=true},1);go({},22);downSafe()
 assert(quarantine and fixture.dict==BASE);fixture.drift14=nil;quarantine=false
 print('PASS 0914 explicit 071 bypass does not reset quarantine')
 parked();go({Z=true},42);assert(speed>0 and ride.clip=='glide');shift('rest',{Z=true});downSafe()
 assert(quarantine);quarantine=false;fixture.drift14=nil
 print('PASS 0914 no retry at speed; safety quarantine preserved')
 for _,dt in ipairs({16,33,67}) do
  fixture.dt=dt
  for lap=1,3 do
   go({},2);go({NUMPAD5=true},1);go({},math.ceil(1100/dt));assert(ride.checked and fixture.bal and fixture.dict==FIT)
   shift('rest');fixture.drift14=nil;go({},math.ceil(680/dt));assert(ride.validated and fixture.bal);leave()
  end
  fixture.dt=nil;print('PASS 0914 three consecutive mounts with neutral recovery',dt)
 end
 selected=priorModel
end
-- 0913: exercise the shipped controller, including local-to-wheel rotation
-- signs, analog gain and the mutually exclusive absolute weapon batch.
do
 local saveH=h
 local function body()
  assert(ride and ride.balance and ride.balance.owned and fixture.bal and not fixture.batch,fixture.note)
  local b=ride.balance
  local a,d=fixture.bal.skel_spine0.rot,fixture.bal.skel_spine1.rot
  -- x,y,z local -> z,x,y wheel (low), y,-x,z (high).
  assert(math.abs(a.z*.4-d.y*.6)<.00012 and math.abs(a.x*.4+d.x*.6)<.00012)
  assert(math.abs(a.y)<.0001 and math.abs(d.z)<.0001)
  return b,a
 end
 for i,f in ipairs(fleet) do
  selected=i;mounted();local b=body();local reads=fixture.readBasis
  local z=fixture.bal.skel_l_upperarm.rot.z
  local drift=0
  for j=1,36 do go({Q=true},1);drift=math.max(drift,math.abs(z-fixture.bal.skel_l_upperarm.rot.z)) end
  assert(b.bank==0 and b.pitch==0 and drift>.005)
  go({Z=true},24);local _,front=body();assert(b.pitch>11 and front.z<-.053 and speed>0)
  go({Z=true,Q=true},16);local _,left=body();assert(left.x<-.021 and b.bank>4.5)
  assert(-fixture.bal.skel_r_upperarm.rot.y>fixture.bal.skel_l_upperarm.rot.y)
  local bank=b.bank;go({Z=true,D=true},1);assert(b.bank<bank and b.bank>0)
  go({Z=true,D=true},16);local _,right=body();assert(right.x>.025 and b.bank< -5)
  assert(-fixture.bal.skel_r_upperarm.rot.y<fixture.bal.skel_l_upperarm.rot.y)
  go({Z=true},145);body();assert(speed==f.limit/3.6 and b.pitch<3.1 and b.pitch>0 and math.abs(b.bank)<.01)
  go({S=true},12);local _,back=body();assert(back.z>.05 and b.pitch< -10 and speed>0)
  go({S=true},105);body();assert(speed==0 and ride.clip=='support' and ride.checked and math.abs(b.pitch)<.01)
  assert(reads==fixture.readBasis);leave();print('PASS 0913 natural balance, both elbows, launch, left/right, cap, brake, ground',f.id)
 end
 selected=#fleet
 for _,dt in ipairs({8,16,25,33,50,80}) do
  mounted();fixture.dt=dt;go({LY=1},math.ceil(3000/dt));local b=body()
  go({LX=-.565,LY=1},math.ceil(740/dt));assert(b.bank>3.64 and b.bank<3.76)
  go({LX=.565,LY=1},math.ceil(740/dt));assert(b.bank< -3.64 and b.bank> -3.76)
  go({LX=.12,LY=1},math.ceil(700/dt));assert(math.abs(b.bank)<.01)
  go({LY=-.565},math.ceil(630/dt));assert(b.pitch< -5.6 and b.pitch> -5.8)
  fixture.dt=nil;leave();print('PASS 0913 analog half lean, stick dead zone, partial braking',dt)
 end
 selected=1;mounted();go({Z=true,Q=true},30);body();local plays=#fixture.plays
 go({Z=true,RMB=true},1);assert(not fixture.bal and fixture.batch and ride.armOwned and ride.checked)
 go({Z=true},5);assert(not fixture.bal);go({Z=true},28);body();assert(#fixture.plays==plays)
 for _,k in ipairs({{TAB=true},{R=true},{phone=true}}) do
  go(k,1);assert(not fixture.bal and not fixture.batch);go({Z=true},115);body()
 end
 assert(#fixture.plays==plays);leave();print('PASS 0913 aim, reload, radial, phone and recovery without clip restart')
 mounted();body();fixture.balanceRefuse=true;go({Z=true},2);assert(not fixture.bal and not ride.balance and not ride.armFault)
 fixture.balanceRefuse=nil;go({Z=true},24);go({Z=true,RMB=true},4);assert(fixture.batch and speed>0);leave()
 print('PASS 0913 rejected additive layer leaves propulsion and grip available')
 fixture.noAPI=true;mounted();go({W=true},50);assert(not ride.balance and not fixture.bal and ride.checked and speed>0)
 fixture.noAPI=nil;leave();print('PASS 0913 neutral fallback without pose API')
 fixture.brokenAxis=true;mounted();go({Z=true,Q=true},50);assert(ride.checked and speed>0 and fixture.bal and not fixture.bal.skel_spine0)
 go({Z=true,RMB=true},4);assert(fixture.batch and not fixture.bal);leave();fixture.brokenAxis=nil
 print('PASS 0913 unsupported spine leaves reactive arms and aim available')
 mounted();go({Z=true},50);body();fixture.bad='T';ride.sample=0;ride.wristAt=0;go({Z=true},1)
 assert(ride and not ride.balance and not fixture.bal and not quarantine);fixture.bad=nil;go({Z=true},12)
 assert(ride.checked and speed>0 and not quarantine);leave();print('PASS 0913 retry neutral wrists before blaming the clip')
 mounted();go({Z=true},50);body();fixture.bad='cross';ride.sample=0;ride.wristAt=0;go({Z=true},12)
 assert(not ride and quarantine and not fixture.bal);fixture.bad=nil;quarantine=false
 print('PASS 0913 persistent bad wrists after retry still fail closed')
 mounted();body();fixture.blockClear=true;go({RMB=true},1);assert(not fixture.batch and not ride.armOwned)
 fixture.blockClear=nil;fixture.bal=nil -- simulate expiry on the native side
 go({RMB=true},6);assert(fixture.batch and ride.armOwned);leave();print('PASS 0913 clear failure never mixes additive and absolute poses')
 mounted();body();fixture.dt=201;go({},1);assert(not fixture.bal);fixture.dt=nil;go({},12);body()
 go({NUMPAD3=true},1);assert(ride.choice and not fixture.bal);go({Z=true},12);body()
 unload('reload');assert(not fixture.bal and not fixture.owned and not rider and not attached)
 print('PASS 0913 hitch, preview and live unload release all balance rows')
 selected=1;h=saveH
end

-- 097. The mock supplies the equipped spec on release. The mod must observe
-- the change, never force an inventory slot or feed itself another button.
do
 local saveH=h;h=0
 for _,button in ipairs({'TAB','LB','MULTIPLY','INPUT_OPEN_WHEEL_MENU','INPUT_SELECT_WEAPON','group0_INPUT_OPEN_WHEEL_MENU'}) do
  mounted();go({Z=true,RMB=true},25);assert(ride.checked and render and fixture.batch)
  local n,direct,sent,created,oldY=fixture.menu or 0,fixture.direct,fixture.fires,camTest.creates,y
  fixture.enabled={}
  local keys={Z=true,LMB=true,RMB=true,R=true,[button]=if button=='group0_INPUT_OPEN_WHEEL_MENU' then .97 else true}
  go(keys,14)
  assert(ride.lastWheel and ride.wheelStart==0x362C337E and not render and not ride.cam and not fixture.batch and not ride.showMeter)
  assert(ride.checked and attached and y>oldY and not ride.requestShot and not ride.magazine)
  for _,id in ipairs({'INPUT_OPEN_WHEEL_MENU','INPUT_SELECT_WEAPON','INPUT_WEAPON_WHEEL_UD','INPUT_WEAPON_WHEEL_LR','INPUT_WEAPON_WHEEL_NEXT','INPUT_WEAPON_WHEEL_PREV'}) do assert(fixture.enabled[id],id) end
  local relayed=button=='TAB' or button=='LB' or button=='MULTIPLY'
  assert((fixture.menu or 0)==n+(if relayed then 14 else 0))
  n=fixture.menu;go({Z=true,LMB=true,spec=0xFF75B33B},1)
  assert(not ride.lastWheel and not render and ride.wheelReport and not ride.relay)
  go({Z=true,LMB=true,spec=0xFF75B33B},10)
  assert(fixture.direct==direct and fixture.fires==sent and fixture.menu==n and not ride.wheelReport)
  assert(render and ride.camGood and attached and ride.showMeter and camTest.creates==created+1)
  go({Z=true,RMB=true,spec=0xFF75B33B},6)
  go({Z=true,LMB=true,RMB=true,spec=0xFF75B33B},2)
  assert(fixture.direct>direct and fixture.batch)
  go({Z=true},25);assert(ride.checked and not ride.gun and not ride.returning);leave()
  print('PASS 097 wheel hold, axes, release, rearm and view',button)
 end
 mounted();local n=fixture.menu;go({TAB=true,INPUT_OPEN_WHEEL_MENU=true},12);assert(not render and n==fixture.menu)
 go({INPUT_OPEN_WHEEL_MENU=true},2);go({},15);assert(render and not ride.lastWheel and n==fixture.menu);leave()
 print('PASS 097 no double relay or sticky OPEN on release')
 mounted();go({LB=true,DPAD_RIGHT=true},3);go({LB=true},3);assert(not ride.lastWheel and not ride.choice and render and n==fixture.menu)
 go({},4);go({phone=true,TAB=true},6);assert(render and not ride.lastWheel and n==fixture.menu);go({},3)
 go({TAB=true,forbidden=true},4);assert(not ride.relay and n==fixture.menu);go({},21);assert(render);leave()
 print('PASS 097 taxi, phone and denied selection do not inject')
 -- One physical hit even when both capsules return the same target.
 local function target(q,f,side)
  scene.target={q=q,x=x-f*math.sin(h)+side*math.cos(h),y=y+f*math.cos(h)+side*math.sin(h)}
  scene.thrust=nil
 end
 for _,e in ipairs({passer,car}) do
  for _,angle in ipairs({0,math.pi*.5,-1.23}) do
   h=angle;mounted();go({Z=true},54);local v=speed;local i=impacts;local w=scene.writes
   scene.loose=e==passer;target(e,.61,.18);scene.both=true;go({Z=true},1)
   assert(ride and not ride.safety and speed>0 and speed<v and impacts==i+1 and scene.thrust and scene.thrust.q==e)
   local force=scene.thrust;local along=-force.x*math.sin(h)+force.y*math.cos(h)
   assert(along>1 and along<=10.5 and force.x*math.cos(h)+force.y*math.sin(h)>0)
   if e==car then assert(force.z==0 and along<=6.6 and speed<v*.6) else assert(force.z>0 and force.z<=2.35 and speed>v*.7) end
   go({Z=true},10);local gap=-(scene.target.x-x)*math.sin(h)+(scene.target.y-y)*math.cos(h)
   assert(impacts==i+(if e==car then 3 else 1) and scene.writes==w and gap>=.539 and not ride.safety and ride.kmh==0)
   scene.target.x+=5;scene.noEcho=true;scene.both=nil;go({Z=true},70);scene.noEcho=nil;scene.target=nil;assert(speed>=v and ride.kmh>0 and ride.checked);leave()
   print('PASS 097 impulse, heading, spacing, cooldown, auto-resume',if e==car then 'car' else 'ped',angle)
  end
 end
 h=0
 for _,fault in ipairs({'linked','dead','stale','otherPlayer','animal','seated','hidden','mission','real','bad','pending','refuse','gone','noProbe'}) do
  mounted();go({Z=true},32);local i=impacts;local oldY=y
  scene.loose=fault=='refuse';target(if fault=='gone' or fault=='stale' then car else passer,.60,.09);protected=fault=='mission';scene[fault]=true
  go({Z=true},2);assert(ride and y==oldY and impacts==i and not scene.thrust,fault)
  if fault~='pending' then assert(ride.safety and speed==0,fault) end
  scene[fault]=nil;protected=false;scene.target=nil;leave();print('PASS 097 no unsafe push',fault)
 end
 mounted();go({Z=true},30);scene.flow=17;target(car,.63,-.12);go({Z=true},2)
 assert(not scene.thrust and not ride.safety);scene.flow=nil;scene.target=nil;leave()
 print('PASS 097 vehicle pulling away does not receive a push')
 selected=#fleet
 for _,dt in ipairs({16,33,50,80}) do
  mounted();go({Z=true},220);assert(ride.kmh==108);fixture.dt=dt
  local i=impacts;local origin=y;local oldAngle=h;target(car,math.min(4.6,2.4+dt*.025),-.08)
  go({Z=true},1);assert(not scene.thrust and not ride.safety and y>origin)
  for j=1,14 do if scene.thrust then break end;go({Z=true},1) end
  assert(scene.thrust and scene.thrust.y>0 and scene.thrust.y<=6.6 and scene.thrust.x<0 and scene.thrust.z==0)
  assert(impacts==i+1 and not ride.safety and scene.target.y-y>=.539 and h==oldAngle)
  scene.target=nil;fixture.dt=nil;wall=true;go({Z=true},2);assert(ride.safety and speed==0);wall=false;leave()
  print('PASS 097 no distant impulse at 108 km/h, capped contact then wall',dt)
 end
 selected=1;h=saveH
end
-- 098. Reproduce the field cases (weak impulse, lost contact after one
-- sample). Measure displacement separately from each commanded velocity.
do
 local save=h;h=0
 local function wipe()
  scene.target=nil;scene.thrust=nil;scene.flow=nil;scene.noEcho=nil;scene.live=nil;scene.accept=nil;scene.kicks=0
  scene.cross=nil;scene.vertical=nil;scene.wake=nil;scene.launch=nil;protected=false
  scene.loose=nil;fixture.dt=nil;fixture.map=nil;fixture.results=nil;fixture.stone=nil;fixture.placedZ=nil;wall=false
 end
 local function hit(q,flow)
  scene.loose=q==passer;scene.kicks=0;scene.flow=flow;scene.target={q=q,x=x,y=y+.61};local before=y
  go({Z=true},1);assert(ride and ride.bumper and not ride.safety and scene.thrust)
  if q==car then assert(scene.kicks==0 and not scene.launch and not scene.wake) else assert(scene.kicks==1 and scene.launch) end
  scene.noEcho=true;return before
 end
 selected=#fleet-1
 for _,q in ipairs({passer,car}) do
  for _,dt in ipairs({16,33,50,80}) do
   wipe();mounted();go({Z=true},if q==car then 220 else 62);fixture.dt=dt
   local fast=speed;scene.vertical=-.27;scene.cross=2.2
   local before=hit(q,if q==car then -4.23 else -.92)
   local v=scene.launch
   if q==car then
    assert(not v and scene.thrust.z==0 and scene.thrust.y>0 and scene.thrust.y<=2.4 and not scene.wake)
   else assert(v.y>fast*.5 and v.x>2 and v.y<=27 and v.z>=2 and v.z<=6) end
   -- An ignored impulse is not clearance. Only loose peds can be corrected.
   go({Z=true},math.ceil(440/dt));assert(y-before<.08 and ride.kmh==0)
   if q==car then assert(scene.kicks==0 and not scene.launch and not scene.wake)
   else assert(scene.kicks>=2 and scene.kicks<=6 and scene.launch.y==v.y) end
   local k0=scene.kicks;go({Z=true},10);assert(scene.kicks==k0 and y-before<.08 and not ride.safety)
   assert(speed<fast*.30);scene.target.y+=1;go({Z=true},math.ceil(620/dt));assert(y-before>.35 and y-before<=1.071)
   scene.target.x+=5;go({Z=true},math.ceil(360/dt));assert(y-before>1.10 and not ride.bumper)
   leave();print('PASS 098 launch, missed ray, ignored writes, measured clearance',dt,if q==car then 'car' else 'ped')
  end
  wipe();mounted();go({Z=true},75);scene.accept=true;local before=hit(q,-1.06)
  local v=if q==car then 7 else scene.live.y -- simulate a vehicle driving clear under its own power
  for j=1,10 do scene.target.y+=v*.05;go({Z=true},1);assert(scene.target.y-y>=.539) end
  assert(scene.kicks==(if q==car then 0 else 1) and y>before+2 and not ride.safety);leave();print('PASS 098 physical response no repeated velocity',v)
  wipe();mounted();go({Z=true},42);hit(q,-.92);protected=true;go({Z=true},7);assert(scene.kicks==(if q==car then 0 else 1));leave();print('PASS 098 protected during launch')
 end
 for _,q in ipairs({passer,car}) do
  for _,gone in ipairs({false,true}) do
   wipe();mounted();go({Z=true},220);fixture.dt=50
   scene.loose=q==passer;scene.flow=if q==car then 1 else 0;scene.target={q=q,x=x,y=y+1.62};go({Z=true},1)
   assert(ride.nearby and not scene.launch and scene.target.y-y>=.539)
   scene.noEcho=true;if gone then scene.target.x+=1 end
   go({Z=true},1)
   if gone then assert(not scene.launch and not ride.safety and y>scene.target.y)
   else assert(scene.thrust and scene.kicks==(if q==car then 0 else 1) and scene.target.y-y>=.539 and ride.bumper) end
   leave();print('PASS 098 last sweep dropout or evasion',q==car,gone)
  end
 end
 wipe();mounted();go({Z=true},62);fixture.dt=33;scene.target={q=passer,x=x,y=y+.61};scene.flow=-.92;go({Z=true},1);scene.noEcho=true;go({Z=true},8)
 assert(scene.kicks==0 and not scene.thrust);scene.loose=true;go({Z=true},1);assert(scene.kicks==1 and scene.launch.z>2);scene.loose=nil
 leave();print('PASS 098 late ragdoll single correction')
 local function begin(dt,angle,slow,round)
  wipe();selected=if slow then 1 else #fleet-1;mounted();go({Z=true},205);fixture.dt=dt
  local start=y+.7;fixture.results={};fixture.banks=0;fixture.tilted=nil
  fixture.map=function(yy)
   local t=yy-start
   if t<=0 then return 0,0 end
   if round then
    if t<12 then return angle*6/math.pi*(1-math.cos(t*math.pi/6)),angle*math.sin(t*math.pi/6) end
    return 0,0
   end
   if t<5 then return t*angle,angle end
   if t<10 then return (10-t)*angle,-angle end
   return 0,0
  end
  return start
 end
 for _,dt in ipairs({16,33,50,80}) do
  for _,spec in ipairs({{.35,true},{.6,true},{.35,false},{.56,false},{.35,false,true}}) do
   local angle,slow,round=table.unpack(spec);local origin=begin(dt,angle,slow,round)
   local peak,air,takeoffs,prior,top=0,0,0,false,0
   for j=1,math.ceil(6900/dt) do
    go({Z=true},1);assert(ride and not ride.safety and attached,'terrain '..dt..' '..angle..' '..tostring(slow)..' s='..(y-origin))
    if ride.flight then
     if not prior then takeoffs+=1 end
     air+=dt;peak=math.max(peak,ride.z-ride.ground);assert(ride.z>=ride.ground and ride.clip=='glide')
    end
    prior=ride.flight~=nil;top=math.max(top,ride.z)
    if y-origin>16 and not ride.flight then break end
   end
   assert(y-origin>16 and ride.z==0 and fixture.tilted and top>.9)
   go({Z=true},5);assert(ride.probes and not ride.flight and math.abs(ride.probes.slope)<.001)
   if slow then assert(takeoffs==0 and fixture.banks>0) else assert(takeoffs==1 and peak>.23 and air>120,'crest '..angle..' '..tostring(round)..' '..peak..' '..takeoffs) end
   print('PASS 098 relief',dt,angle,if slow then 'glide' elseif round then 'round' else 'crest',fixture.banks,air,peak)
   leave()
  end
 end
 begin(33,.48,false);fixture.stone=true;go({Z=true},14);assert(ride.safety and speed==0);leave();print('PASS 098 steep face not classified as ground')
 begin(33,.35,false);fixture.wall=true;go({Z=true},1);wall=true;go({Z=true},1)
 assert(ride.safety and speed==0 and fixture.banks>0);fixture.wall=nil;leave();print('PASS 098 rolling surface does not hide a second wall')
 local start=begin(33,.05,false,true);go({Z=true},25)
 assert(not ride.flight and ride.settle==0 and y-start>15 and ride.z==0);leave();print('PASS 098 no launch over shallow undulation')
 start=begin(33,.35,false);fixture.map=function(yy) return if yy>start then .48 else 0,0 end
 go({Z=true},6);assert(ride.safety and y<start and not ride.flight);leave();print('PASS 098 ledge is not a continuous hill')
 for _,mode in ipairs({'wall','pending','dismount'}) do
  begin(33,.44,false)
  for j=1,70 do go({Z=true},1);if ride.flight then break end end
  assert(ride.flight);go({Z=true},4);assert(ride.flight)
  local oldY=y
  if mode=='wall' then wall=true elseif mode=='pending' then scene.pending=true else go({NUMPAD5=true},1);assert(ride and ride.landOff) end
  go({Z=true},60)
  if mode=='dismount' then assert(not rider and not ride and not attached)
  else assert(ride and not ride.flight and ride.z==ride.ground and y==oldY);scene.pending=nil;leave() end
  print('PASS 098 landing',mode)
 end
 -- 0910: heights and normals can describe different triangles on a bank.
 for _,dt in ipairs({16,33,50,80}) do
  for _,row in ipairs({{.10,.21,true},{.36,.69,false},{.88,.71,true},{1.07,.69,true},{.80,.21,false}}) do
   local slope,nz,slow=table.unpack(row);local start=begin(dt,slope,slow)
   fixture.facet=nz;fixture.offFace=if slope>.2 then .19 else nil
   local top,air=0,false
   for j=1,math.ceil(5500/dt) do
    go({Z=true},1);assert(ride and not ride.safety,'profile '..slope..' n='..nz..' dt='..dt..' s='..(y-start))
    top=math.max(top,ride.z);air=air or ride.flight~=nil
    if y-start>13 and not ride.flight then break end
   end
   assert(y-start>13 and top>=4*slope and ride.z==0 and air==not slow,'profile run '..slope..' '..(y-start))
   fixture.facet=nil;fixture.offFace=nil;leave();print('PASS 0910 profile',dt,slope,nz)
  end
 end
 for _,dh in ipairs({.30,.48,1}) do
  local start=begin(50,.30,false);fixture.facet=.21
  fixture.map=function(yy) return if yy>start then dh else 0,0 end
  go({Z=true},8);assert(ride.safety and y<start and not ride.flight);fixture.facet=nil;leave()
  print('PASS 0910 false ground at ledge',dh)
 end
 for _,test in ipairs({'still','transient','secondWall'}) do
  begin(33,.35,false);local y0=y
  fixture.ambiguous=true;wall=test=='secondWall';go({Z=true},1)
  assert(y==y0 and (not not ride.safety)==(test=='secondWall'),test)
  if test=='transient' then fixture.ambiguous=false end
  go({Z=true},4)
  if test=='transient' then assert(y>y0 and not ride.safety,test) else assert(y==y0 and ride.safety,test) end
  fixture.ambiguous=nil;wall=false;leave();print('PASS 0910 ambiguous face',test)
 end
 for _,persist in ipairs({false,true}) do
  begin(33,.48,false)
  for j=1,70 do go({Z=true},1);if ride.flight then break end end
  assert(ride.flight and not ride.probes.air);local y0=y
  fixture.downward=true;go({Z=true},1);assert(ride.flight and y==y0 and not ride.safety)
  fixture.downward=persist;go({Z=true},1)
  if persist then assert(ride.safety and y==y0) else assert(not ride.safety and y>y0) end
  fixture.downward=nil;go({Z=true},76);assert(not ride.flight);leave();print('PASS 0910 prelaunch echo vs real underside',persist)
 end
 local restore={x,y,fixture.px,fixture.py}
 for _,dt in ipairs({16,33,50,80}) do
  for _,mode in ipairs({'echo','double','ceiling','wall','vertical'}) do
   begin(dt,.48,false);local air=false
   for j=1,200 do
    go({Z=true},1);assert(not ride.safety)
    if ride.flight then air=true elseif air then break end
   end
   assert(air and not ride.flight and ride.probes.air and ride.probes.slope<0 and ride.z==0)
   local origin=y;local v=speed
   fixture.touch={z=if mode=='ceiling' then .52 else ride.probes.z-.42,nz=if mode=='vertical' then 0 else -.91}
   wall=mode=='wall';go({Z=true},1);assert(y==origin)
   if mode=='echo' or mode=='double' then
    assert(not ride.safety and speed>=v-.03 and ride.bankRetry and not ride.probes.air,'recheck '..dt)
    if mode=='echo' then fixture.touch=nil end
    go({Z=true},2)
    if mode=='double' then assert(ride.safety and y==origin) else assert(y>origin+.35 and speed>=v-.03 and not ride.safety) end
   else assert(ride.safety and speed==0,'guard '..mode..' '..dt) end
   fixture.touch=nil;wall=false;leave();print('PASS 0911 touchdown return',dt,mode)
  end
 end
 begin(33,.35,false);local prev=y;fixture.touch={z=.01,nz=-.99};go({Z=true},1);assert(not ride.safety and y==prev)
 fixture.touch=nil;go({Z=true},2);assert(not ride.safety and y>prev);leave();print('PASS 0911 road underside fresh query')
 x,y,fixture.px,fixture.py=table.unpack(restore)
 wipe();selected=1;h=save
end
-- 099: replay the measured vehicle edge and test the pedestrian root
-- independently from limb positions, delayed physics and protected entities.
do
 local save=h;h=0;selected=#fleet-1
 local function setup(q,dist,side)
  scene.target=nil;scene.thrust=nil;scene.flow=nil;scene.noEcho=nil;scene.live=nil;scene.accept=nil;scene.kicks=0
  scene.cross=nil;scene.vertical=nil;scene.wake=nil;scene.launch=nil;protected=false
  scene.trips=0;scene.rescues=0;scene.hitX=nil;scene.hitY=nil;scene.hitZ=nil;scene.rootZ=nil
  scene.loose=nil;scene.immediate=nil;scene.denied=nil;scene.tripError=nil;scene.both=nil;fixture.dt=nil
  mounted();go({Z=true},if selected==#fleet then 220 else 206);assert(ride.kmh==(if selected==#fleet then 108 else 89))
  scene.target={q=q,x=x+side,y=y+dist};scene.flow=if q==car then 1 else 0
 end
 -- RC2: one request on a rolling vehicle even if it then comes to rest.
 for _,dt in ipairs({16,33,67}) do
  for _,mode in ipairs({'rolling','stops','gone','reused','hidden'}) do
   setup(car,.73,.11);fixture.dt=dt;local start=y;local old=impacts;local sample={};local saved=vise.log
   vise.log=function(m)
    saved(m)
    if string.find(m,'contact vehicule ',1,true) and string.find(m,'#1 modele=',1,true) then table.insert(sample,m) end
   end
   go({Z=true},1);assert(scene.thrust and scene.thrust.z==0 and scene.thrust.y<=2.4 and impacts==old+1 and not scene.launch)
   if mode=='stops' then scene.flow=0 elseif mode=='gone' then scene.gone=true;scene.noEcho=true
   elseif mode=='reused' then scene.reuse=true;scene.noEcho=true elseif mode=='hidden' then scene.hidden=true;scene.noEcho=true end
   go({Z=true},math.ceil(2340/dt));vise.log=saved
   assert(impacts==old+1 and not scene.wake and scene.kicks==0 and not scene.launch and y-start<=.12,mode)
   assert(#ride.history==0 and string.find(sample[1],'avant',1,true),mode)
   if mode=='gone' or mode=='reused' then
    assert(#sample==2 and string.find(sample[2],if mode=='gone' then 'handle absent' else 'modele change',1,true),mode)
   else
    assert(#sample==3 and string.find(sample[2],'apres',1,true) and string.find(sample[3],'suivi',1,true),mode)
    if mode=='hidden' then assert(string.find(sample[3],'visible=false',1,true)) end
   end
   scene.hidden=nil;scene.reuse=nil;scene.gone=nil;scene.noEcho=nil;leave();print('PASS RC2 rolling contact and independent readback',mode,dt)
  end
 end
 for _,side in ipairs({-.58,.58}) do
  for _,dt in ipairs({16,33,50,80}) do
   setup(car,2.62,side);fixture.dt=dt;scene.hitZ=1.16
   go({Z=true},1);assert(not ride.safety and not scene.thrust)
   for j=1,12 do if scene.thrust then break end;go({Z=true},1) end
   assert(scene.kicks==0 and not scene.wake and scene.thrust.y<=2.4 and scene.thrust.x*side>0 and not ride.safety and scene.target.y-y>=.539)
   assert(scene.trips==0);leave();print('PASS 099 bumper edge first detected 2.62m out',side,dt)
  end
 end
 for _,vy in ipairs({-20,0}) do
  setup(car,2.73,.54);scene.flow=vy;fixture.dt=50;go({Z=true},1)
  assert(not scene.thrust and ride.nearby);scene.target.y-=1;scene.noEcho=true;go({Z=true},1)
  assert((scene.thrust~=nil)==(vy<0) and scene.kicks==0 and not scene.wake);leave();print('PASS 099 missing return: tracked approach vs discontinuity',vy)
 end
 for _,q in ipairs({car,passer}) do
  setup(q,2.77,.57);scene.immediate=true;fixture.dt=50;go({Z=true},1);assert(ride.nearby and not scene.thrust)
  local t=ride.nearby.t;scene.noEcho=true;go({Z=true},1)
  assert(ride.nearby and ride.nearby.t==t and not scene.thrust and scene.target.y-y>=.539)
  for j=1,3 do
   go({Z=true},1);assert(scene.target.y-y>=.539)
   if scene.thrust then break end
   assert(ride.nearby.t==t)
  end
  assert(scene.thrust and scene.kicks==(if q==car then 0 else 1))
  leave();print('PASS 099 two missing returns, preserve gap and first deadline',q==car)
 end
 for _,test in ipairs({'head','ankle','arm','edge','zero','duplicate','already'}) do
  setup(passer,.89,if test=='edge' then -.68 else .11)
  scene.accept=true;scene.hitY=y+.61;scene.hitX=x+.15
  if test=='head' then scene.hitZ=1.78 elseif test=='ankle' then scene.hitZ=.04
  elseif test=='arm' then scene.hitX=x+.61 elseif test=='duplicate' then scene.both=true
  elseif test=='zero' then scene.hitX=0;scene.hitY=0;scene.hitZ=0
  elseif test=='already' then scene.loose=true end
  go({Z=true},1)
  assert(scene.trips==(if scene.loose then 0 else 1) and scene.kicks==(if scene.loose then 1 else 0) and not ride.safety,test)
  scene.noEcho=true;go({Z=true},1);scene.loose=true;go({Z=true},9)
  assert(scene.launch and scene.launch.z>2 and scene.rescues==0 and scene.trips<=1 and ride.bumper.loose and not ride.safety and scene.target.y-y>=.539)
  leave();print('PASS 099 validated pedestrian body, single fall',test)
 end
 for _,fault in ipairs({'linked','dead','otherPlayer','animal','seated','hidden','mission','real','bad','pending','stale','side','overpass','behind','otherCar'}) do
  setup(passer,.72,.10);scene[fault]=true;protected=fault=='mission';scene.hitX=x+.57;scene.hitZ=.04
  if fault=='side' then scene.target.x=x+.98 elseif fault=='overpass' then scene.rootZ=3.3
  elseif fault=='behind' then scene.target.y=y-.18 end
  go({Z=true},2);assert(scene.trips==0 and not scene.thrust and scene.kicks==0,fault)
  scene[fault]=nil;protected=false;leave();print('PASS 099 no fall on excluded or uncertain pedestrian',fault)
 end
 for _,test in ipairs({'late','denied','tripError','protected','moving','speedKept','pinned','expired','recovered'}) do
  setup(passer,.61,0);fixture.dt=33;scene[test]=true;go({Z=true},1)
  assert(scene.trips==1 and scene.kicks==0 and not scene.thrust and not ride.safety)
  assert(ride.bumper.fall==(if test=='denied' then 'refus' elseif test=='tripError' then 'indisponible' else 'demande'))
  if test=='protected' then protected=true elseif test=='moving' then scene.target.y+=2
  elseif test=='speedKept' then scene.live={x=2,y=26,z=0} end
  go({Z=true},11);assert(scene.kicks==0 and not scene.thrust and scene.rescues==0)
  if test=='expired' or test=='pinned' then go({Z=true},32);assert(speed<1.6 and scene.target.y-y>.53) end
  if test~='pinned' and test~='denied' and test~='tripError' then scene.loose=true end
  go({Z=true},1)
  if test=='late' or test=='recovered' or test=='speedKept' then
   assert(scene.kicks==1 and scene.launch.z>2 and ride.bumper.loose)
   if test=='speedKept' then assert(scene.launch.y==26 and scene.launch.x==2) end
   scene.loose=false;go({Z=true},6);assert(scene.kicks==1)
  else assert(scene.kicks==0 and not scene.thrust,test) end
  assert(scene.trips==1 and scene.rescues==0);scene[test]=nil;protected=false;leave();print('PASS 0910 no upright launch',test)
 end
 -- 0910: replay the two rejected car edges and the lost mixed channel.
 for _,row in ipairs({{.79,5.11},{-.86,2.91},{.05,.61}}) do
  for _,dt in ipairs({16,33,50,80}) do
   local offset,d=table.unpack(row);setup(car,d,offset);fixture.dt=dt;scene.noEcho=true;scene.backupHit=true
   for j=1,26 do go({Z=true},1);if scene.thrust then break end end
   assert(scene.kicks==0 and not scene.wake and scene.thrust.y>0 and scene.thrust.y<=2.4 and not ride.safety and scene.target.y-y>=.539)
   scene.backupHit=nil;go({Z=true},11);assert(scene.target.y-y>=.539)
   leave();print('PASS 0910 traffic channel',dt,offset)
  end
 end
 for _,mode in ipairs({'disappear','change','blink','hidden','missing','approach','lostApproach','delay','noTraffic','roadblock','conflict'}) do
  setup(car,.61,0);fixture.dt=33
  if mode=='approach' or mode=='lostApproach' then scene.target.y=y+2.03;scene.flow=-17 end
  if mode=='delay' then scene.trafficWait=true elseif mode=='noTraffic' then scene.noTraffic=true
  elseif mode=='roadblock' then scene.backupHit=true;scene.real=true;scene.noEcho=true end
  local origin=y;go({Z=true},1)
  if mode=='delay' then
   assert(not scene.thrust and y==origin);scene.trafficWait=nil;go({Z=true},1);assert(scene.thrust)
  elseif mode=='noTraffic' or mode=='roadblock' then
   assert(ride.safety and not scene.thrust and y==origin);scene.backupHit=nil;scene.real=nil;scene.noTraffic=nil
  elseif mode=='approach' then
   assert(not scene.thrust and scene.target.y-y>=.539+.033*17)
   scene.noEcho=true;scene.target.y-=.033*17;go({Z=true},1)
   assert(scene.kicks==0 and not scene.wake and scene.thrust and scene.target.y-y>=.539 and not ride.safety)
  elseif mode=='conflict' then
   assert(scene.thrust);scene.real=true;go({Z=true},1);assert(ride.safety and ride.history and #ride.history>0)
   scene.real=nil;go({Z=true},27);assert(#ride.history==1 and ride.history[1].late)
   go({Z=true},42);assert(#ride.history==0) -- late visibility sample, then release
  else
   local stopped=y;local writes=scene.kicks
   scene.noEcho=true;scene.gone=mode~='hidden' and mode~='change';scene.hidden=mode=='hidden';scene.reuse=mode=='change'
   go({Z=true},4);assert(y==stopped and scene.kicks==writes and not ride.safety,mode)
   if mode=='blink' then
    scene.gone=false;go({Z=true},7);assert(y-stopped<.08 and scene.kicks==writes and not ride.safety)
   else
    go({Z=true},10);assert(ride.safety and y==stopped and scene.kicks==writes,mode)
   end
  end
  scene.reuse=nil;scene.gone=nil;scene.hidden=nil;scene.trafficWait=nil;scene.backupHit=nil;leave();print('PASS 0910 traffic retention',mode)
 end
 -- 0911: high-speed approaches, before and after the first real touch.
 local resume={x,y,fixture.px,fixture.py}
 for _,dt in ipairs({16,33,50,80}) do
  for _,mode in ipairs({'mission','flaggedCar','leaves','ordinary','stationary','stopped','pinned','traffic','lost','newEcho','reflag'}) do
   local ped=mode=='mission' or mode=='leaves' or mode=='ordinary'
   local flagged=mode=='mission' or mode=='flaggedCar' or mode=='leaves'
   local vanish=mode=='lost' or mode=='newEcho'
   local stationary=mode=='stationary' or mode=='stopped' or mode=='pinned'
   x,y,fixture.px,fixture.py=20,5,20,5
   setup(if ped then passer else car,if ped then 3.40 else 4.12,if mode=='pinned' then -.54 else .03);fixture.dt=dt
   if not ped then scene.backupHit=true;scene.noEcho=true end
   scene.flow=if mode=='traffic' or mode=='reflag' then -4.18 elseif mode=='stopped' then .12 else 0
   local origin=y;local before=speed;local i=impacts
   scene.bounded=true;protected=flagged;scene.immediate=true;go({Z=true},1)
   assert(y>origin and not ride.safety and not scene.thrust and scene.kicks==0 and scene.trips==0,mode..' initial '..dt)
   if vanish then
    assert(ride.nearby);scene.gone=true;scene.backupHit=nil;local memory=y
    go({Z=true},1);assert(y>memory and not ride.safety and ride.nearby.lost and not scene.thrust)
    if mode=='newEcho' then scene.gone=nil;scene.backupHit=true end
   end
   local firstThrust=nil
   for j=1,math.ceil(1550/dt) do
    go({Z=true},1);firstThrust=firstThrust or scene.thrust
    if mode=='lost' and ride.safety then break end
    assert(not ride.safety,mode..' safety '..dt..' gap='..(scene.target.y-y))
    if mode=='leaves' and j>1 then break end
    if scene.thrust and not stationary then break end
   end
   local gap=scene.target.y-y
   if flagged then
    assert(not scene.thrust and not scene.wake and scene.trips==0 and scene.kicks==0 and i==impacts)
    if mode~='leaves' then assert(gap>=.65 and gap<1.02 and ride.kmh==0,'flag '..mode..' gap '..gap) end
    scene.target.x+=5;scene.noEcho=true;scene.backupHit=nil;local pos=y
    go({Z=true},math.ceil(780/dt));assert(y>pos+.5 and not ride.safety and not scene.thrust)
   elseif mode=='ordinary' then
    assert(scene.trips==1 and scene.kicks==1 and gap>=.539 and gap<.79 and ride.bumper.loose)
   elseif mode=='lost' then
    assert(ride.safety and gap>=1.07 and gap<1.4 and not scene.thrust and not scene.wake and scene.kicks==0,'lost gap '..gap)
   elseif stationary or mode=='newEcho' then
    local count=if stationary then 4 else 1
    assert(impacts==i+count and not scene.wake and scene.kicks==0 and not scene.launch and firstThrust.y>=1.85 and firstThrust.y<=3.1 and scene.thrust.y<=3.4 and scene.thrust.z==0)
    if mode=='pinned' then assert(firstThrust.x<0 and math.abs(firstThrust.x)<1 and scene.thrust.x==0) end
    assert(gap>=.839 and gap<.96 and ride.bumper.parked and speed<before*.5,'parked '..gap)
    scene.flow=4;scene.backupHit=nil;go({Z=true},6);assert(impacts==i+count and gap-(scene.target.y-y)<.002)
    scene.target.y+=2;go({Z=true},math.ceil(800/dt));assert(y>origin+3.45 and scene.target.y-y>=.839)
   else
    assert(impacts==i+1 and scene.kicks==0 and not scene.wake and scene.thrust.y>0 and scene.thrust.y<=2.4 and gap>=.619)
    if mode=='reflag' then protected=true end
    scene.backupHit=nil;go({Z=true},10);assert(scene.kicks==0 and not scene.wake and impacts==i+1)
   end
   scene.bounded=nil;scene.gone=nil;scene.backupHit=nil;protected=false;leave();print('PASS 0911 approach',mode,dt,gap)
  end
 end
 for _,dt in ipairs({16,33,50,80}) do
  for _,mode in ipairs({'edge','wall','oncoming','hidden'}) do
   x,y,fixture.px,fixture.py=20,5,20,5
   setup(car,1.89,-.92);fixture.dt=dt;scene.hitZ=.82;local origin=y
   if mode=='oncoming' or mode=='hidden' then scene.target.x=x;scene.target.y=y+4.0;scene.flow=if mode=='hidden' then 0 else -20 end
   scene.real=mode=='wall';go({Z=true},1)
   if mode=='edge' then
    assert(not ride.safety and y>origin and y-origin<=1.011 and not scene.thrust)
    scene.noEcho=true;go({Z=true},3);assert(not ride.safety and not scene.thrust)
   elseif mode=='wall' then assert(ride.safety and y==origin and not scene.thrust)
   elseif mode=='hidden' then
    local check=y;scene.noEcho=true;scene.hidden=true;go({Z=true},1)
    assert(y>check and not ride.safety and not scene.thrust and ride.nearby.lost)
    scene.hidden=false;go({Z=true},1);assert(not scene.thrust and not ride.nearby and ride.freeStep==0)
   else
    for j=1,24 do
     if scene.thrust then break end
     scene.target.y+=scene.flow*dt/1000;go({Z=true},1)
    end
    assert(scene.kicks==0 and not scene.wake and scene.thrust.y<=2.4 and scene.thrust.z==0 and scene.target.y-y>=.619 and scene.target.y-y<1.121,'oncoming '..dt..' '..(scene.target.y-y))
   end
   scene.real=nil;leave();print('PASS 0911 car clearance',mode,dt)
  end
 end
 -- Replay the recorded 6.14 m traffic echo, including a lost handle
 -- before any contact, at the fastest preset and at different frame rates.
 selected=#fleet
 for _,dt in ipairs({16,33,50,80}) do
  for _,mode in ipairs({'lost','stopped','fast','marked'}) do
   x,y,fixture.px,fixture.py=20,5,20,5
   local ped=mode=='marked'
   setup(if ped then passer else car,if ped then 4.10 else 6.14,.03);fixture.dt=dt
   scene.bounded=true;scene.backupHit=not ped;scene.noEcho=not ped;scene.flow=if mode=='fast' then 2 else 0
   local start=y;local i=impacts;protected=ped
   go({Z=true},1);assert(ride.nearby and y>start and speed>3 and not ride.safety and i==impacts)
   if mode=='lost' then scene.gone=true;scene.backupHit=nil end
   for j=1,math.ceil(1500/dt) do
    go({Z=true},1)
    if ride.safety or scene.thrust then break end
   end
   local gap=scene.target.y-y
   if mode=='lost' then assert(ride.safety and gap>=1.07 and gap<1.38 and i==impacts,'lost6 '..dt..' '..gap)
   elseif ped then assert(not ride.safety and gap>=.65 and gap<.68 and i==impacts and scene.trips==0)
   elseif mode=='stopped' then assert(not ride.safety and gap>=.839 and gap<.95 and scene.kicks==0 and not scene.wake and impacts==i+1)
   else assert(not ride.safety and gap>=.619 and gap<.79 and scene.kicks==0 and not scene.wake and impacts==i+1) end
   protected=false;scene.gone=nil;scene.bounded=nil;scene.backupHit=nil;leave();print('PASS 0911 maximum speed',mode,dt,gap)
  end
 end
 selected=#fleet-1
 x,y,fixture.px,fixture.py=table.unpack(resume)
 for _,side in ipairs({-.91,.91}) do
  setup(car,.61,side);go({Z=true},2);assert(not scene.thrust and ride.safety);leave();print('PASS 099 no distant side swipe',side)
 end
 scene.target=nil;scene.loose=nil;scene.live=nil;scene.kicks=0;scene.thrust=nil;scene.noEcho=nil;fixture.dt=nil
 selected=1;h=save
end
-- 094: pure Luau, no device ownership or disabling the native LOOK actions.
do
 -- RC2: bound actions in group 2 only; gameplay camera is motionless.
 for _,dt in ipairs({10,25,50}) do
  for _,dir in ipairs({-1,1}) do
   mounted();fixture.dt=dt;local reads=fixture.groupReads;local msg={};local saved=vise.log
   vise.log=function(m) saved(m);if string.find(m,'ViceGlide: visee entree=',1,true) then table.insert(msg,m) end end
   camTest.yaw=h;camTest.pitch=0;go({bound2_INPUT_LOOK_LR=1},4);assert(fixture.groupReads==reads)
   go({RMB=true},9);assert(ride.aimPoint and fixture.batch and ride.wasAiming);local before=fixture.batch.skel_r_upperarm.rot
   go({RMB=true,bound2_INPUT_LOOK_LR=-dir*.62,bound2_INPUT_LOOK_UD=-dir*.57},math.ceil(1120/dt));hud()
   assert(ride.lookSourceNow=='look2' and fixture.batch and ride.aimPoint and ride.marker)
   assert(dir*ride.viewYaw>.73 and dir*ride.viewPitch>.23 and dir*ride.armYaw>.65 and dir*ride.armPitch>.45)
   assert(math.abs(ride.viewYaw)<=ARC and math.abs(ride.viewPitch)<=VERTICAL and fixture.dot)
   local after=fixture.batch.skel_r_upperarm.rot;assert(math.abs(after.x-before.x)+math.abs(after.y-before.y)>.03)
   assert(#msg==1 and string.find(msg[1],'entree=look2',1,true) and string.find(msg[1],'cible=true',1,true))
   go({RMB=true},math.ceil(2190/dt));assert(ride.lookSourceNow=='-' and string.find(msg[#msg],'entree=- actif=0/',1,true))
   reads=fixture.groupReads;go({RMB=true,phone=true,bound2_INPUT_LOOK_LR=-1},4);go({RMB=true,TAB=true,bound2_INPUT_LOOK_LR=-1},4)
   assert(reads==fixture.groupReads and not fixture.invalidRead);vise.log=saved;fixture.dt=nil;leave()
   reads=fixture.groupReads;go({RMB=true,bound2_INPUT_LOOK_LR=1},8);assert(fixture.groupReads==reads and not render)
   print('PASS RC2 group 2 through camera, arm pose, neutral window and dismount',dt,dir)
  end
 end
 for _,src in ipairs({'pave','stick','jeu','missing','nan','invalid','quiet'}) do
  mounted();go({RMB=true},8);local start=ride.sightYaw;local reads=fixture.groupReads
  local keys={RMB=true,bound2_INPUT_LOOK_LR=1}
  if src=='pave' then keys.NUMPAD7=true elseif src=='stick' then keys.RX=-1 elseif src=='jeu' then keys.raw_INPUT_LOOK_LR=-1
  elseif src=='missing' then keys.noLook2=true elseif src=='nan' then keys.bound2_INPUT_LOOK_LR=0/0
  elseif src=='invalid' then keys.bound2_INPUT_LOOK_LR=10 else keys.bound2_INPUT_LOOK_LR=.00005 end
  go(keys,3)
  if src=='pave' or src=='stick' or src=='jeu' then assert(ride.lookSourceNow==src and ride.sightYaw>start and reads==fixture.groupReads,src)
  else assert(ride.sightYaw==start and ride.lookSourceNow=='-' and fixture.groupReads>reads,src)
   keys.nativeYaw=.13;go(keys,1);assert(ride.lookSourceNow=='rotation-jeu' and math.abs(ride.sightYaw-start-.13)<.001,src) end
  leave();print('PASS RC2 no double counting or lost gameplay rotation',src)
 end
 for _,dt in ipairs({10,25,50}) do
  mounted();fixture.dt=dt;local k1={nativeYaw=-.18,nativePitch=.108};go(k1,61)
  assert(ride.lookSource=='rotation-jeu' and math.abs(ride.viewYaw+.18)<.001 and math.abs(ride.viewPitch-PITCH-.108)<.001)
  k1.RMB=true;go(k1,6);local yaw=ride.sightYaw
  k1.nativeYaw+=.104;k1.nativePitch-=.015;go(k1,1);assert(math.abs(ride.sightYaw-yaw-.104)<.00001)
  local reads=fixture.lookReads;go({phone=true,nativeYaw=.47},5);go({TAB=true,nativeYaw=.66},2);assert(fixture.lookReads==reads)
  go({nativeYaw=.72},33);assert(math.abs(ride.sightYaw-yaw-.104)<.00001)
  go({nativeYaw=0/0},1);go({nativeYaw=1},1);go({nativeYaw=-1},1);go({missingRot=true},3)
  assert(math.abs(ride.sightYaw-yaw-.104)<.00001 and render and fixture.lookBlocks==0)
  fixture.dt=nil;leave();print('PASS passive rotation: no drift, menus ignored, invalid/jump discarded',dt)
 end
 mounted();go({nativeYaw=math.pi-.04},2);local y0=ride.sightYaw
 go({nativeYaw=-math.pi+.04},4);assert(math.abs(ride.sightYaw-y0-.08)<.0001)
 go({nativeYaw=.1,RX=1},2);y0=ride.sightYaw;go({nativeYaw=.3},3);assert(ride.sightYaw==y0)
 go({mirror=true},18);assert(ride.sightYaw==y0);leave();print('PASS wrap, no double count or scripted camera feedback')
 for i=1,3 do
  mounted();go({nativeYaw=.22,RMB=true},4);go({RMB=true,nativeYaw=.25},4);leave()
  local reads=fixture.lookReads;local count=camTest.creates
  go({RMB=true,LMB=true,INPUT_LOOK_LR=1,nativeYaw=-.4},9);go({nativeYaw=.5,NUMPAD7=true},6);go({},3)
  assert(not render and not ride and not rider and reads==fixture.lookReads and count==camTest.creates)
  assert(fixture.bus==0 and fixture.lookBlocks==0 and not fixture.invalidRead,fixture.invalidRead or 'bus/lock')
  print('PASS no mouse bus, LOOK lock or camera read on foot after dismount',i)
 end
 for _,src in ipairs({'pad','keys','group0'}) do
  mounted();go({Z=true},70);local start=ride.h
  for _,side in ipairs({1,-1}) do
   local k2={Z=true}
   if src=='keys' then k2.NUMPAD7=side>0;k2.NUMPAD9=side<0;k2.ADD=side>0;k2.SUBTRACT=side<0
   elseif src=='pad' then k2.RX=-side;k2.RY=side
   else k2.group0_INPUT_LOOK_LR=-side;k2.group0_INPUT_LOOK_UD=-side end
   go(k2,26);assert(math.abs(ride.viewYaw-side*ARC)<.001 and math.abs(ride.viewPitch-side*VERTICAL)<.001 and ride.h==start)
  end
  assert(ride.actual>2.6);leave();print('PASS VISE stick, numpad or group zero at speed: both axes',src)
 end
 local function setup(key,n,dt)
  mounted();fixture.dt=dt or 20;fixture.spec=key;fixture.spend=true;fixture.rounds=n;fixture.timeline={}
  go({LT=true},20)
 end
 local function finish()
  fixture.dt=nil;fixture.interval=nil;fixture.spec=nil;fixture.rounds=nil;fixture.spend=nil;fixture.timeline=nil;leave()
 end
 local fire={RMB=true,LMB=true};local padFire={LT=true,RT=true}
 for _,key in ipairs({0x298D4E30,0x9B877501,0xD1882243,0x58A6DAA2,0x62315124}) do
  setup(key,30);local a=fixture.direct;go(fire,55);local shots=fixture.direct-a
  assert(shots>=5 and shots<=14 and fixture.rounds==30-shots)
  go({RMB=true},15);assert(not ride.burst and fixture.direct==a+shots)
  finish();print('PASS held automatic, consumed clips and immediate release',key,shots)
 end
 for _,key in ipairs({0x362C337E,0xB46F4EFE,0x2E40179C,0x77080F3E,0xDEADBEEF}) do
  setup(key,30);local a=fixture.direct;go(padFire,35);assert(fixture.direct==a+1 and not ride.burst)
  go({LT=true},3);go(padFire,12);assert(fixture.direct==a+2);finish();print('PASS no conversion of single, burst or unknown',key)
 end
 setup(0x298D4E30,30,10);fixture.interval=.15;go(padFire,105);assert(#fixture.timeline>=6 and #fixture.timeline<=7)
 for i=2,#fixture.timeline do assert(fixture.timeline[i]-fixture.timeline[i-1]>=150) end
 finish();print('PASS stick trigger respects tuning field, no double request')
 setup(0x298D4E30,30);fixture.spend=false;local a=fixture.direct;go(fire,45);assert(fixture.direct==a+1 and not ride.burst and ride.suppress)
 finish();print('PASS unconfirmed first request never repeated')
 for _,bad in ipairs({'TAB','phone','swap','unarmed','air','spec','faded','noSpec','scoped','R','noGuid'}) do
  setup(0x9B877501,30);go(fire,2);local a=fixture.direct
  local f={RMB=true,LMB=true};f[bad]=if bad=='spec' then 0x362C337E else true
  go(f,14);go(fire,19);assert(fixture.direct==a and not ride.burst,bad);finish();print('PASS automatic interrupted, no deferred shot',bad)
 end
 setup(0x298D4E30,30);go(fire,2);a=fixture.direct;go({RMB=true,LMB=true,shot=true},13)
 assert(fixture.direct==a);go(fire,9);assert(fixture.direct>a);go({LMB=true},2);a=fixture.direct;go(fire,20);assert(fixture.direct==a)
 finish();print('PASS no duplicate during native fire and no re-arm after aim release')
 for _,release in ipairs({false,true}) do
  setup(0x298D4E30,2);a=fixture.direct;local jobs=fixture.refills;go(fire,15)
  assert(ride.magazine and fixture.direct==a+2 and fixture.rounds==0)
  local during={LT=true,RT=not release,notReady=true};go(during,74)
  assert(fixture.refills==jobs+1 and fixture.direct==a+2);fixture.rounds=30;go(during,26)
  assert(not ride.magazine);if release then assert(fixture.direct==a+2) else assert(fixture.direct>=a+5) end
  finish();print('PASS automatic reload, continue only if still held',release)
 end
end
-- 092: the free camera must move before first aim, without a weapon.
for _,device in ipairs({'pad','mouse','fallback'}) do
 for _,v in ipairs({0,25}) do
  mounted();if v>0 then go({Z=true},70) end
  local start=fixture.direct;local created=camTest.creates;local oldH=ride.h
  local function sweep(sign)
   local keys={Z=v>0}
   if device=='pad' then keys.RX=-sign;keys.RY=sign;keys.INPUT_LOOK_LR=sign;keys.INPUT_LOOK_UD=sign
   elseif device=='mouse' then keys.INPUT_LOOK_LR=-sign;keys.INPUT_LOOK_UD=-sign
   else keys.raw_INPUT_LOOK_LR=-sign;keys.raw_INPUT_LOOK_UD=-sign end
   return keys
  end
  for _,sign in ipairs({1,-1}) do
   go(sweep(sign),32)
   assert(not ride.gun and not ride.marker and not ride.aimPoint and not ride.wasAiming)
   assert(math.abs(deltaAngle(camTest.yaw-ride.h)-sign*math.rad(45))<.00001 and math.abs(camTest.pitch-sign*math.rad(15))<.00001)
   assert(ride.lastTop==sign and ride.lastEdge==sign and camTest.creates==created and render and ride.camGood)
   assert(ride.h==oldH and math.abs(speed*3.6-v)<.01 and fixture.direct==start)
   local yc,pc=camTest.yaw,camTest.pitch
   go({Z=v>0},25);assert(math.abs(yc-camTest.yaw)<.00001 and math.abs(pc-camTest.pitch)<.00001)
   go(sweep(-sign),1);assert((camTest.yaw-yc)*sign<0 and (camTest.pitch-pc)*sign<0)
  end
  leave();print('PASS independent 90 x 30 free look both stops hold reverse',device,v)
 end
end
do
 mounted();local orig=h;local presses=fixture.direct
 go({RX=-.23,RY=.24},9);go({},18)
 local start=deltaAngle(camTest.yaw-ride.h);local pitch0=camTest.pitch
 assert(start>.18 and start<.7 and pitch0>.02 and pitch0<.19)
 go({LT=true},9);assert(ride.aimPoint and math.abs(ride.viewYaw-start)<.00001 and math.abs(camTest.pitch-pitch0)<.00001)
 go({LT=true,RY=-.4,RX=.43},4);go({LT=true},16);local pitch1=camTest.pitch;local yaw1=ride.viewYaw
 assert(yaw1<start and pitch1<pitch0);go({},38);assert(not ride.gun and math.abs(ride.viewYaw-yaw1)<.00001 and math.abs(camTest.pitch-pitch1)<.00001)
 go({NUMPAD0=true},2);go({Q=true},70);assert(ride.closeView and math.abs(deltaAngle(camTest.yaw-ride.h)-yaw1)<.00001 and math.abs(camTest.pitch-pitch1)<.00001)
 go({RX=-.22,RY=.44},3);assert(ride.viewYaw>yaw1 and camTest.pitch>pitch1 and fixture.direct==presses)
 leave();h=orig;print('PASS keep chosen angle across aim, release, weapon exit, framing and steering')
end
do
 mounted();go({INPUT_LOOK_LR=-.19,INPUT_LOOK_UD=-.21},5);go({},21)
 local yaw0,tilt0,blocks=ride.viewYaw,ride.viewPitch,fixture.lookBlocks
 for _,button in ipairs({'phone','TAB','LB'}) do
  go({[button]=true,RX=1,RY=-1,INPUT_LOOK_UD=1},12)
  assert(math.abs(yaw0-ride.viewYaw)<.00001 and math.abs(tilt0-ride.viewPitch)<.00001 and blocks==fixture.lookBlocks)
 end
 go({RX=1,RY=-1},3);assert(fixture.lookBlocks==blocks);go({RX=1,RY=-1},6);assert(ride.viewYaw<yaw0 and ride.viewPitch<tilt0)
 leave();print('PASS phone and wheel keep axes, grace then free look resumes')
end
for _,side in ipairs({-1,1}) do
 mounted();go({RY=side},26);local limit=side*math.rad(15)
 assert(math.abs(camTest.pitch-limit)<.00001)
 go({LT=true},6);assert(math.abs(camTest.pitch-limit)<.00001 and math.abs(ride.sightPitch-limit)<.00001)
 go({LT=true,RY=side},14);local before=ride.sightPitch;assert(math.abs(camTest.pitch-limit)<.00001)
 go({LT=true,RY=-side*.31},1);assert(side*(camTest.pitch-limit)<0 and side*(before-ride.sightPitch)>0 and math.abs(before-ride.sightPitch)<.04)
 go({LT=true,RY=-side},31);assert(math.abs(camTest.pitch+limit)<.00001 and ride.aimPoint)
 leave();print('PASS anchored vertical stop in aim, immediate reversal without reticle jump',side)
end
do
 mounted();local heading0=h;go({RX=.11},15);assert(ride.viewYaw<-.16 and ride.h==heading0 and not ride.gun)
 local held=ride.sightYaw;go({RX=-.025,RY=.018},24);assert(ride.sightYaw==held and math.abs(ride.viewYaw-held)<.00001)
 leave();print('PASS low stick input after SDK dead zone, ignore neutral jitter')
end
-- 091: reproduce the exact two 090 traces. The game updates the HUD but
-- keeps READY false indefinitely, even across a release of aim. A request
-- is not proof of a hit: do not inject a shot or ammo change for that click.
for _,capacity in ipairs({8,30}) do
 for _,v in ipairs({0,25}) do
  mounted();if v>0 then go({Z=true},70) end
  local start=fixture.direct;local jobs=fixture.refills;local tries=fixture.reloads
  local reselects=fixture.redraw or 0;local creates=camTest.creates
  local clips=#fixture.plays;local det=fixture.detaches
  fixture.rounds=1;go({Z=v>0,RMB=true},9);go({Z=v>0,RMB=true,LMB=true},1)
  assert(fixture.direct==start+1)
  fixture.rounds=0;go({Z=v>0,shot=true,notReady=true},1)
  go({Z=v>0,notReady=true},28);assert(ride.magazine and ride.magazine.sent)
  fixture.rounds=capacity;go({Z=v>0,notReady=true},4)
  assert(not ride.magazine and not ride.reloadFault and fixture.redraw==reselects+1)
  assert(fixture.direct==start+1 and fixture.refills==jobs+1 and fixture.reloads==tries)
  if capacity==8 then go({Z=v>0,notReady=true},26);assert(not ride.gun) end
  go({Z=v>0,RMB=true,notReady=true},8);go({Z=v>0,RMB=true,notReady=true,R=true},1)
  assert(not ride.magazine and ride.loadedClip.blocked)
  go({Z=v>0,RMB=true,notReady=true},2)
  local click=if v>0 then {Z=true,LT=true,RT=true,notReady=true} else {RMB=true,LMB=true,notReady=true}
  go(click,1);assert(fixture.direct==start+2 and ride.requestShot.count==capacity and not ride.shot)
  go(click,20);assert(fixture.direct==start+2 and not ride.requestShot and not ride.shot)
  assert(fixture.redraw==reselects+1 and fixture.rounds==capacity and attached and #fixture.plays==clips and fixture.detaches==det)
  assert(render and camTest.creates==creates and math.abs(speed*3.6-v)<.01)
  go({Z=v>0,RMB=true},6);assert(not ride.loadedClip.blocked)
  go(click,5);assert(fixture.direct==start+2)
  leave();fixture.rounds=nil;print('PASS confirmed refill, latched false READY, fresh click only, normal guard resumes',capacity,v)
 end
end
for _,bad in ipairs({'swap','noGuid','loading','phone','air','TAB','unarmed','faded','shot'}) do
 mounted();local sent=fixture.direct;local redraw=fixture.redraw
 fixture.rounds=0;go({RMB=true,notReady=true},28);assert(ride.magazine.sent)
 fixture.rounds=8;go({RMB=true,LMB=true,notReady=true},10)
 assert(ride.loadedClip.blocked and fixture.redraw==redraw+1 and fixture.direct==sent)
 go({RMB=true,notReady=true},1);go({RMB=true,LMB=true,notReady=true,[bad]=true},5)
 assert(fixture.direct==sent);leave();fixture.rounds=nil
end
print('PASS no post-reload dispatch with changed weapon, unknown clip, takeover, loading, air, fading or held input')
local beforeHeading=h;mounted();local left=camTest.creates
for i=1,380 do
 local aim=i%89<72;local window=i%53
 local keys={RMB=aim,INPUT_LOOK_LR=if i%120<60 then 1 else -1,INPUT_LOOK_UD=if i%70<35 then .7 else -.6,
    NUMPAD0=i%69==30,scoped=window<7,loading=window>=7 and window<=16,TAB=window>=32 and window<37,Q=i<230,D=i>=230}
 local had=render;frame(keys,({8,16,30,50,80})[i%5+1]);assert(ride)
 if keys.TAB or ride.time<(ride.wheelCam or 0) then
  assert(not render and not ride.cam and not fixture.batch and camTest.creates==left);continue
 end
 if not had then left+=1 end
 assert(render and (not had or ride.camGood) and camTest.creates==left)
 assert(math.abs(deltaAngle(camTest.yaw-ride.h))<=math.rad(45)+.00001 and math.abs(camTest.pitch)<=math.rad(15)+.00001)
end
leave();h=beforeHeading;print('PASS continuous camera through turns, aim, scope and reload; one handoff per selection at variable frame times')
mounted();local foreign=fixture.direct;go({RMB=true},5);camTest.other=true;go({RMB=true,LMB=true},3)
assert(render and not ride.cam and fixture.direct==foreign);camTest.other=false;render=false;go({RMB=true},4);assert(render and ride.camGood)
camTest.cut=true;go({RMB=true,LMB=true},2);assert(not render and not ride.cam and fixture.direct==foreign);camTest.cut=false;leave()
print('PASS no shot and no camera takeover during another view or a cutscene')
-- Sweep through a wrapped world heading under both camera presets.
for _,sign in ipairs({1,-1}) do
 local prior=h;h=sign*(math.pi-.04);mounted();local creates=camTest.creates
 go({NUMPAD0=true},1)
 go({RMB=true,INPUT_LOOK_LR=-sign},24);assert(ride.lastEdge==sign and camTest.creates==creates and render)
 local expected=camTest.yaw;camTest.readYaw=expected-sign*2*math.pi
 go({RMB=true,INPUT_LOOK_LR=-sign},4);assert(ride.aimPoint and ride.marker and ride.marker[3] and math.abs(ride.armYaw)<=ARC)
 camTest.readYaw=nil;go({RMB=true,INPUT_LOOK_LR=sign},38)
 assert(ride.lastEdge==-sign and ride.camGood and ride.aimPoint and ride.marker and ride.marker[3]);leave();h=prior
 print('PASS wrap of world heading, continuous control with both stops and reversal',sign)
end
-- 091: last live cartridge, simulated engine outcomes, explicit read-back.
for _,v in ipairs({0,25}) do
 mounted();if v>0 then go({Z=true},70) end
 local sent=fixture.direct;local jobs=fixture.refills;local tries=fixture.reloads
 local clips=#fixture.plays;local det=fixture.detaches
 camTest.yaw=h;camTest.pitch=0;fixture.rounds=1
 go({Z=v>0,RMB=true},9);go({Z=v>0,RMB=true,LMB=true},1)
 assert(fixture.direct==sent+1)
 fixture.rounds=0;go({Z=v>0,shot=true,notReady=true},1);go({Z=v>0,notReady=true},4)
 assert(ride.magazine and ride.gun and fixture.reloads==tries)
 go({Z=v>0,notReady=true},24);assert(fixture.refills==jobs+1 and ride.magazine.sent)
 fixture.rounds=15;go({Z=v>0},3);assert(not ride.magazine and not ride.reloadFault and fixture.direct==sent+1)
 go({Z=v>0,RMB=true},3);go({Z=v>0,RMB=true,LMB=true},1);assert(fixture.direct==sent+2)
 assert(attached and #fixture.plays==clips and fixture.detaches==det and math.abs(speed*3.6-v)<.01)
 leave();fixture.rounds=nil;print('PASS last shot, release, empty and not ready -> GUID without extra task, read-back, next click',v)
end
for _,keyName in ipairs({'R','B','INPUT_RELOAD'}) do
 mounted();local jobs=fixture.refills;local tries=fixture.reloads
 fixture.rounds=5;go({[keyName]=true},5);assert(ride.magazine and fixture.reloads==tries)
 go({[keyName]=true,loading=true},29);assert(ride.magazine and fixture.refills==jobs)
 fixture.rounds=13;go({[keyName]=true},16);assert(not ride.magazine and fixture.reloads==tries and fixture.refills==jobs)
 leave();fixture.rounds=nil;print('PASS observed manual reload on edge, no duplicate task or GUID',keyName)
end
for _,mode in ipairs({'swap','TAB','phone','unarmed','faded','noGuid'}) do
 mounted();local jobs=fixture.refills;fixture.rounds=0;go({RMB=true,notReady=true},6);assert(ride.magazine)
 go({[mode]=true},3);go({},30);assert(not ride.magazine and not ride.reloadFault and fixture.refills==jobs)
 leave();fixture.rounds=nil
end
print('PASS abort queued reload on weapon/menu/visibility/GUID changes')
mounted();local tries=fixture.reloads;local jobs=fixture.refills;local sent=fixture.direct
fixture.rounds=0;go({RMB=true,LMB=true,notReady=true},150)
assert(not ride.magazine and ride.dryId and fixture.reloads==tries and fixture.refills==jobs+1 and fixture.direct==sent)
go({R=true},1);assert(ride.magazine and fixture.reloads==tries);fixture.rounds=9;go({RMB=true,LMB=true},7)
assert(not ride.magazine and fixture.direct==sent);go({RMB=true},1);go({RMB=true,LMB=true},1);assert(fixture.direct==sent+1)
leave();fixture.rounds=nil;print('PASS no-reserve timeout, manual retry, no automatic shot on held trigger')
mounted();jobs=fixture.refills;go({RMB=true,empty=true,notReady=true},4);assert(ride.magazine);leave();go({},30);assert(fixture.refills==jobs);print('PASS dismount cancels GUID request')
-- Feed back alternating camera errors for two seconds per side. Input alone
-- must determine the stop; release there may settle but never switch direction.
for _,interval in ipairs({16,22,33,50}) do
 mounted();fixture.dt=interval;camTest.yaw=h;camTest.pitch=0;go({RMB=true},2)
 for _,sign in ipairs({1,-1}) do
  local prev=ride.viewYaw or 0
  for i=1,math.ceil(2200/interval) do
   camTest.readYaw=h+prev+((i%2==0) and -.026 or .026)
   go({INPUT_LOOK_LR=-sign,RMB=true},1)
   local curr=(camTest.yaw-h)
   assert(sign*(curr-prev)>=-.00001 and math.abs(curr)<=math.pi*.25+.00001)
   prev=curr
  end
  assert(math.abs(ride.sightYaw-sign*math.pi*.25)<.00001)
  for i=1,15 do
   camTest.readYaw=h+prev+((i%2==0) and -.026 or .026);go({RMB=true},1)
   assert(math.abs((camTest.yaw-h)-prev)<.00001 and ride.aimPoint)
  end
  go({INPUT_LOOK_LR=sign,RMB=true},1);assert(((camTest.yaw-h)-prev)*sign<0)
 end
 camTest.readYaw=nil;local calls=fixture.lookBlocks;go({LT=true,scoped=true,RX=.6},5)
 assert(fixture.lookBlocks==0 and calls==0 and ride.sightYaw and render and ride.camGood);calls=fixture.lookBlocks
 go({TAB=true},5);assert(fixture.lookBlocks==calls);fixture.dt=nil;leave();print('PASS stable both edges with alternating rendered error, immediate reversal, locked even on scope and TAB',interval)
end
-- Replay the observed condition: RMB, ready=true, air=false, scoped=false,
-- no shot injected. Only VALIDATE the request, never invent a hit or fired event.
for _,v in ipairs({0,25}) do
 mounted();if v>0 then go({Z=true},70) end
 local sent=fixture.direct;local clips=#fixture.plays;local turn=fixture.detaches
 camTest.yaw=h;camTest.pitch=0;go({Z=v>0,RMB=true},9);hud();assert(fixture.dot and ride.marker and ride.aimPoint)
 local x0,y0=fixture.dot[1],fixture.dot[2];local old=fixture.batch.skel_r_upperarm.rot
 go({Z=v>0,RMB=true,INPUT_LOOK_LR=.68,INPUT_LOOK_UD=-.42},6);hud()
 assert(ride.armYaw<-.17 and ride.armPitch>.12 and fixture.dot[1]>x0+15 and fixture.dot[2]<y0-12)
 assert(math.abs(old.x-fixture.batch.skel_r_upperarm.rot.x)+math.abs(old.y-fixture.batch.skel_r_upperarm.rot.y)>.035)
 go({Z=v>0,RMB=true,LMB=true,INPUT_ATTACK=true},10)
 assert(fixture.direct==sent+1 and not ride.shot and not ride.scope and ride.checked and attached)
 assert((fixture.target[2]-ride.y)*math.cos(h)-(fixture.target[1]-ride.x)*math.sin(h)>0 and #fixture.plays==clips and fixture.detaches==turn)
 go({Z=v>0,LT=true},5);go({Z=v>0,LT=true,RT=true},1);go({Z=v>0,LT=true},4)
 assert(fixture.direct==sent+2 and math.abs(speed*3.6-v)<.01 and not ride.requestShot)
 go({Z=v>0},1);assert(not ride.marker and not ride.aimPoint and not fixture.batch)
 leave();print('PASS owned view + raw look moves dot and dominant hand; one request each mouse/pad, no fake shot',v)
end
mounted();camTest.pitch=0;camTest.yaw=h;go({LT=true},7);go({LT=true,RX=-.65,RY=-.4},9)
assert(ride.armYaw>.15 and ride.armPitch<-.11)
for _,side in ipairs({-1,1}) do
 camTest.yaw=h+side*.79;camTest.pitch=side*.56;go({RMB=true,INPUT_LOOK_LR=-side,INPUT_LOOK_UD=-side},18)
 assert(ride.aimPoint and math.abs(ride.armYaw)<=math.pi/4+.00001 and math.abs(ride.armPitch)<=math.rad(32)+.0001)
 local tx,ty=ride.aimPoint[1]-ride.x,ride.aimPoint[2]-ride.y
 local f=-tx*math.sin(h)+ty*math.cos(h);local cross=tx*math.cos(h)+ty*math.sin(h)
 assert(f>.72 and math.abs(cross)<=f+.0001 and side*ride.armYaw>.74 and side*ride.armPitch>.51)
 assert(math.abs((camTest.yaw-h)-side*math.rad(45))<.0001 and math.abs(camTest.pitch-side*math.rad(15))<.0001,string.format('actual deg H %.6f V %.6f side %d dt %f',math.deg(camTest.yaw-h),math.deg(camTest.pitch),side,fixture.dt or 50))
end
local tries=fixture.direct;camTest.readYaw=h+math.pi;go({RMB=true,LMB=true},7);assert(ride.aimPoint==nil and fixture.direct==tries)
camTest.readYaw=nil;go({RMB=true,LMB=true},6);assert(fixture.direct==tries);leave();print('PASS right stick input, both boundaries, reject behind and no late shot')
for _,mode in ipairs({'faded','empty','air','loading','notReady','unarmed','phone','scoped','shot','TAB'}) do
 mounted();local sent=fixture.direct;go({RMB=true,LMB=true,[mode]=true},8);go({RMB=true},4);assert(fixture.direct==sent);leave()
end
print('PASS no unscoped dispatch during transitions, native shooting, wheel, reload, empty, phone, air or disabled weapon')
mounted();local sent=fixture.direct;go({LMB=true},9);assert(fixture.direct==sent);go({RMB=true},8);go({RMB=true,LMB=true,noGuid=true},5);assert(fixture.direct==sent+1);leave();print('PASS no blind shot, GUID unavailable never writes ammo')
mounted();scene.armed=true;camTest.pitch=0;camTest.yaw=h;go({RMB=true},15);assert(ride.wristFix and fixture.batch.skel_r_hand and not fixture.batch.skel_l_hand);scene.armed=nil;leave();print('PASS grip feedback on stable weapon; no left arm override')
for _,v in ipairs({0,25}) do
 mounted();if v>0 then go({Z=true},70) end
 local original=fixture.clip;local det=fixture.detaches;local stops=fixture.stops;local count=#fixture.plays
 go({RMB=true,Z=v>0},32);assert(ride.aimNote and ride.checked and ride.clip==original and fixture.batch and ride.armOwned)
 local q=fixture.batch.skel_r_upperarm.rot;camTest.yaw=h+.41;camTest.pitch=.36
 go({RMB=true,scoped=true,Z=v>0,LMB=true,shot=true,INPUT_LOOK_LR=-.5,INPUT_LOOK_UD=-.36},8);assert(ride.scope and ride.shot and ride.checked and fixture.batch)
 local d=fixture.batch.skel_r_upperarm.rot;assert(math.abs(q.x-d.x)+math.abs(q.y-d.y)+math.abs(q.z-d.z)>.05)
 go({RMB=true,scoped=true,Z=v>0,R=true,loading=true},28);assert(ride.clip==original and ride.checked and attached and fixture.detaches==det and fixture.stops==stops and #fixture.plays==count and not fixture.batch)
 go({Z=v>0},34);assert(ride.checked and not ride.gun and not fixture.batch and fixture.clip==original and #fixture.plays==count);leave();print('PASS arm rotations change with camera, no STOP or PLAY on aim/shot/reload/release',v)
end
mounted();go({RMB=true,unarmed=true},10);assert(not fixture.batch and ride.checked);go({RMB=true},9);assert(fixture.batch);go({TAB=true},1);assert(not fixture.batch and ride.checked);leave();print('PASS unarmed and weapon wheel keep resting arms')
mounted();go({RMB=true},9);assert(fixture.batch);fixture.air087=true;go({RMB=true},4);assert(not rider and not fixture.batch and not attached and not quarantine);fixture.air087=nil;print('PASS actual 087 off-axis coordinates release safely')
mounted();fixture.air086=true;go({RMB=true,scoped=true},4);assert(not rider and not fixture.batch and not attached and not quarantine);fixture.air086=nil;print('PASS measured 086 off-axis pose stops safely')








for _,v in ipairs({14.9,22.6,25}) do
 mounted();go({Z=true},70);local beforeShot=fixture.detaches;scene.armed=true;scene.hitRider=true;scene.cleanUpper=true
 fixture.dt=17;speed=v/3.6
 go({Z=true,RMB=true,scoped=true,LMB=true,shot=true},44)
 assert(ride.selfNoted and not ride.safety and speed>=v/3.6 and ride.actual>3.9 and fixture.detaches==beforeShot and attached and ride.checked and ride.shot)
 scene.cleanUpper=nil;go({Z=true,RMB=true,scoped=true},10);assert(ride.weaponProbe and not ride.safety and speed>=v/3.6)
 scene.car=true;go({Z=true,RMB=true,scoped=true},2);assert(speed==0 and ride.safety and ride.contact.kind=='vehicule' and attached and fixture.detaches==beforeShot)
 scene.car=nil;scene.hitRider=nil;scene.armed=nil;fixture.dt=nil;go({RMB=true,scoped=true},25);assert(ride.clip=='support' and ride.checked and attached);leave();print('PASS replay third probe self and simultaneous vehicle',v)
end
mounted();local beforeStop=fixture.detaches;go({RMB=true,scoped=true,LMB=true,shot=true},20);assert(ride.shot and attached and fixture.detaches==beforeStop and ride.clip=='support' and ride.checked and fixture.batch);go({RMB=true,scoped=true,Z=true},40);assert(ride.clip=='glide' and ride.checked and fixture.detaches==beforeStop);leave();print('PASS stationary shot then acceleration without detach')
for _,v in ipairs({0,25}) do
 mounted();if v>0 then go({Z=true},70) end
 go({RMB=true,scoped=true,Z=v>0},6);assert(fixture.batch);fixture.air085=true
 go({RMB=true,scoped=true,Z=v>0},4);assert(not rider and not fixture.batch and not attached and not quarantine);fixture.air085=nil;print('PASS measured 085 inverted feet stop with arm cleanup',v)
end





mounted();go({Z=true},70);go({Z=true,RMB=true,scoped=true},4);assert(scene.front>.38);scene.gear=true;go({Z=true,RMB=true,scoped=true,LMB=true,shot=true},8);assert(ride.gear==gear and ride.extraProbe==gear and speed==25/3.6 and ride.actual>0 and not ride.safety)
scene.obscured=true;go({Z=true,RMB=true,scoped=true},3);assert(ride.safety and speed==0 and ride.lastBlock==crate);scene.gear=nil;scene.obscured=nil;leave();print('PASS linked object excludes only gear and checks behind')
mounted();go({Z=true},70);go({Z=true,RMB=true,scoped=true},4);scene.real=true;go({Z=true,RMB=true,scoped=true,LMB=true,shot=true},3);assert(ride.safety and speed==0 and ride.lastBlock==crate);scene.real=nil;leave();print('PASS unknown object still brakes during shooting')
mounted();local head=h;go({Z=true,Q=true},30);assert(speed>0 and h>head and ride.clip=='glide');head=h;go({D=true,Z=true},25);assert(h<head and speed>5)
go({S=true,Z=true},38);assert(speed==0);go({},30);assert(ride.checked and ride.clip=='support');head=h;go({W=true,A=true},42);assert(h>head and speed>4);leave()
print('PASS ZQSD + WASD, brake priority, rest')
go({LS=true,LB=true,DPAD_LEFT=true},3);assert(not rider);go({},1)
go({LS=true,DPAD_LEFT=true},23);assert(ride.checked and attached);go({LX=.11,LY=.10},15);assert(speed==0);head=h
go({LX=-.45,LY=.58},80);assert(h>head and speed>3 and speed<4);head=h;go({LX=1,LY=1},60);assert(h<head and speed==25/3.6);go({LY=-1},55);assert(speed==0 and ride.checked)
go({LS=true,DPAD_LEFT=true},2);assert(not rider);go({},2);print('PASS pad mount chord, no LB conflict, deadzone, analog speed, left right and brake')
mounted();go({TAB=true},20);assert(ride.gun and attached and fixture.clip=='support' and fixture.owned and not fixture.batch and not locked and not render and fixture.enabled.INPUT_OPEN_WHEEL_MENU and fixture.enabled.INPUT_SELECT_WEAPON and fixture.writes==0)
go({},26);assert(not ride.gun and attached and ride.checked and render and ride.clip=='support' and not fixture.batch);print('PASS weapon wheel stationary and automatic restore')
go({RMB=true},2);go({RMB=true,LMB=true,scoped=true,shot=true},6);assert(ride.gun and ride.shot and ride.scope and fixture.enabled.INPUT_ATTACK and fixture.enabled.INPUT_AIM)
go({R=true},1);go({loading=true},48);assert(ride.gun and ride.loading and fixture.enabled.INPUT_RELOAD);go({},25);assert(ride.checked and attached and render);leave()
print('PASS aim shot reload observation and release timing')
mounted();go({Z=true},50);old=c;go({LY=1,LB=true},10);assert(ride.gun and not render and attached and ride.carried and c>old);old=c;head=h
go({LT=true,RT=true,LX=.4,LY=1},25);assert(c>old and h<head and speed>2.8 and fixture.writes==0 and fixture.motion==0 and ride.actual>2.65 and ride.gun and render)
go({LY=1},54);assert(ride.checked and attached and ride.clip=='glide' and speed==25/3.6 and render)
go({B=true},2);assert(ride.action=='recharge' and ride.gun);leave();print('PASS running pad wheel, aim, fire, steer, glide recovery, unload')
mounted();go({Z=true},26);go({LMB=true,Z=true},6);wall=true;go({LMB=true,Z=true},6);assert(speed==0 and ride.safety and ride.gun);local writes=fixture.writes;go({LMB=true,Z=true},4);assert(speed==0 and writes==fixture.writes);wall=false;go({},30);assert(ride.checked);leave();print('PASS obstacle brake in native mode')
mounted();go({INPUT_SELECT_WEAPON=true},2);assert(ride.gun);fixture.dx=1.2;writes=fixture.writes;go({Z=true,LT=true},1);assert(not rider and writes==fixture.writes and not locked and not attached);fixture.dx=nil;print('PASS native action and no snapping distant player')
mounted();go({NUMPAD0=true},1);go({RT=true},2);go({},32);assert(ride.checked and ride.closeView and ride.camGood and render);go({LB=true},1);unload('reload');assert(not fixture.owned and not rider and not attached and not render and not locked);print('PASS manual camera preference and gun reload cleanup')
mounted();go({RMB=true},4);fixture.bad='T';go({},27);assert(not rider and not quarantine and not fixture.owned);fixture.bad=nil;print('PASS invalid restore dismount without losing 079')
mounted();go({RMB=true,scoped=true},10);assert(ride.clip=='support' and ride.checked and attached and fixture.batch and not locked)
local sent=fixture.fires;go({RMB=true,scoped=true,LMB=true},9);assert(fixture.fires==sent+1);go({RMB=true,scoped=true},1);go({RMB=true,scoped=true,LMB=true,INPUT_ATTACK=true},6);assert(fixture.fires==sent+1)
go({RMB=true,scoped=true},1);go({RMB=true,scoped=true,LMB=true,shot=true},2);go({RMB=true,scoped=true,LMB=true},3);assert(fixture.fires==sent+1);leave();assert(not fixture.batch);print('PASS one missing click relay; no duplicate of native press/shot')
mounted();go({LT=true,scoped=true},9);sent=fixture.fires;go({RT=true,LT=true,scoped=true,air=true},2);go({RT=true,LT=true,scoped=true,notReady=true},2);go({RT=true,LT=true,scoped=true,unarmed=true},2);assert(fixture.fires==sent);go({RT=true,LT=true,scoped=true},3);assert(fixture.fires==sent+1);leave();print('PASS held pad trigger after landing and readiness')
mounted();sent=fixture.fires;go({TAB=true,LMB=true,scoped=true},10);go({LMB=true,scoped=true},9);assert(fixture.fires==sent);go({RMB=true},2);go({LMB=true,scoped=true,loading=true},2);go({LMB=true,scoped=true},6);assert(fixture.fires==sent);go({RMB=true},2);go({LMB=true,scoped=true,notReady=true},1);go({RMB=true,scoped=true},8);assert(fixture.fires==sent);leave();print('PASS no wheel, reload or released click relay')
mounted();go({Z=true},50);fixture.height=1.074;go({Z=true,RMB=true},12);assert(ride.clip and fixture.batch and ride.checked and fixture.batch and not locked);old=c;go({Z=true},54);assert(c>=old+49 and not fixture.batch and attached and ride.checked and locked and speed==25/3.6);fixture.height=nil;leave();print('PASS continuous 079 glide, ankles checked, no reattachment stall')
mounted();go({RMB=true},10);go({Z=true,RMB=true,scoped=true},22);assert(ride.clip and fixture.batch and ride.dict==FIT);go({S=true,RMB=true,scoped=true},36);assert(speed==0 and ride.clip=='support' and ride.checked and fixture.batch);unload('reload');assert(not fixture.batch and not rider);print('PASS arms only, grounded push-off and landing, TTL cleanup')
for _,fault in ipairs({'fkRefuse','noAPI'}) do mounted();fixture[fault]=true;go({RMB=true},12);assert(ride.gun and ride.armFault and not fixture.batch and ride.clip=='support' and ride.checked);go({},25);assert(ride.checked and not quarantine);fixture[fault]=nil;leave();print('PASS arm API failure keeps 079: '..fault) end
mounted();go({Z=true},70);assert(speed==25/3.6);fixture.dt=20;fixture.vz=.041
local det=fixture.detaches
for i=1,55 do
 local prev=speed;local ox,oy=x,y;go({Z=true,RMB=true,scoped=true},1)
 assert(ride and ride.gun and attached and ride.carried and speed<=prev+.0001 and speed>=prev-.14)
 assert(math.sqrt((x-ox)^2+(y-oy)^2)>.053 and fixture.detaches==det and render and not locked and fixture.batch and ride.clip)
end
assert(speed==25/3.6 and fixture.writes==0 and fixture.motion==0 and ride.actual>2.7)
go({Z=true,RMB=true,scoped=true,LMB=true,INPUT_ATTACK=true,shot=true},2);assert(ride.shot and ride.scope and ride.actual>2.7)
fixture.dt=nil;fixture.vz=nil;leave();assert(fixture.vx==0 and fixture.vy==0);print('PASS 50fps RMB with zero engine velocity: every frame moves, no detach, XY confirms travel')
mounted();go({W=true,RMB=true,LMB=true,notReady=true},38);assert(speed>4 and ride.actual>3);go({W=true,RMB=true,scoped=true},32);assert(speed==25/3.6);go({W=true},56);assert(ride.checked and speed==25/3.6);leave();print('PASS no artificial slow when weapon unready')
mounted();go({W=true},52);go({RMB=true,Z=true,scoped=true},8);local sx,sy=x,y;attached=false;go({RMB=true,Z=true,scoped=true},1);assert(not rider and x==sx and y==sy and fixture.writes==0 and not fixture.batch);print('PASS attachment loss stops before next commanded displacement')
mounted();go({Z=true},75);det=fixture.detaches;go({RMB=true,scoped=true},15);assert(ride.carried and attached and ride.actual>2.6 and fixture.detaches==det);go({RMB=true,S=true,scoped=true},32);assert(ride.gun and speed==0 and attached and ride.carried and fixture.detaches==det);go({RMB=true,scoped=true},19);assert(ride.clip=='support' and ride.checked);go({RMB=true,scoped=true,Z=true},28);assert(ride.carried and attached and ride.actual>2);leave();print('PASS release Z during right click coasts, brake to stationary aim then restart')
mounted();go({W=true},60);det=fixture.detaches;go({W=true,RMB=true},25);assert(ride.aimNote and attached and ride.actual>2.6 and fixture.detaches==det);go({W=true},32);assert(attached and ride.checked and not ride.gun and fixture.detaches==det);leave();print('PASS no forced stop on missing aim confirmation or release')
mounted();go({NUMPAD8=true},60);det=fixture.detaches;go({NUMPAD8=true,RMB=true,scoped=true},25);sent=fixture.fires;go({NUMPAD8=true,RMB=true,scoped=true,LMB=true},8);assert(fixture.fires==sent+1 and attached and fixture.detaches==det and ride.actual>2.6);leave();print('PASS numpad carry and single click bridge while attached')
mounted();fixture.groundIK=true;go({W=true},50);go({W=true,RMB=true,scoped=true},32);assert(ride.checked and fixture.batch and fixture.ik==1 and speed==25/3.6);go({Z=true},26);assert(fixture.ik==1 and not fixture.batch and ride.checked);leave();print('PASS rolling pose no longer uses rejected 083 ground FK')
mounted();fixture.rejectIK=true;go({RMB=true,scoped=true},35);assert(ride.clip=='support' and ride.checked and fixture.ik==1 and fixture.batch);leave();fixture.rejectIK=nil;fixture.groundIK=nil;print('PASS support measured right foot down without IK')
mounted();go({W=true},50);go({Z=true,RMB=true},18);fixture.bad='aim';go({Z=true},17);assert(ride and ride.returning and not ride.checked);fixture.bad=nil;go({Z=true},7);assert(ride and not ride.returning and ride.checked);leave();print('PASS delayed arm return with feet on target')
mounted();go({Z=true},70);go({Z=true,RMB=true,scoped=true},2);scene.armed=true;go({Z=true,RMB=true,scoped=true,LMB=true,shot=true},40);assert(speed==25/3.6 and ride.weaponProbe and not ride.safety and ride.checked and fixture.batch and ride.shot);scene.crate=true;go({Z=true,RMB=true,scoped=true},3);assert(ride.safety and speed==0 and attached and fixture.batch);scene.armed=nil;scene.crate=nil;leave();print('PASS own weapon + second sweep blocks crate behind it')
mounted();go({W=true},55);fixture.denyLeg=true;go({W=true,RMB=true,scoped=true},17);assert(ride.clip=='glide' and fixture.batch and speed==25/3.6 and ride.scope);fixture.denyLeg=nil;leave();print('PASS no second leg task')
mounted();go({W=true},55);go({W=true,RMB=true,scoped=true},5);fixture.ignored=true;go({W=true,RMB=true,scoped=true},20);assert(not rider and not attached and not fixture.batch and not quarantine);fixture.ignored=false;print('PASS lost stance: clean dismount instead of standing on asphalt')
mounted();go({Z=true},65);go({Z=true,RMB=true,scoped=true},15);assert(fixture.batch);go({Z=true,RMB=true,LMB=true,scoped=true,notReady=true},25);assert(fixture.batch and ride.checked and ride.armOwned and attached and speed==25/3.6);leave();print('PASS cooldown cannot remove seat')
-- 096: project the lower tyre, casing and rider independently of the mocked
-- GET_SCREEN_COORD stub. Include frames of the transition, not just the end.
do
 local highest,lowest,frames=1,0,0
 local function envelope()
  local q,p=camTest.yaw,camTest.pitch
  local dx,dy=ride.x-camTest.x,ride.y-camTest.y
  local along=-dx*math.sin(q)+dy*math.cos(q)
  local lateral=dx*math.cos(q)+dy*math.sin(q)
  local scale=math.tan(math.rad(camTest.fov/2))
  for _,pt in {{0,.075},{.16,.22},{.34,.271},{.73,.258},{2.07,.15}} do
   for _,sign in {-1,1} do
    local rise=ride.z+pt[1]-camTest.z
    local f=along+sign*pt[2]
    local depth=f*math.cos(p)+rise*math.sin(p)
    local sy=.5-.5*(rise*math.cos(p)-f*math.sin(p))/depth/scale
    local sx=.5*(math.abs(lateral)+pt[2])/depth/scale*3/4
    assert(depth>0 and sy>.039 and sy<.955 and sx<.42,string.format('out of frame: y%.4f x%.4f tilt%.3f distance%.3f',sy,sx,p,along))
    highest=math.min(highest,sy);lowest=math.max(lowest,sy)
   end
  end
  frames+=1
 end
 local prev=selected;scene.armed=true
 for i,f in fleet do
  selected=i;mounted();assert(ride.index==i)
  if i%2==0 then go({NUMPAD0=true},1);go({},18) end
  local d0=ride.prevCam[9]
  for j=1,26 do go({RMB=true,scoped=true,Z=i%3~=1},1);envelope();assert(ride.prevCam[9]+.001>=d0) end
  assert(ride.prevCam[9]>3.64 and ride.marker and ride.gun)
  local sent,obj=fixture.direct,ride.obj
  for j=1,12 do
   go({RMB=true,LMB=j>=4 and j<=8,Z=i%3~=1},1);hud();envelope()
   assert(ride.obj==obj and attached and ride.marker and fixture.dot)
  end
  assert(fixture.direct==sent+1 and not ride.requestShot)
  print('PASS direct shot in wide view, wheel retained',f.id)
  for _,a in {-1,1} do for _,b in {-1,1} do
   for j=1,32 do go({RMB=true,RX=a,RY=b,scoped=true,Z=i%3~=1},1);envelope() end
   assert(math.abs(ride.viewYaw)>ARC-.001 and math.abs(camTest.pitch)>VERTICAL-.001)
  end end
  for j=1,32 do go({},1);envelope() end
  assert(math.abs(ride.prevCam[9]-d0)<.001);leave()
 end
 print('PASS wheel, feet and head framing through shoulder/close transitions',frames,highest,lowest)
 selected=prev;scene.armed=nil
end
mounted();go({Z=true},65);go({Z=true,RMB=true,scoped=true},18);assert(fixture.batch);unload('reload');assert(not fixture.batch and not fixture.owned and not fixture.alt and not rider and not attached);print('PASS reload cleans both dictionaries')
mounted();go({Z=true,RMB=true},15);wall=true;go({Z=true,RMB=true},4);assert(speed==0 and fixture.vx==0 and fixture.vy==0 and ride.safety);wall=false;leave();print('PASS physical braking on both axes')
busy=100;count=0;go({NUMPAD5=true},1);go({},250);assert(not rider and count==10)
print('PASS numpad, mount direction, steering, braking, obstacle, cleanup, timeout, retries')
assert(fixture.lookBlocks==0 and fixture.bus==0 and not fixture.invalidRead,fixture.invalidRead or 'camera ownership')
assert(not fixture.carViolation,fixture.carViolation)
print('PASS whole suite without taking LOOK controls or opening the input bridge')
"""
script=Path(__file__).resolve().with_name('scripts').joinpath('viceglide.luau').read_text(encoding='utf-8')
with NamedTemporaryFile(mode='w',encoding='utf-8',suffix='.luau',delete=False) as f:
    f.write(mock + script + tests)
try: run([argv[1],f.name],check=True)
finally: Path(f.name).unlink()