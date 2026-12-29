-- ViceGlide 1.0.0-rc.2 — Electric Unicycle Mod | VISE 1.2.1 | story mode only
-- ZQSD/WASD / LX,LY : conduite | Tab/L1/pave *, RMB/L2, LMB/R2, R/Cercle | Numpad 5 : monter / descendre | 8 : accelerer | 2 : freiner | 4 / 6 : tourner | 0 : vue | 1/3 : garage | decimal : limite ville
local Body = require("body_prop")
local function log(m) vise.log('ViceGlide: '..m) end
local call=vise.native.call
local key=vise.input.is_down
-- IDs are stable storage keys. Riding speed, never free spin. P6 is a
-- particular track run, not the manufacturer's theoretical ceiling. See README.
-- Acceleration and emergency braking are gameplay tuning, in m/s².
local fleet={
 {id='mr01',name='MR01',make='Leonida',asset='v3_mr01',limit=25,launch=2.85,accel=2.25,fade=0.12,brake=5.0,rgb={131,236,223}},
 {id='v8s',name='V8S',make='InMotive',asset='v3_mr_v8s',limit=35,launch=1.60,accel=1.90,fade=0.20,brake=4.3,rgb={121,195,255}},
 {id='v9',name='V9',make='InMotive',asset='v3_mr_v9',limit=45,launch=2.18,accel=2.40,fade=0.23,brake=4.9,rgb={254,132,110}},
 {id='aero',name='AERO',make='NoxFet',asset='v3_mr_aero',limit=55,launch=3.16,accel=2.94,fade=0.26,brake=5.6,rgb={161,238,136}},
 {id='s16',name='S16 Pro',make='KingTone',asset='v3_mr_s16',limit=60,launch=3.53,accel=3.18,fade=0.32,brake=5.7,rgb={255,195,91}},
 {id='s22',name='S22 Pro+',make='KingTone',asset='v3_mr_s22',limit=70,launch=4.65,accel=3.86,fade=0.22,brake=6.1,rgb={255,116,104}},
 {id='v13',name='V13',make='InMotive',asset='v3_mr_v13',limit=90,launch=3.81,accel=4.14,fade=0.17,brake=6.25,rgb={176,154,250}},
 {id='f18',name='F18',make='KingTone',asset='v3_mr_f18',limit=107,launch=5.65,accel=4.75,fade=0.20,brake=6.8,rgb={106,218,255}},
 {id='falko',name='Falko',make='BeGlide',asset='v3_mr_falko',limit=50,launch=2.80,accel=2.77,fade=0.18,brake=5.35,rgb={79,224,242}},
 {id='t4x',name='T4X',make='BeGlide',asset='v3_mr_t4x',limit=58,launch=4.18,accel=3.03,fade=0.34,brake=6.0,rgb={255,106,82}},
 {id='xr30',name='XR30',make='BeGlide',asset='v3_mr_xr30',limit=89,launch=5.12,accel=4.27,fade=0.25,brake=6.65,rgb={111,163,255}},
 {id='p6',name='P6 piste',make='InMotive',asset='v3_mr_p6',limit=108,launch=6.65,accel=5.30,fade=0.16,brake=7.15,rgb={255,155,72}},
 }
-- One continuous drive curve per wheel. Speed (not frame count or pose)
-- blends the launch into the running torque; the city limiter only caps it.
do
 local function pull(f,v)
  local x=math.min(v/6,1)
  return (f.launch+(f.accel-f.launch)*x*x*(3-2*x))*(1-f.fade*(v*f.inv)^2)
 end
 for _,f in ipairs(fleet) do
  f.pull=pull;f.inv=3.6/f.limit
  -- Flat 0-20 estimate, full power. Integrate once, never on a HUD frame.
  local dv=20/3.6/32;local sec=0
  for j=1,32 do sec+=dv/pull(f,(j-.5)*dv) end
  f.sprint=sec;f.preview=string.format('0-20  ~%.2f s',sec)
 end
end
local function preference()
 if vise.storage and vise.storage.get then
  local ok,id=pcall(vise.storage.get,'garage_id')
  if ok then for i,f in ipairs(fleet) do if f.id==id then return i end end end
 end
 return 1
end
local selected=preference()
local function remember(i)
 if vise.storage and vise.storage.set then
  local ok,wrote=pcall(vise.storage.set,'garage_id',fleet[i].id)
  if not ok or not wrote then log('garage : choix non persiste') end
 end
end
local function validModel(i)
 return call('STREAMING::IS_MODEL_VALID','u64->b',vise.mm3_64(fleet[i].asset))
end
local PROP='v3_mr01'
local prop=Body.new({models={PROP},bone=-1,log=log})
local ride=nil
-- Use Body only for streaming, asynchronous acquisition and deletion.
function prop:take(obj,answerModel)
 -- An earlier cancelled request can finish during a new mount. BodyProp
 -- identifies its own reply; never install it under another speed profile.
 if answerModel and answerModel~=self.model then
  self:drop(obj);log('ancienne demande de roue liberee');return
 end
 self:hold(obj);self.tries=0
 self.stage='vehicle'
 call('ENTITY::SET_ENTITY_COLLISION','h,b,b,b->',obj,false,false,false)
end
local rider,last,down,speed,age,ready=nil,nil,false,0,0,false
local model,loaded,refused,accepted=nil,false,0,false
local target=prop.target
function prop:target(body)
 local pos,axes=target(self,body)
 if self.stage=='none' then
  pos={body.o[1]+body.m[1][2]*.85,body.o[2]+body.m[2][2]*.85,body.o[3]+.36}
 end
 return pos,axes
end
local original=prop.call
function prop:call(name,sig,...)
 if name~='VISE::_CREATE_OBJECT' then return original(self,name,sig,...) end
 if accepted then return true,0 end
 local hash,x,y,z=...
 if refused==0 then log(string.format('spawn %.2f %.2f %.2f',x,y,z)) end
 local ok,q=original(self,name,sig,...)
 if not ok then error('VISE creation: '..tostring(q)) end
 if q==0 then
  refused+=1
  if refused==1 or refused%10==0 then log('creation refusee x'..refused) end
 else accepted=true;log('creation envoyee: '..tostring(q)) end
 return ok,q
end
local function tell(m)
 log(m)
 if vise.gameui and vise.gameui.notice then pcall(vise.gameui.notice,'tip','ViceGlide',m,nil,3) end
end
local function floorAt(x,y,z)
 local out,norm=buffer.create(16),buffer.create(16)
 if call('MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD','v3,buf,buf->b',x,y,z,out,norm) then return buffer.readf32(out,0),buffer.readf32(norm,8) end
end
local function place(r)
 call('ENTITY::SET_ENTITY_COORDS_NO_OFFSET','h,v3,b,b,b,f32->',r.obj,r.x,r.y,r.z,true,true,false,0.0)
 call('ENTITY::SET_ENTITY_HEADING','h,f32->',r.obj,r.h)
end
-- Wheel-space measured anchors. A pose is not an incremental offset from the last.
local function origin(r,f)
 local a=.985+(r.trimmed.support or 0)
 local b=1.129+(r.trimmed.glide or 0)
 return -.006+.011*f,a+(b-a)*f
end
local function anchor(p,r,f,force)
 local x,z=origin(r,f)
 if not force and math.abs(z-r.height)<.00001 and math.abs(x-r.ox)<.00001 then return end
 call('ENTITY::ATTACH_ENTITY_TO_ENTITY','h,h,i32,v3,v3,b,b,b,b,i32->',p,r.obj,-1,x,r.oy,z,0,0,0,false,false,false,true,2)
 r.height=z;r.ox=x
end
local function mount(p)
 local x,y,z=call('ENTITY::GET_ENTITY_COORDS','h,b->v3',p,true)
 local gz=floorAt(x,y,z+.25)
 if not gz or not (z-gz>.55 and z-gz<1.5) then tell('Sol non detecte');error('ground') end
 ride={stand=z-gz,oy=-.036,trimmed={},retried={},observed={},x=x,y=y,z=gz,h=call('ENTITY::GET_ENTITY_HEADING','h->f32',p),obj=prop.obj,time=0,report=0,push=0,travel=0}
 ride.profile=fleet[selected];ride.index=selected;ride.trip,ride.peak,ride.kmh,ride.metres,ride.elapsed=0,0,0,0,0
 place(ride)
 anchor(p,ride,0,true)
 log(string.format('pilote sur roue, hauteur %.3f',ride.height))
end
local controls={}
for _,name in ipairs({'MOVE_LR','MOVE_UD','MOVE_UP_ONLY','MOVE_DOWN_ONLY','MOVE_LEFT_ONLY','MOVE_RIGHT_ONLY','SPRINT','JUMP'}) do
 table.insert(controls,vise.joaat('INPUT_'..name))
end
-- Read raw controls BEFORE cancelling foot motion. Never consume a weapon or look axis.
local input=vise.input
local function pad(b) return input.pad_is_down and input.pad_is_down(b) or false end
local function stick(axis)
 local v=if input.pad_axis then input.pad_axis(axis) or 0 else 0
 if v~=v or math.abs(v)<.13 then return 0 end
 return math.sign(v)*math.clamp((math.abs(v)-.13)/.87,0,1)
end
local function driveInput(r)
 local left=key('Q') or key('A') or key('NUMPAD4')
 local right=key('D') or key('NUMPAD6')
 local up=key('Z') or key('W') or key('NUMPAD8')
 local back=key('S') or key('NUMPAD2')
 local x,y=stick('LX'),stick('LY')
 local steer=if left or right then (if left then 1 else 0)-(if right then 1 else 0) else -x
 local power=if back then -1 elseif up then 1 else y
 if up or back or left or right or x~=0 or y~=0 then
  local device=if up or back or left or right then 'clavier' else (input.pad_type and input.pad_type() or 'pad')
  if device~=r.device then r.device=device;log('conduite '..device) end
 end
 return power>.01,power<-.01,steer,math.abs(power)
end
local SELECT,AIM,FIRE,RELOAD=vise.joaat('INPUT_SELECT_WEAPON'),vise.joaat('INPUT_AIM'),vise.joaat('INPUT_ATTACK'),vise.joaat('INPUT_RELOAD')
local function pressed(id) return call('PAD::IS_CONTROL_PRESSED','i32,u32->b',0,id) end
-- 1.0.2.1: OPEN_WHEEL_MENU is distinct from SELECT_WEAPON.
-- Read game actions as well as the physical hold (remaps / keyboard bridge).
local OPEN=vise.joaat('INPUT_OPEN_WHEEL_MENU')
local radialKeys={OPEN,SELECT}
for _,axis in ipairs({'LR','UD','NEXT','PREV'}) do
 table.insert(radialKeys,vise.joaat('INPUT_WEAPON_WHEEL_'..axis))
end
local function wheelHeld(r)
 local tab,lb,backup=key('TAB'),pad('LB'),key('MULTIPLY')
 local direct=pressed(OPEN)
 local selectKey=pressed(SELECT)
 local physical=tab or lb or backup
 local active=physical or direct or selectKey
 if not active then
  active=call('PAD::GET_CONTROL_UNBOUND_NORMAL','i32,u32->f32',0,OPEN)>.5
 end
 local phone=vise.gameui and vise.gameui.phone
 local taxi=lb and (pad('DPAD_RIGHT') or pad('DPAD_UP') or pad('DPAD_LEFT') or pad('DPAD_DOWN'))
 if taxi or (active and phone and phone.is_open and phone.is_open()) then r.skipWheel=true end
 if not active then r.skipWheel=nil end
 r.wheelSource=if tab then 'Tab' elseif lb then 'LB' elseif backup then '*' elseif direct then 'OPEN' elseif selectKey then 'SELECT' else 'axe'
 r.wheelPhysical=physical;r.openLive=direct
 return active and not r.skipWheel
end
local function weaponInput(p,r,actual)
 local wheel=wheelHeld(r)
 local aim=key('RMB') or pad('LT') or pressed(AIM)
 r.rawAim=aim
 r.rawFire=key('LMB') or pad('RT')
 local fire=r.rawFire or pressed(FIRE)
 if wheel then r.wheelGrace=r.time+.24 end
 local reload=key('R') or pad('B') or pressed(RELOAD)
 r.reloadEdge=reload and not r.reloadHeld;r.reloadHeld=reload
 local name=if wheel then 'roue' elseif reload then 'recharge' elseif fire then 'tir' elseif aim then 'visee' else nil
 if name~=r.action then
  r.action=name
  if name then log('demande '..name) end
 end
 if not wheel and (aim or fire or reload) then r.focus=true end
 if name then r.untilGun=r.time+(if wheel then .68 elseif reload then .85 else .4) end
 if r.gun or (name and r.checked and not r.returning) then
  local scoped=call('CAMERA::IS_AIM_CAM_ACTIVE','->b')
  local shooting=call('PED::IS_PED_SHOOTING','h->b',p)
  local loading=call('PED::IS_PED_RELOADING','h->b',p)
  if scoped and not r.scope then log('visee native active') end
  r.fired=shooting and not r.shot
  if r.fired then log(string.format('tir natif observe : XY=%.1f km/h consigne=%.1f vise=%s pose=%s',actual*3.6,speed*3.6,tostring(scoped),r.clip or '-')) end
  if loading and not r.loading then log('rechargement natif observe') end
  r.shot,r.scope,r.loading=shooting,scoped,loading
  if shooting or loading then r.untilGun=math.max(r.untilGun,r.time+.32) end
 end
 return name~=nil or r.magazine~=nil or r.time<(r.untilGun or 0),wheel
end
-- Match the pinned trainer: scripted camera first, explicit activation, no blend.
-- Keep commanded and rendered transforms separate: a void native is not confirmation.
local FAR,PITCH=3.65,-math.atan(.11)
local function deltaAngle(x) return math.atan2(math.sin(x),math.cos(x)) end
local ARC,TILT=math.pi/4,math.rad(32)
local lookX,lookY=vise.joaat('INPUT_LOOK_LR'),vise.joaat('INPUT_LOOK_UD')
-- 094: the runner owns raw input. No camera device, event bus or LOOK lock.
local VERTICAL=math.rad(15)
local function lookAxis(id)
 local ok,v=pcall(call,'PAD::GET_CONTROL_UNBOUND_NORMAL','i32,u32->f32',0,id)
 if ok and type(v)=='number' and math.abs(v)>.0001 then return math.clamp(v,-1,1) end
 ok,v=pcall(call,'PAD::GET_CONTROL_UNBOUND_NORMAL','i32,u32->f32',2,id)
 if ok and type(v)=='number' and math.abs(v)>.0001 then return math.clamp(v,-1,1) end
 local read,value=pcall(call,'PAD::GET_CONTROL_NORMAL','i32,u32->f32',0,id)
 return if read and type(value)=='number' and math.abs(value)>.0001 then math.clamp(value,-1,1) else 0
end
local function lookPair(aimed)
 local x=(if key('NUMPAD9') then 1 else 0)-(if key('NUMPAD7') then 1 else 0)
 local y=(if key('ADD') then 1 else 0)-(if key('SUBTRACT') then 1 else 0)
 if x~=0 or y~=0 then return x,y,'pave' end
 local rx,ry=0,0
 if input.pad_axis then rx=input.pad_axis('RX') or 0;ry=input.pad_axis('RY') or 0 end
 if rx==rx and ry==ry and rx*rx+ry*ry>.0036 then
  return math.clamp(rx,-1,1),math.clamp(ry,-1,1),'stick'
 end
 x,y=lookAxis(lookX),-lookAxis(lookY)
 -- Some runners route bound look actions to group 2 only. Never sum
 -- providers, and never query this extra pair outside owned, mounted aim.
 if aimed and x==0 and y==0 then
  local okX,a=pcall(call,'PAD::GET_CONTROL_NORMAL','i32,u32->f32',2,lookX)
  local okY,b=pcall(call,'PAD::GET_CONTROL_NORMAL','i32,u32->f32',2,lookY)
  if okX and okY and type(a)=='number' and type(b)=='number' and math.abs(a)<=1 and math.abs(b)<=1
   and a*a+b*b>.000004 then return a,-b,'look2' end
 end
 return x,y,'jeu'
end
-- Fallback for runners applying mouse motion to gameplay rotation instead
-- of PAD axes. Never feed the rendered script camera back into itself.
-- The pinned trainer uses radians and rotation order 2 on this build.
local function gameLook(r,aimed)
 local prev=r.gameLook;r.gameLook=nil;r.lookReject='invalide'
 local ok,p,_,y=pcall(call,'CAMERA::GET_GAMEPLAY_CAM_ROT','i32->v3',2)
 if not ok or type(p)~='number' or type(y)~='number' or not (math.abs(p)<=1.58 and math.abs(y)<=6.29) then return 0,0 end
 r.lookReject='miroir'
 if r.yaw and r.tilt and math.abs(deltaAngle(y-r.yaw))<.0005 and math.abs(p-r.tilt)<.0005 then return 0,0 end
 r.gameLook={y,p,r.h,aimed,r.time};r.lookReject='reprise'
 if not prev or prev[4]~=aimed or r.time-prev[5]>.09 then return 0,0 end
 local dx,dy=deltaAngle(y-prev[1]),p-prev[2]
 -- Ignore camera switches and heading changes driven by steering rather
 -- than look. Never convert time spent in a menu to a camera movement.
 if math.abs(dx)>.40 or math.abs(dy)>.31 then r.lookReject='saut';return 0,0 end
 r.lookReject=if math.abs(deltaAngle(r.h-prev[3]))>.0001 then 'virage' else 'stable'
 if math.abs(dx)<.0001 or math.abs(deltaAngle(r.h-prev[3]))>.0001 then dx=0 end
 if math.abs(dy)<.0001 then dy=0 end
 return -dx,dy
end
local function trackLook(r,dt)
 local locked=r.skipWheel or r.lastWheel or r.time<(r.wheelGrace or 0) or
  (vise.gameui and vise.gameui.phone and vise.gameui.phone.is_open and vise.gameui.phone.is_open())
 local aimed=r.gun and r.rawAim and not locked
 local k=1-math.exp(-16*dt)
 r.shoulder=(r.shoulder or 0)+((if aimed then 1 else 0)-(r.shoulder or 0))*(1-math.exp(-11*dt))
 if not r.sightYaw then
  r.sightYaw=0;r.lookPitch=PITCH;r.viewYaw=0;r.viewPitch=PITCH
 end
 local side,up,source=0,0,'-';r.lookReject='inactive'
 if not locked and r.render and r.camGood~=false and r.cam and call('CAMERA::IS_CAM_RENDERING','i32->b',r.cam) then
  side,up,source=lookPair(aimed)
  if side==0 and up==0 then
   side,up=gameLook(r,aimed);source='rotation-jeu'
  else r.gameLook=nil end
 else r.gameLook=nil end
 -- Current frame, not the last input ever seen on this ride.
 r.lookSourceNow=if side~=0 or up~=0 then source else '-'
 if aimed then
  if not r.wasAiming or not r.lookWindow then
   r.lookWindow=r.time+.65;r.lookFrames=0;r.lookMoves=0;r.lookPeak=0;r.lookLast='-'
  end
  r.lookFrames+=1
  if r.lookSourceNow~='-' then
   r.lookMoves+=1;r.lookLast=source;r.lookPeak=math.max(r.lookPeak,math.abs(side),math.abs(up))
  end
  if r.time>=r.lookWindow then
   log(string.format('visee entree=%s actif=%d/%d pic=%.5f dernier=%s commande=%.1f/%.1f bras=%.1f/%.1f cible=%s',
    r.lookLast,r.lookMoves,r.lookFrames,r.lookPeak,if r.lookSourceNow=='-' then r.lookReject else source,
    math.deg(r.viewYaw),math.deg(r.viewPitch),math.deg(r.armYaw or 0),math.deg(r.armPitch or 0),tostring(r.aimPoint~=nil)))
   r.lookWindow=r.time+1;r.lookFrames=0;r.lookMoves=0;r.lookPeak=0;r.lookLast='-'
  end
 else r.lookWindow=nil end
 if side~=0 or up~=0 then
  if r.lookSource~=source and r.time>=(r.lookLog or 0) then
   log('camera mouvement : '..source);r.lookLog=r.time+1
  end
  r.lookSource=source
 end
 -- Keep the initial slightly downward framing until the first manual tilt
 -- or aim. Never recenter a user-selected angle on trigger release.
 if aimed and not r.pitchChosen then r.pitchChosen=true;r.lookPitch=0 end
 if up~=0 then r.pitchChosen=true end
 local turn=if aimed then 2.85 else 3.12
 local dx,dy=side*turn*dt,up*(if aimed then 2.07 else 1.72)*dt
 if source=='rotation-jeu' then dx=side;dy=up end
 r.sightYaw=math.clamp(r.sightYaw-dx,-ARC,ARC)
 if aimed then
  -- The wrist and reticle retain their wider travel. Anchor the first
  -- aiming frame at the existing free-look pitch, not at the horizon.
  if not r.wasAiming then r.sightPitch=r.lookPitch end
  local old=r.sightPitch
  r.sightPitch=math.clamp(old+dy,-TILT,TILT)
  if r.sightPitch~=old then
   -- Distribute the remaining travel to the requested stop. Even if aim
   -- began at a stop, reversing should move both camera and reticle at once.
   local sign=math.sign(r.sightPitch-old)
   local step=(r.sightPitch-old)/(sign*TILT-old)
   r.lookPitch=math.clamp(r.lookPitch+(sign*VERTICAL-r.lookPitch)*step,-VERTICAL,VERTICAL)
  end
 else
  r.lookPitch=math.clamp(r.lookPitch+dy,-VERTICAL,VERTICAL)
  r.sightPitch=r.lookPitch
 end
 r.wasAiming=aimed
 r.viewYaw=math.clamp(r.viewYaw+(r.sightYaw-r.viewYaw)*k,-ARC,ARC)
 r.viewPitch=math.clamp(r.viewPitch+(r.lookPitch-r.viewPitch)*k,-VERTICAL,VERTICAL)
 -- Finish the last sub-pixel of travel exactly at the physical stop.
 if math.abs(r.sightYaw)==ARC and math.abs(r.viewYaw-r.sightYaw)<.001 then r.viewYaw=r.sightYaw end
 if math.abs(r.lookPitch)==VERTICAL and math.abs(r.viewPitch-r.lookPitch)<.001 then r.viewPitch=r.lookPitch end
 r.yaw=r.h+r.viewYaw;r.tilt=r.viewPitch
end
local function ownView(r)
 return r.cam and r.render and r.camGood~=false and call('CAMERA::IS_CAM_RENDERING','i32->b',r.cam)
end
local function releaseCam(r)
 local id=r.cam
 if id then
  local known,owns=pcall(call,'CAMERA::IS_CAM_RENDERING','i32->b',id)
  if r.render and (owns or not known or r.camGood) then pcall(call,'CAMERA::RENDER_SCRIPT_CAMS','b,b,i32,b,b,i32->',false,false,0,true,false,0) end
  pcall(call,'CAMERA::SET_CAM_ACTIVE','i32,b->',id,false)
  pcall(call,'CAMERA::DESTROY_CAM','i32,b->',id,false)
 end
 r.gameLook=nil;r.lookWindow=nil;r.cam=nil;r.render=nil;r.prevCam=nil;r.camGood=nil;r.fov=nil;r.missed=0;r.audit=0
end
local function engage(r)
 call('CAMERA::SET_CAM_ACTIVE','i32,b->',r.cam,true)
 r.render=true
 call('CAMERA::RENDER_SCRIPT_CAMS','b,b,i32,b,b,i32->',true,false,0,true,false,0)
end
local function frameY(r,h)
 local bx,by=buffer.create(16),buffer.create(16)
 if not call('GRAPHICS::GET_SCREEN_COORD_FROM_WORLD_COORD','v3,buf,buf->b',r.x,r.y,r.z+h,bx,by) then return -1 end
 return buffer.readf32(by,0)
end
local function traceCam(r,rendered,active,gameplay,err)
 local pitch,_,yaw=call('CAMERA::GET_FINAL_RENDERED_CAM_ROT','i32->v3',2)
 local prev=r.prevCam
 log(string.format('secteur : rendu=%.1f vertical=%.1f commande=%.1f/%.1f mode=%s entree=%s',math.deg(deltaAngle(yaw-prev[4])),math.deg(pitch),math.deg(prev[5]),math.deg(prev[6]),if prev[7] then 'visee' else 'libre',prev[8] or '-'))
 local screen=call('ENTITY::IS_ENTITY_ON_SCREEN','h->b',r.obj)
 log(string.format('vue id=%d active=%s rendu=%s jeu=%s ecart=%.2fm recul=%.2f FOV=%.1f pitch=%.3f objet=%s Y sol/moyeu/haut=%.2f/%.2f/%.2f',r.cam,tostring(active),tostring(rendered),tostring(gameplay),err,prev[9],prev[10],pitch,tostring(screen),frameY(r,0),frameY(r,.22),frameY(r,.47)))
end
local function cameraSpace(r,dt,a,b,z,slope)
 if r.sight then
  local hit,at=buffer.create(16),buffer.create(16)
  local status=call('SHAPETEST::GET_SHAPE_TEST_RESULT','i32,buf,buf,buf,buf,b->u32',r.sight,hit,at,buffer.create(16),buffer.create(16),false)
  if status==2 then
   local d=FAR
   if buffer.readi32(hit,0)~=0 then
    local dx,dy=buffer.readf32(at,0)-r.sx,buffer.readf32(at,4)-r.sy
    local along=dx*r.sa-dy*r.sb
    if along>.08 and along<FAR+.08 and math.abs(dx*r.sb+dy*r.sa)<.18 then d=along-.18 end
   end
   -- Close immediately near walls; a single clear probe around a corner
   -- must not fling the camera back out and then pull it in again.
   if d<=r.dist+.02 and d<FAR then r.holdDistance=r.time+.12 end
   local retreat=if r.time<(r.holdDistance or 0) then 0 else dt*5.4
   r.dist=math.clamp(math.min(d,r.dist+retreat),.12,FAR)
  end
  if status~=1 then r.sight=nil end
 end
 if not r.sight then
  local q=call('SHAPETEST::START_SHAPE_TEST_LOS_PROBE','v3,v3,i32,h,i32->i32',r.x,r.y,z,r.x+a*FAR,r.y-b*FAR,z+slope*FAR,19,rider,7)
  if q and q~=0 then r.sight=q;r.sx=r.x;r.sy=r.y;r.sa=a;r.sb=b end
 end
end
-- Fit both the tyre and the rider in the vertical field. Use the actual boom
-- and optical axis (not just distance): at the yaw stop they differ, and
-- upward pitch changes depth. Do not feed previous screen coords into zoom.
local function rideLens(dist,side,tilt,eye)
 local ct,st=math.cos(tilt),math.sin(tilt)
 local along=dist*math.cos(side)
 local function span(z,margin)
  local up=z-eye
  local f=along-margin
  return math.abs(up*ct-f*st)/math.max(.15,f*ct+up*st)
 end
 -- Allow 9% at the lower edge and 7% over the head. Close walls still
 -- take priority: never push the camera through scenery to show the tyre.
 local half=math.max(1.37/dist,span(-.02,.285)/.82,span(2.12,.18)/.86)
 return math.clamp(2*math.deg(math.atan(half)),49,87)
end
local function frameRide(r,dt)
 if r.lastWheel or r.time<(r.wheelCam or 0) then return end
 local toggle=key('NUMPAD0')
 if toggle and not r.toggle then
  if not r.camFail then r.closeView=not r.closeView end
  r.alt=nil;r.lost=0;r.camFail=nil
  log(if r.closeView then 'vue ViceGlide proche' else 'vue ViceGlide large')
 end
 r.toggle=toggle
 if r.camFail then return end
 if call('ANIMSCENE::_IS_CUTSCENE_PLAYING','->b') or call('CAMERA::IS_CINEMATIC_CAM_RENDERING','->b') then
  if r.cam then releaseCam(r) end;return
 end
 if not r.yaw then r.yaw=r.h;r.dist=FAR;r.holdDistance=nil;r.sight=nil end
 trackLook(r,dt)
 -- Optical axis AND orbit stay inside the forward cone. Shift the camera
 -- over the right shoulder, not the player or the wheel. Probe the same boom.
 local mix=r.shoulder
 local offset=math.clamp(deltaAngle(r.yaw-r.h),-ARC,ARC)
 local boom=r.h+math.clamp(offset+.18*mix,-ARC,ARC)
 local a,b=math.sin(boom),math.cos(boom)
 -- At full left lock the shoulder offset runs out. Keep the line of sight
 -- above the rider rather than allowing a wider orbit to clear his head.
 local lift=math.clamp((offset+.18*mix-ARC)/.18,0,1)
 local pivot=r.z+.98+.32*mix+.76*lift*lift
 local slope=-math.tan(r.tilt)
 -- A wall shortens the boom. Never drop to a free orbit near a corner.
 cameraSpace(r,dt,a,b,pivot,slope)
 local game=call('CAMERA::IS_GAMEPLAY_CAM_RENDERING','->b')
 if r.cam and not call('CAMERA::DOES_CAM_EXIST','i32->b',r.cam) then
  r.cam=nil;releaseCam(r);r.lost=(r.lost or 0)+1;log('vue perdue '..r.lost)
  if r.lost>2 then r.camFail=true;return end
 end
 if r.cam and r.prevCam then
  local rendered=call('CAMERA::IS_CAM_RENDERING','i32->b',r.cam)
  local active=call('CAMERA::IS_CAM_ACTIVE','i32->b',r.cam)
  local x,y,z=call('CAMERA::GET_FINAL_RENDERED_CAM_COORD','->v3')
  local prev=r.prevCam
  local err=math.sqrt((x-prev[1])^2+(y-prev[2])^2+(z-prev[3])^2)
  local good=err<.55 and rendered and active
  local edge=if not r.sightYaw or math.abs(r.sightYaw)<ARC-.001 then 0 elseif r.sightYaw>0 then 1 else -1
  local top=if math.abs(r.lookPitch)<VERTICAL-.001 then 0 elseif r.lookPitch>0 then 1 else -1
  if edge==0 then r.lastEdge=0 end
  if top==0 then r.lastTop=0 end
  local atStop=r.time>=(r.changed or 0) and math.abs(prev[5]-r.sightYaw)<.0001 and math.abs(prev[6]-r.lookPitch)<.0001
   and ((edge~=0 and edge~=r.lastEdge) or (top~=0 and top~=r.lastTop))
  if atStop then r.lastEdge=edge;r.lastTop=top end
  if atStop or r.time>=(r.audit or 0) or (good~=r.camGood and r.time>=(r.changed or 0)) then
   r.audit=r.time+(if good then 3 else .4);r.changed=r.time+.25
   local ok,msg=pcall(traceCam,r,rendered,active,game,err);if not ok then log('trace vue '..tostring(msg)) end
  end
  r.camGood=good
  if good then r.missed=0
  elseif not game and not rendered then
   -- Another scripted camera has the screen. Do not cancel its rendering.
   r.camGood=false;releaseCam(r);log('vue cedee');return
  else
   r.missed=(r.missed or 0)+dt
   if r.missed>.55 then
    releaseCam(r)
    if r.alt then r.camFail=true;tell('Vue jeu - pave 0 pour reessayer');return end
    r.alt=true;log('vue secours')
   elseif game or not active then engage(r) end
  end
 end
 -- Numpad 0 changes framing, never ownership. Both views use the same stops.
 r.zoom=(r.zoom or 0)+((if r.closeView then 1 else 0)-(r.zoom or 0))*(1-math.exp(-11*dt))
 -- Shoulder only, never the old 1.22 m push-in. Aiming from the optional
 -- close view eases OUT to the wide boom, then restores the selected preset.
 local dist=math.min(r.dist,FAR-.68*r.zoom*(1-mix))
 -- Lift over the rider at very short distances instead of crossing his back.
 pivot=math.max(pivot,r.z+2.01-1.10*math.clamp((dist-.42)/1.04,0,1))
 local cx,cy,cz=r.x+a*dist,r.y-b*dist,math.max(r.z+.46,pivot+slope*dist)
 local fov=rideLens(dist,boom-r.yaw,r.tilt,cz-r.z)
 if not r.cam then
  if not game then return end
  local id
  if not r.alt then
   local ok,val=pcall(call,'CAMERA::CREATE_CAMERA_WITH_PARAMS','u32,v3,v3,f32,b,i32->i32',0x019286A9,cx,cy,cz,r.tilt,0,r.yaw,fov,true,2)
   if ok and val and val>=0 and call('CAMERA::DOES_CAM_EXIST','i32->b',val) then id=val else r.alt=true end
  end
  if not id then id=call('CAMERA::CREATE_CAMERA','u32,b->i32',0x397ED48C,true) end
  assert(id and id>=0 and call('CAMERA::DOES_CAM_EXIST','i32->b',id),'creation camera')
  r.cam=id;log('vue demandee '..(if r.alt then 'animee' else 'script')..' id='..id)
 end
 call('CAMERA::SET_CAM_COORD','i32,v3,b->',r.cam,cx,cy,cz,false)
 call('CAMERA::SET_CAM_ROT','i32,v3,i32,b->',r.cam,r.tilt,0,r.yaw,2,false)
 if not r.fov or math.abs(fov-r.fov)>.05 then call('CAMERA::SET_CAM_FOV','i32,f32->',r.cam,fov);r.fov=fov end
 if not r.render then engage(r) end
 -- The transform read at the start of the next tick belongs to this cap.
 r.prevCam={cx,cy,cz,r.h,r.viewYaw,r.viewPitch,r.wasAiming,r.lookSourceNow,dist,fov}
end
local function updateCam(r,dt)
 local ok,e=pcall(frameRide,r,dt)
 if not ok then releaseCam(r);r.camFail=true;log('camera '..tostring(e)) end
end
-- Only a confirmed loose pedestrian can receive a velocity correction.
local nullHandle=string.rep(string.char(0),16)
local function contactType(r,p,q)
 if q==nullHandle then return 'decor' end
 if q==r.obj or q==p then return 'soi' end
 if not call('ENTITY::DOES_ENTITY_EXIST','h->b',q) then return 'inconnu' end
 if call('ENTITY::IS_ENTITY_A_VEHICLE','h->b',q) then return 'vehicule' end
 if call('ENTITY::IS_ENTITY_A_PED','h->b',q) then return 'pieton' end
 return 'objet'
end
local function inspectContact(c,stage)
 local q=c.q
 local label=string.format(' #%d modele=%s t=%.2f',c.serial,tostring(c.model or '?'),c.sampleTime-c.born)
 if not call('ENTITY::DOES_ENTITY_EXIST','h->b',q) then
  c.lateCheck=nil;log('contact '..c.kind..' '..stage..' handle absent'..label);return
 end
 local vis=call('ENTITY::IS_ENTITY_VISIBLE','h->b',q)
 local screen=call('ENTITY::IS_ENTITY_ON_SCREEN','h->b',q)
 local alpha=call('ENTITY::GET_ENTITY_ALPHA','h->i32',q)
 if c.model and call('ENTITY::GET_ENTITY_MODEL','h->u64',q)~=c.model then c.lateCheck=nil;log('contact '..c.kind..' '..stage..' modele change'..label);return end
 if c.flow and stage~='avant' then
  local vx,vy=call('ENTITY::GET_ENTITY_VELOCITY','h,i32->v3',q,-1)
  local x,y=call('ENTITY::GET_ENTITY_COORDS','h,b->v3',q,true)
  if c.ped then log('chute bilan demande='..tostring(c.fall)..' active='..tostring(c.loose or call('PED::IS_PED_RAGDOLL','h->b',q))) end
  log(string.format('impact %s %.2f -> %.2f m/s, deplacement %.2f m, corrections=%d impulsions=%d',c.kind,c.flow,c.fx*vx+c.fy*vy,(x-c.x)*c.fx+(y-c.y)*c.fy,c.writes,c.pulses or 0)..label)
 end
 log(string.format('contact %s %s visible=%s ecran=%s alpha=%d',c.kind,stage,tostring(vis),tostring(screen),alpha)..label)
end
local function observe(r,c)
 -- An adjacent pedestrian or the next car must not overwrite an ongoing
 -- measurement. Keep a short independent queue, not ownership of game entities.
 if not r.history then r.history={} end
 if #r.history>=8 then table.remove(r.history,1) end
 r.contactSeq=(r.contactSeq or 0)+1;c.serial=r.contactSeq;c.born=r.time;c.sampleTime=r.time
 table.insert(r.history,c);r.contact=c
 pcall(inspectContact,c,'avant')
end
local function obstacle(r,p,q,why)
 r.blockedUntil=r.time+.19
 if r.time<(r.noteAfter or 0) and r.lastBlock==q then return end
 local ok,kind=pcall(contactType,r,p,q);if not ok then kind='inconnu' end
 r.lastBlock=q;r.noteAfter=r.time+1.5
 local info=''
 if kind=='objet' then
  local known,id=pcall(call,'ENTITY::GET_ENTITY_MODEL','h->u64',q)
  info=' modele='..(if known then tostring(id) else '?')
 end
 log(string.format('frein %s %.1f km/h motif=%s',kind,speed*3.6,tostring(why or 'obstacle'))..info)
 if kind=='pieton' or kind=='vehicule' then
  local c={q=q,kind=kind,check=r.time+.45}
  if r.contact and r.contact.q==q and r.contact.flow then return end
  observe(r,c)
 end
end
-- A swept hit can be several metres away. Record the near surface, not the
-- vehicle pivot. No force until the whole batch has completed and the front
-- is actually touching it. Any other blocker in either capsule wins.
-- Only process handles returned by the completed corridor sweep. For people,
-- the contact point may be an arm, a foot or a second limb from the other
-- capsule. Check the actual pedestrian against the swept path, not limb Z.
local function laneWidth(kind)
 return if kind=='pieton' then .76 else .89
end
-- Only a positive object hit can become a candidate. The long-range test
-- remains read-only. Never resolve a door ID on an arbitrary entity: even
-- the resolver can register a door and is not safe on non-door objects.
-- Only loose traffic markers from the VISE 1.2.1 prop catalog. A known
-- model is not permission: require an independent dynamic physical body.
local markers={
 ['0x3505fbfe0f42198f']=true, -- vise-validate: model-hash prop_am_roadcone_01a
 ['0x237a65b4760fe9fa']=true, -- vise-validate: model-hash prop_am_roadcone_01b
 ['0x036b1e8365af9b3c']=true, -- vise-validate: model-hash prop_am_roadcone_01c
 ['0x084267254367d7ae']=true, -- vise-validate: model-hash prop_am_roadcone_02a
 ['0x123d45ddef8c729e']=true, -- vise-validate: model-hash prop_am_roadcone_02b
 ['0x31ac414de423df90']=true, -- vise-validate: model-hash prop_am_roadcone_02c
 ['0xb4ad1980b0424d18']=true, -- vise-validate: model-hash prop_am_roadcone_03a
 ['0x2b5360a05a6d12fb']=true, -- vise-validate: model-hash prop_am_trafficdrum_01a
 ['0xc1f14d46b275cc5c']=true, -- vise-validate: model-hash prop_am_trafficdrum_01b
 ['0x8be8f8ef3bd3b5b5']=true, -- vise-validate: model-hash prop_am_trafficdrum_01c
 ['0x4c5235dcecae7c65']=true, -- vise-validate: model-hash prop_am_trafficdrum_01d
 ['0x06fb8f7881a05793']=true, -- vise-validate: model-hash prop_am_training_cone_01a
}
local function furniture(r,p,q)
 if call('ENTITY::IS_ENTITY_AN_OBJECT','h->b',q)~=true or q==r.obj or q==p or q==r.gear or q==r.extraProbe then return nil,'non libre' end
 if call('ENTITY::IS_ENTITY_A_MISSION_ENTITY','h->b',q)~=false then return nil,'mission' end
 if call('ENTITY::IS_ENTITY_ATTACHED','h->b',q)~=false then return nil,'attache' end
 if not call('ENTITY::IS_ENTITY_VISIBLE','h->b',q) or call('ENTITY::GET_ENTITY_ALPHA','h->i32',q)==0 then return nil,'invisible' end
 if call('ENTITY::DOES_ENTITY_HAVE_PHYSICS','h->b',q)~=true then return nil,'sans physique' end
 local door=call('OBJECT::_IS_PROP_A_DOOR','h->b',q)
 if door==true then return 'porte' end
 if door~=false or call('OBJECT::_IS_DYNAMIC_OBJECT','h->b',q)~=true then return nil,'non dynamique' end
 if call('ENTITY::_IS_ENTITY_FROZEN','h->b',q)~=false then return nil,'gele' end
 local static=call('ENTITY::IS_ENTITY_STATIC','h->b',q)
 local model=call('ENTITY::GET_ENTITY_MODEL','h->u64',q)
 local marker=type(model)=='string' and markers[string.lower(model)]==true
 if static~=false and not (static==true and marker) then return nil,'statique' end
 return 'mobile',nil,marker,model
end
local function propHit(r,p,b,q,probe)
 if r.flight or b.air or b.exclude==q or q==probe.held or b.flank or b.mobile or (b.prop and b.prop.q~=q) then return false end
 local x,y,z=buffer.readf32(probe.pos,0),buffer.readf32(probe.pos,4),buffer.readf32(probe.pos,8)
 local fx,fy=-math.sin(b.h),math.cos(b.h)
 local along=(x-b.x)*fx+(y-b.y)*fy;local side=(x-b.x)*fy-(y-b.y)*fx
 local height=z-b.z-along*b.slope
 if not (along>.06 and along<=math.max(b.reach,1.08)+.34 and math.abs(side)<.36 and height>.08 and height<1.6) then return false end
 if not b.prop or along<b.prop.along then
  b.prop={q=q,along=along,x=x,y=y}
 end
 return true
end
-- Read back once, not every frame. A cleared capsule is not evidence that
-- the prop moved; these measurements are diagnostic, never permission to pass.
local function propReport(r,p,c)
 if contactType(r,p,c.q)~='objet' or call('ENTITY::GET_ENTITY_MODEL','h->u64',c.q)~=c.model then
  log('contact '..c.kind..' : mesure indisponible');return
 end
 if c.door then
  if call('OBJECT::_HAS_DOOR_BEEN_REGISTERED','u64->b',c.door) and call('OBJECT::DOOR_SYSTEM_GET_IS_PHYSICS_LOADED','u64->b',c.door) then
   local ratio=call('OBJECT::_GET_DOOR_OPEN_RATIO','u64->f32',c.door)
   log(string.format('contact porte : ouverture %.3f => %.3f',c.ratio,ratio))
  end
 else
  local x,y=call('ENTITY::GET_ENTITY_COORDS','h,b->v3',c.q,true)
  log(string.format('contact mobile : avance=%.3f m deplacement=%.3f m',(x-c.x)*c.fx+(y-c.y)*c.fy,math.sqrt((x-c.x)^2+(y-c.y)^2)))
 end
end
local function leanOn(r,p,hit)
 local q=hit.q
 if r.flight or r.safety or r.bumper or r.nearby or r.lostStop or not r.checked or r.stepMs>150 or contactType(r,p,q)~='objet' then return false,'mixte' end
 local kind,why,marker,model=furniture(r,p,q)
 if not kind then return false,why end
 local fx,fy=-math.sin(r.h),math.cos(r.h)
 local dx,dy=hit.x-r.x,hit.y-r.y
 local gap=dx*fx+dy*fy
 if not (gap>.06 and math.abs(dx*fy-dy*fx)<.37) then return false,'hors axe' end
 local room=math.max(0,gap-.52)
 r.freeStep=math.min(r.freeStep or math.huge,room)
 local approach=speed
 speed=math.min(speed,math.sqrt(2.25+18*room))
 if gap>.69 then
  if r.touchProp then r.touchProp.retry=nil end
  return true
 end
 -- Even after a successful native request a colliding surface is solid.
 -- Wait behind it until two fresh full sweeps agree. No force on release.
 r.freeStep=0
 if not r.pressProp then return false,'roue libre' end
 local c=r.touchProp
 if c and c.q==q then
  if kind~=c.kind or (model or call('ENTITY::GET_ENTITY_MODEL','h->u64',q))~=c.model then return false,'objet remplace' end
  c.clear=0
  if r.time-c.at>.98 then return false,'sans degagement' end
  -- A second request is only for the same, still-blocking marker. Recheck
  -- equipment, position and velocity below; no retries on a stale contact.
  if not marker or not c.retry or r.time-c.at>.46 or fx*c.fx+fy*c.fy<.98 then c.retry=nil;return true end
  if r.time<c.retry then return true end
  c.retry=nil
 elseif c or r.time<(r.propCooldown or 0) then return false,'contacts rapproches' end
 local ok,held=pcall(call,'WEAPON::GET_CURRENT_PED_WEAPON_ENTITY_INDEX','h,i32->h',p,0)
 if not ok or type(held)~='string' or #held~=16 or held==q or call('ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY','h,h->b',q,p) then return false,'equipement' end
 local x,y,z=call('ENTITY::GET_ENTITY_COORDS','h,b->v3',q,true)
 if not ((x-hit.x)^2+(y-hit.y)^2<4.84 and math.abs(z-r.z)<2.8) then return false,'position' end
 local contact=c or {q=q,kind=kind,at=r.time,clear=0,x=x,y=y,fx=fx,fy=fy,model=model or call('ENTITY::GET_ENTITY_MODEL','h->u64',q)}
 if kind=='porte' then
  if call('OBJECT::_IS_PROP_A_DOOR','h->b',q)~=true then return false,'porte inconnue' end
  local id=call('OBJECT::_GET_DOOR_FROM_ENTITY','h->u64',q)
  if type(id)~='string' or #id~=18 or not string.match(id,'^0[xX]%x+$') or string.match(id,'^0[xX]0+$')
   or string.match(string.lower(id),'^0xf+$') or not call('OBJECT::_HAS_DOOR_BEEN_REGISTERED','u64->b',id)
   or call('OBJECT::_IS_LOCKED_DOOR','u64->b',id)~=false or call('OBJECT::_IS_BARRED_DOOR','u64->b',id)~=false
   or call('OBJECT::_IS_STUCK_DOOR','u64->b',id)~=false or not call('OBJECT::DOOR_SYSTEM_GET_IS_PHYSICS_LOADED','u64->b',id) then return false,'porte protegee' end
  local ratio=call('OBJECT::_GET_DOOR_OPEN_RATIO','u64->f32',id)
  if not (math.abs(ratio)<.97) then return false,'battant en butee' end
  contact.door=id;contact.ratio=ratio
  call('OBJECT::_START_DOOR_SWING_AWAY_FROM_PLAYER','u64,f32,b->',id,math.clamp(.56+.08*approach,.58,.96),false)
  log(string.format('contact porte : demande d=%.2f ouverture=%.2f',gap,ratio))
 else
  local vx,vy,vz=call('ENTITY::GET_ENTITY_VELOCITY','h,i32->v3',q,-1)
  if not (vx*vx+vy*vy<16 and math.abs(vz)<2) then return false,'objet rapide' end
  if c and ((x-c.x)^2+(y-c.y)^2>.08^2 or vx*vx+vy*vy>.25^2 or math.abs(vz)>.25) then return true end
  local impulse=(if c then 1.35 elseif marker then math.clamp(1.7+.35*approach,1.8,3.2) else math.clamp(.85+.43*approach,1,3.2))-math.max(0,vx*fx+vy*fy)
  if impulse>.08 then
   if marker and not c then contact.retry=r.time+.20 end
   call('ENTITY::APPLY_FORCE_TO_ENTITY','h,i32,v3,v3,i32,b,b,b,b,b->',q,1,
    fx*impulse,fy*impulse,0,0,0,0,0,false,true,true,false,true)
  end
  log(string.format('contact mobile : d=%.2f impulsion=%.2f balise=%s renfort=%s modele=%s',gap,math.max(0,impulse),tostring(marker),tostring(c~=nil),tostring(contact.model)))
 end
 r.touchProp=contact;r.propCooldown=r.time+.42
 return true
end
local function mobileHit(r,p,batch,q,probe)
 local kind=contactType(r,p,q)
 if kind=='objet' then return propHit(r,p,batch,q,probe) end
 if batch.prop then return false,'mixte' end
 if kind~='pieton' and kind~='vehicule' then return false end
 local x,y,z=buffer.readf32(probe.pos,0),buffer.readf32(probe.pos,4),buffer.readf32(probe.pos,8)
 local fx,fy=-math.sin(batch.h),math.cos(batch.h)
 local dx,dy=x-batch.x,y-batch.y
 local f,side=dx*fx+dy*fy,dx*fy-dy*fx
 local height=z-batch.z-f*batch.slope
 local limit=math.max(probe.traffic or batch.reach,1.08)+.49
 if probe.traffic and not r.trafficNoted then
  r.trafficNoted=true;log(string.format('trafic sonde d=%.2f cote=%.2f',f,side))
 end
 -- A glancing panel outside the shove lane is a distance constraint,
 -- not permission to move it. Retest it on the next batch; a close or
 -- malformed return still takes the ordinary emergency path.
 if kind=='vehicule' and math.abs(side)>=laneWidth(kind) and math.abs(side)<1.06
  and f>.89 and f<=limit and height>.035 and height<1.79 then
  local vx,vy=call('ENTITY::GET_ENTITY_VELOCITY','h,i32->v3',q,-1)
  local flow=vx*fx+vy*fy
  if math.abs(flow)<110 then
   local reserve=.88+math.clamp(-flow*(r.driveDt+r.time-batch.time),0,1.8)
   batch.flank=math.min(batch.flank or math.huge,f-reserve)
   return true
  end
 end
 -- The extension may see a second car beyond both mandatory sweeps.
 -- It cannot be reached this step. Do not mask a nearer competing hit.
 if probe.traffic and f>batch.reach+.49 and batch.mobile and batch.mobile.q~=q then return true end
 if batch.mobile and batch.mobile.q~=q then
  if batch.mobile.f>batch.reach+.49 and batch.mobile.f>f then batch.mobile=nil
  else return false,'plusieurs cibles' end
 end
 if kind=='pieton' then
  local px,py,pz=call('ENTITY::GET_ENTITY_COORDS','h,b->v3',q,true)
  local ax,ay=px-batch.x,py-batch.y
  local front,lateral=ax*fx+ay*fy,ax*fy-ay*fx
  local root=pz-batch.z-front*batch.slope
  local now=(px-r.x)*fx+(py-r.y)*fy
  if not (now>=.055 and front>=.065 and front<=limit+.46 and math.abs(lateral)<laneWidth(kind) and root>-.32 and root<1.92) then
   return false,string.format('corps %.2f/%.2f/%.2f',front,lateral,root)
  end
  -- A hit with unusable coordinates is not enough on its own. Only recover
  -- an overlap with an identified, close, on-axis body. Never use a bystander.
  local precise=(px-x)^2+(py-y)^2<1.25^2 and height>-.30 and height<2.22
  if not precise and not (now<1.08 and math.abs(lateral)<.52 and x==0 and y==0 and z==0) then
   return false,string.format('echo incoherent %.2f/%.2f/%.2f',f,side,height)
  end
  f=if precise then math.clamp(f,front-.32,front) else front-.23
  side=lateral
  x,y=batch.x+fx*f+fy*side,batch.y+fy*f-fx*side
 elseif not (f>=-.19 and f<=limit and math.abs(side)<laneWidth(kind) and height>.035 and height<1.79) then
  return false,string.format('surface %.2f/%.2f/%.2f',f,side,height)
 end
 if not batch.mobile or batch.mobile.f>f then batch.mobile={q=q,kind=kind,x=x,y=y,f=f} end
 return true
end
local function canBump(r,p,hit)
 local q=hit.q
 if contactType(r,p,q)~=hit.kind then return false,'type' end
 if call('ENTITY::IS_ENTITY_A_MISSION_ENTITY','h->b',q) then return false,'mission' end
 if call('ENTITY::IS_ENTITY_ATTACHED','h->b',q) then return false,'attache' end
 if call('ENTITY::IS_ENTITY_DEAD','h->b',q) then return false,'mort' end
 if not call('ENTITY::IS_ENTITY_VISIBLE','h->b',q) or call('ENTITY::GET_ENTITY_ALPHA','h->i32',q)==0 then return false,'invisible' end
 if hit.kind=='pieton' then
  if call('PED::IS_PED_A_PLAYER','h->b',q) then return false,'joueur' end
  if not call('PED::IS_PED_HUMAN','h->b',q) then return false,'non humain' end
  if call('PED::IS_PED_IN_ANY_VEHICLE','h,b,b,b->b',q,true,false,false) then return false,'passager' end
 end
 local x,y,z=call('ENTITY::GET_ENTITY_COORDS','h,b->v3',q,true)
 local radius=if hit.kind=='pieton' then 1.25 else 7
 local range=(x-hit.x)^2+(y-hit.y)^2
 if not (range<radius^2 and math.abs(z-r.z)<2.2) then
  return false,string.format('position d=%.2f z=%.2f',math.sqrt(range),z-r.z)
 end
 return true
end
-- 1.0.2.1: RagdollParams is a pointer to a packed header, not the old
-- SET_PED_TO_RAGDOLL arguments. Short relax request; no lasting ped flags.
local function trip(c,closing)
 if c.loose then return 'actif' end
 local params=buffer.create(128)
 buffer.writeu32(params,0,0x4349E22B) -- relax: passive physical fall, not an undriven script pose
 buffer.writei32(params,4,math.floor(math.clamp(250+closing*19,290,740)))
 buffer.writei32(params,8,math.floor(math.clamp(620+closing*32,700,1450)))
 buffer.writei32(params,12,0)
 local ok,accepted=pcall(call,'PED::_REQUEST_RAGDOLL_FOR_PED','h,buf->b',c.q,params)
 return if not ok then 'indisponible' elseif accepted then 'demande' else 'refus'
end
-- Unlike the 097 force by itself, the launch has a measured speed floor.
-- Never accumulate velocity. The controller may erase the first few frames;
-- only replace a missing component for a short time and retain cross traffic.
local function launch(c,vx,vy,vz)
 if not c.ped or not c.loose or not call('PED::IS_PED_RAGDOLL','h->b',c.q) then c.untilTime=0;return end
 local along=vx*c.fx+vy*c.fy
 if not (math.abs(vx)<110 and math.abs(vy)<110 and math.abs(vz)<60) then return end
 local missing=c.goal-along
 if c.writes>=6 then return end
 if missing<.45 then
  if not (c.justLoose and vz+.45<c.up) then return end
  missing=0 -- never slow an already moving ped to add the missing lift
 end
 local side=if c.writes==0 and missing>0 then c.across else 0
 local lift=if (c.writes==0 or c.justLoose) and c.up>0 then math.max(vz,c.up) else vz
 c.justLoose=false
 call('ENTITY::SET_ENTITY_VELOCITY','h,v3->',c.q,vx+c.fx*missing+c.fy*side,vy+c.fy*missing-c.fx*side,lift)
 c.writes+=1
end
-- An earlier sweep can disappear *inside* the grille, or the game can
-- stop returning its handle. Never turn either case into one free step.
local function lostCar(r,c,why)
 local dx,dy=c.hx-r.x,c.hy-r.y
 local gap=dy*math.cos(r.h)-dx*math.sin(r.h)
 if not c.lost then
  c.lost=r.time
  log(string.format('trafic retenue %s phase=%s d=%.2f v=%.1f flux=%.2f ecritures=%d #%d modele=%s',why,
   if c.again then 'contact' else 'approche',gap,speed*3.6,c.flow or 0,c.writes or 0,c.serial or 0,tostring(c.model or '?')))
 end
 -- A missing distant return is not a collision at our nose. Short fresh
 -- sweeps may use only the room before the last observed surface, never
 -- a new impulse or clearance beyond it. Keep a reserve for incoming traffic.
 local room=gap-1.08-math.max(0,-(c.flow or 0))*(r.time-(c.t or r.time)+r.driveDt)
 if not c.again and room>.05 and r.time-c.lost<.65 then
  speed=math.min(speed,math.sqrt(32*room))
  r.freeStep=math.min(r.freeStep or math.huge,room)
  return
 end
 r.freeStep=0
 if r.time-c.lost>.25 then r.lostStop=true end
end
local function unavailable(r,p,c)
 if contactType(r,p,c.q)~=c.kind then return 'absent' end
 if call('ENTITY::GET_ENTITY_MODEL','h->u64',c.q)~=c.model then return 'modele' end
 if not call('ENTITY::IS_ENTITY_VISIBLE','h->b',c.q) or call('ENTITY::GET_ENTITY_ALPHA','h->i32',c.q)==0 then return 'invisible' end
 return nil
end
local function followContact(r,p,canRetry)
 local c=r.bumper
 if not c then return end
 local why=unavailable(r,p,c)
 if why then
  if c.ped then r.bumper=nil else lostCar(r,c,why) end
  return
 end
 if c.lost then c.lost=nil;c.expired=true;c.untilTime=0;r.freeStep=0;log('trafic recontrole') end
 local x,y,z=call('ENTITY::GET_ENTITY_COORDS','h,b->v3',c.q,true)
 local dx,dy=x-c.x,y-c.y
 if not (math.abs(dx)<60 and math.abs(dy)<60 and math.abs(z-c.z)<12) then
  if not c.ped then r.lostStop=true;r.freeStep=0 end
  r.bumper=nil;return
 end
 local advance=dx*c.fx+dy*c.fy
 c.advance=advance;c.dx=dx;c.dy=dy;c.dz=z-c.z
 local fx,fy=-math.sin(r.h),math.cos(r.h)
 local ax,ay=c.hx+dx-r.x,c.hy+dy-r.y
 local gap=ax*fx+ay*fy
 local side=math.abs(ax*fy-ay*fx)
 if not c.ped and gap< -1.42 and c.fx*fx+c.fy*fy>=.53 and side<1.32 and r.time<c.again then
  r.freeStep=0;return
 end
 if c.fx*fx+c.fy*fy<.53 or gap< -1.42 or gap>(if c.ped then 2.8 else 4.1) or side>(if c.ped then .87 else 1.32) or z-c.z>1.6 then
  r.bumper=nil;return
 end
 -- Even if velocity reads back as requested, release space only by measured XY.
 r.freeStep=math.min(r.freeStep or math.huge,math.max(0,gap-c.margin))
 -- Never launch an upright animation controller. A successful request alone
 -- did not give a physics body in 099. A refusal is not a reason to shove.
 if canRetry and c.ped and not c.loose and r.time<c.watch and math.abs(advance)<1.02 and gap<1.38 and gap>-.24 and side<.84 then
  if call('PED::IS_PED_RAGDOLL','h->b',c.q) then
   c.loose=true;c.justLoose=true;c.next=r.time;c.untilTime=r.time+.095
   log('chute active relax')
  end
 end
 if canRetry and c.ped and c.loose and gap>-.24 and r.time<=c.untilTime and c.writes<6
  and advance> -1 and advance<1.6 and gap<1.45 and r.time>=c.next then
  c.next=r.time+.025
  if not canBump(r,p,{q=c.q,kind=c.kind,x=c.hx+dx,y=c.hy+dy}) then c.untilTime=0;c.watch=0;return end
  local vx,vy,vz=call('ENTITY::GET_ENTITY_VELOCITY','h,i32->v3',c.q,-1)
  launch(c,vx,vy,vz)
 end
end
-- Bridge a missing last capsule when the hit is at the nose of the wheel.
-- A stale handle, change of heading, new blocker or lateral escape cancels it.
local function recentSurface(r,p)
 local a=r.nearby;r.nearby=nil
 if not a or math.abs(r.h-a.h)>.10 then return nil end
 local car=a.kind=='vehicule'
 if r.time-a.t>(if car then .23 else .15) and not a.lost then return nil end
 local why=unavailable(r,p,a)
 if why then
  if car then lostCar(r,a,why);r.nearby=a end
  return nil
 end
 if a.lost then
  r.freeStep=0;log('trafic recontrole');return nil
 end
 local x,y,z=call('ENTITY::GET_ENTITY_COORDS','h,b->v3',a.q,true)
 -- Follow oncoming bumpers as well: a fast car can move more than .75 m
 -- between sweeps. Never carry the latch through a sideways exit or warp.
 local dx,dy=x-a.x,y-a.y
 local elapsed=r.time-a.t
 local closing=math.max(0,dx*math.sin(a.h)-dy*math.cos(a.h))
 if not (math.abs(z-a.z)<.4 and dx*dx+dy*dy<(.75+math.min(1.7,elapsed*32))^2
  and math.abs(dx*math.cos(a.h)+dy*math.sin(a.h))<.64) then return nil end
 if closing>.74 then
  local vx,vy=call('ENTITY::GET_ENTITY_VELOCITY','h,i32->v3',a.q,-1)
  if math.abs(closing-(vx*math.sin(a.h)-vy*math.cos(a.h))*elapsed)>.55 then return nil end
 end
 local hx,hy=a.hx+(x-a.x),a.hy+(y-a.y)
 local f=(hy-r.y)*math.cos(r.h)-(hx-r.x)*math.sin(r.h)
 local side=(hx-r.x)*math.cos(r.h)+(hy-r.y)*math.sin(r.h)
 if a.kind=='pieton' and (y-r.y)*math.cos(r.h)-(x-r.x)*math.sin(r.h)<.055 then return nil end
 if car and f<-.22 and math.abs(side)<laneWidth(a.kind) then
  r.freeStep=0;r.lostStop=true;log('trafic croisement');return nil
 end
 if f>=-.22 and (car or a.guard or f<=.82+speed*r.driveDt) and math.abs(side)<laneWidth(a.kind) then
  -- A lost echo with .79 m remaining is not free road either. Retain the
  -- original deadline, so inferred hits cannot keep renewing themselves.
  return {q=a.q,kind=a.kind,x=hx,y=hy,tracked=a}
 end
 return nil
end
local bump
do -- Keep private collision helpers out of the long-lived top-level register set.
-- Protection is about permissions, not distance. A flagged actor several
-- metres ahead sets a stopping line, not an instant, latched kill switch.
-- Only use a measured surface, never the pivot of an unverified vehicle.
local function yieldTo(r,hit,along,side)
 local q=hit.q
 local ped=hit.kind=='pieton'
 if not (math.abs(side)<laneWidth(hit.kind) and along>0) then return false end
 local margin=if ped then .66 else .99
 local active=r.yielding==q and r.time<(r.yieldUntil or 0)
 if along<margin-.02 and not active then return false end
 local x,y,z=call('ENTITY::GET_ENTITY_COORDS','h,b->v3',q,true)
 if not ((x-hit.x)^2+(y-hit.y)^2<(if ped then 1.25 else 7)^2 and math.abs(z-r.z)<2.2) then return false end
 local vx,vy=call('ENTITY::GET_ENTITY_VELOCITY','h,i32->v3',q,-1)
 local closing=vx*math.sin(r.h)-vy*math.cos(r.h)
 if not (math.abs(closing)<110) then return false end
 local room=math.max(0,along-margin-math.clamp(closing*r.driveDt,0,1.35))
 if not active then log(string.format('approche %s mission d=%.2f v=%.1f',hit.kind,along,speed*3.6)) end
 r.yielding=q;r.yieldUntil=r.time+.22
 r.freeStep=math.min(r.freeStep or math.huge,room)
 speed=math.min(speed,math.max(.36,math.sqrt(32*room)))
 r.nearby=hit.tracked or {q=q,kind=hit.kind,t=r.time,h=r.h,x=x,y=y,z=z,hx=hit.x,hy=hit.y,guard=true,model=call('ENTITY::GET_ENTITY_MODEL','h->u64',q)}
 return true
end
-- All vehicles: do not activate physics or assign a velocity.
-- Space comes from the actual panel, never from a successful force call.
local function freeCar(q)
 return call('ENTITY::DOES_ENTITY_HAVE_PHYSICS','h->b',q)==true and call('ENTITY::_IS_ENTITY_FROZEN','h->b',q)==false
end
local function nudge(c,force,side)
 call('ENTITY::APPLY_FORCE_TO_ENTITY','h,i32,v3,v3,i32,b,b,b,b,b->',c.q,1,
  c.fx*force+c.fy*side,c.fy*force-c.fx*side,0,0,0,0,0,false,true,true,false,true)
 c.pulses+=1
end
local function pressure(r,c,hit,along,side,flow,fx,fy)
 -- canBump already rechecked the actor and followContact checked the model.
 if not r.pressProp or hit.tracked or hit.flank or r.flight or r.safety or r.stepMs>150 or c.lost or c.expired
  or along<.04 or along>.98 or math.abs(side)>=laneWidth('vehicule') or fx*c.fx+fy*c.fy<.94 then return end
 if r.time<c.pressAt or flow>.56 or flow>=speed then return end
 if r.time<c.again and (c.pulses>=4 or r.time>c.pressEnd) then return end
 local progress=c.advance or 0
 local dx,dy=c.dx or 0,c.dy or 0
 if not (c.dz and math.abs(c.dz)<.45 and math.abs(dx*c.fy-dy*c.fx)<.54 and progress>-.44) then return end
 -- One bounded burst per physical contact. A resisted car cannot receive
 -- endless force. Re-arm on a real new approach or a deliberate new press.
 if r.time>=c.again and (c.released or (progress>=.30 and (r.x-c.rx)*c.fx+(r.y-c.ry)*c.fy>=.26)) then
  return true
 end
 if c.pulses>=4 or r.time>c.pressEnd or progress>=.30 or not freeCar(c.q) then return end
 local force=math.clamp(math.min(3.1,c.goal)+.24*c.pulses-math.max(0,flow)-1.4*math.max(0,progress),1.25,3.4)
 c.pressAt=r.time+.16
 nudge(c,force,0)
 log(string.format('appui suivi %d/4 d=%.2f avance=%.2f flux=%.2f force=%.2f',c.pulses,along,progress,flow,force))
end
bump=function(r,p,hit)
 local q=hit.q
 local fx,fy=-math.sin(r.h),math.cos(r.h)
 local dx,dy=hit.x-r.x,hit.y-r.y
 local along,side=dx*fx+dy*fy,dx*fy-dy*fx
 if not (along>=-.28 and math.abs(side)<laneWidth(hit.kind)+.035) then return false,string.format('decale %.2f/%.2f',along,side) end
 local safe,reason=canBump(r,p,hit)
 if not safe then
  if reason=='mission' and yieldTo(r,hit,along,side) then return true end
  return false,reason
 end
 -- Reserve the opposing car's travel during the next physics step. Never
 -- extrapolate sideways into another lane or kick a stationary car at range.
 local ped=hit.kind=='pieton'
 local vx,vy,vz=call('ENTITY::GET_ENTITY_VELOCITY','h,i32->v3',q,-1)
 local flow=vx*fx+vy*fy
 if not (math.abs(vx)<110 and math.abs(vy)<110 and math.abs(vz)<60) then return false,'vitesse' end
 local approach=if ped then 0 else math.clamp(-flow*r.driveDt,0,2.4)
 local parked=not ped and vx*vx+vy*vy<.65^2 and math.abs(vz)<.85
 -- Give the shell some more clearance at a parked bumper. Reduce the
 -- closing step rather than moving the prop through the front of the car.
 local margin=if ped then .54 elseif parked then .84 else .62
 local bufferGap=margin+approach
 if not ped and along>margin and flow<speed then
  local v=if parked then 6.5 else 14
  speed=math.min(speed,math.max(flow,0)+math.sqrt(v*v+70*math.max(0,along-bufferGap)))
 end
 r.freeStep=math.min(r.freeStep or math.huge,math.max(0,along-bufferGap))
 r.nearby=nil
 if along>(if parked then .94 else .78)+math.min(.34,approach) then
  if hit.tracked then r.nearby=hit.tracked
  elseif (not ped or along<=math.min(4.4,1.04+(speed+26)*math.max(.034,r.driveDt))) and (not r.bumper or r.bumper.q~=q) then
   local x,y,z=call('ENTITY::GET_ENTITY_COORDS','h,b->v3',q,true)
   r.nearby={q=q,kind=hit.kind,t=r.time,h=r.h,x=x,y=y,z=z,hx=hit.x,hy=hit.y,flow=flow,parked=parked,model=call('ENTITY::GET_ENTITY_MODEL','h->u64',q)}
  end
  return true
 end
 local closing=math.min(speed+5,speed-flow)
 -- A closing car contact is enough, even on the first sweep from rest.
 -- Keep the pedestrian threshold and do not shove departing traffic.
 local c0=r.bumper
 if c0 and c0.q==q and c0.ped~=ped then return false,'type change' end
 -- If our own nudge gets a stopped car rolling, NEVER escalate to a
 -- traffic launch while that same bumper is still in our contact envelope.
 if c0 and c0.q==q and not ped then
  -- A moving car that subsequently stops is not a new parked contact.
  -- No second burst on an unbroken traffic contact, even after the timer.
  local fresh=parked and c0.parked and pressure(r,c0,hit,along,side,flow,fx,fy)
  if not fresh then
   speed=math.min(speed,math.max(0,flow)+math.max(.55,speed*math.exp(-3*r.driveDt)))
   return true
  end
 end
 if closing<=0 or (ped and (closing<=.15 or speed<.48)) then return true end
 if c0 and c0.q==q and ped then
  speed=math.min(speed,math.max(0,flow)+math.max(.55,speed*math.exp(-3*r.driveDt)))
  return true
 end
 if not ped and not freeCar(q) then return false,'vehicule sans physique ou gele' end
 local push=if ped then math.clamp(1+.55*closing,1.3,10.5) elseif parked then math.clamp(1.85+.17*closing,1.85,3.1) else math.clamp(.85+.16*closing,1.1,2.4)
 local lateral=math.clamp(side*2.7,-.85,.85)
 if math.abs(lateral)<.12 then lateral=0 end
 local across=push*lateral*(if ped then .8 elseif parked then .30 else .20)
 local up=if ped then math.min(2.35,.17*push+.22) else 0
 local x,y,z=call('ENTITY::GET_ENTITY_COORDS','h,b->v3',q,true)
 local goal=if ped then math.min(math.clamp(2+speed*.71+closing*.14,3,18),math.max(0,flow)+24) else push
 local c={q=q,kind=hit.kind,check=r.time+(if ped then .86 else .82),flow=flow,fx=fx,fy=fy,x=x,y=y,z=z,ped=ped,
  hx=hit.x,hy=hit.y,goal=goal,across=across,parked=parked,margin=margin,up=if ped then math.clamp(1.45+.19*closing,2,4.9) else 0,
  writes=0,watch=r.time+.70,loose=ped and call('PED::IS_PED_RAGDOLL','h->b',q),model=call('ENTITY::GET_ENTITY_MODEL','h->u64',q),again=r.time+.88,next=r.time+.025,untilTime=if ped then r.time+.22 else 0}
 if not ped then
  c.rx=r.x;c.ry=r.y;c.pulses=0;c.pressAt=r.time+.145;c.pressEnd=r.time+.76
  c.lateCheck=r.time+2.10
 end
 observe(r,c)
 if ped then
  if closing>=1.15 then
   c.fall=trip(c,closing)
   if not c.loose then c.loose=call('PED::IS_PED_RAGDOLL','h->b',q) end
  end
  log(string.format('chute pieton relax=%s ecart=%.2f',c.fall or 'lent',side))
 end
 if not ped then
  nudge(c,push,across)
 elseif c.loose then
  call('ENTITY::APPLY_FORCE_TO_ENTITY','h,i32,v3,v3,i32,b,b,b,b,b->',q,1,
    fx*push+fy*across,fy*push-fx*across,up,0,0,0,0,false,true,true,false,true)
  c.pulses=1
  launch(c,vx,vy,vz)
 end
 r.bumper=c
 local before=speed
 speed=math.min(speed,math.max(0,flow)+speed*(if ped then .80 else .51))
 log(string.format('%s %s d=%.2f %s=%.2f %.1f -> %.1f km/h',if parked then 'appui stationne' elseif not ped then 'contact roulant' elseif not c.loose then 'attente' else 'projection',hit.kind,along,if not ped then 'force' else 'cible_m/s',goal,before*3.6,speed*3.6))
 return true
end
end -- bump helpers
-- Two overlapping swept volumes, with the lower start in front of the MR01 shell.
-- Advance only on a complete, recent pair taken along this heading. No stale pass.
local function heldWeapon(r,p)
 -- The gun can still be in hand between aim sessions. Keep the extra
 -- collision sweep for the exact equipped handle during low carry too.
 local ok,q=pcall(call,'WEAPON::GET_CURRENT_PED_WEAPON_ENTITY_INDEX','h,i32->h',p,0)
 if ok and type(q)=='string' and #q==16 and q~=nullHandle and q~=p and q~=r.obj then return q end
 return nil
end
-- Only an existing object that GTA confirms is directly linked to the rider
-- may be counted as equipment. Never generalise from a distance or model hash.
local function carriedObject(r,p,q)
 if contactType(r,p,q)~='objet' then return false end
 return call('ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY','h,h->b',q,p)
end
local function contactInfo(r,q,probe,batch)
 local ax,ay=buffer.readf32(probe.pos,0)-batch.x,buffer.readf32(probe.pos,4)-batch.y
 local f=-math.sin(batch.h)*ax+math.cos(batch.h)*ay
 local side=math.cos(batch.h)*ax+math.sin(batch.h)*ay
 local ok,id=pcall(call,'ENTITY::GET_ENTITY_MODEL','h->u64',q)
 log(string.format('sonde %d modele=%s avant=%.2f lateral=%.2f hauteur=%.2f vise=%s tir=%s',probe.level,if ok then tostring(id) else '?',f,side,buffer.readf32(probe.pos,8)-batch.z,tostring(r.scope),tostring(r.shot)))
end
-- A forward capsule also hits the road on a ramp. Only a world hit with a
-- road-like normal AND a matching local ground sample may continue. A prop,
-- wall, unknown normal, or second blocker never inherits this exception.
-- Check height continuity independently of triangle normals. A near-flat
-- traverse can cross facets reporting nZ=.21. A vertical step cannot pass
-- these longitudinal samples and their lateral support check.
local function profileAt(x,y,f,h)
 local fx,fy=-math.sin(h),math.cos(h)
 local a=floorAt(x-.16*fx,y-.16*fy,f+.45)
 local b=floorAt(x+.16*fx,y+.16*fy,f+.45)
 if not (a and b and math.abs(a-f)<.225 and math.abs(b-f)<.225 and math.abs(b-a)<.406) then return nil end
 local l=floorAt(x-.12*fy,y+.12*fx,f+.42)
 local u=floorAt(x+.12*fy,y-.12*fx,f+.42)
 if not (l and u and math.abs(l-f)<.178 and math.abs(u-f)<.178 and math.abs(u-l)<.26) then return nil end
 return (b-a)/.32,(f-a)/.16
end
local function rampSurface(r,b,probe)
 local nz=buffer.readf32(probe.norm,8)
 if not (nz>=.52 and nz<=1.02) then return false end
 local x,y,z=buffer.readf32(probe.pos,0),buffer.readf32(probe.pos,4),buffer.readf32(probe.pos,8)
 local fx,fy=-math.sin(b.h),math.cos(b.h)
 local f=(x-b.x)*fx+(y-b.y)*fy
 local lateral=(x-b.x)*fy-(y-b.y)*fx
 if not (f>=-.08 and f<b.reach+.58 and math.abs(lateral)<.73 and math.abs(z-b.z)<.38+1.32*math.max(0,f)+b.drop) then return false end
 local floor,n=floorAt(x,y,z+.43)
 if not (floor and n>0 and n<=1.02 and math.abs(floor-z)<.34) then return false end
 local ny,nx=buffer.readf32(probe.norm,4),buffer.readf32(probe.norm,0)
 local rise=-(nx*fx+ny*fy)/nz
 local strong=n>=.73 and nz>=.735 and math.abs(floor-z)<.113 and math.abs(lateral)<.42 and math.abs(rise)<.94
 if not strong then
  local pitch=profileAt(x,y,floor,b.h)
  if not pitch then return false end
  -- Allow a radius offset on a verified climb or at the bottom of a
  -- descent. A flat overhead obstruction or a vertical face fails.
  if math.abs(floor-z)>.17 and not (z>floor and ((pitch>.11 and math.abs(rise-pitch)<.42) or (b.slope<-.03 and nz>.82 and floor<=b.z+.015))) then return false end
  if math.abs(lateral)>.18 then
   local middle=floorAt(b.x+fx*f,b.y+fy*f,floor+.57)
   if not (middle and math.abs(middle-floor)<.095+math.abs(lateral)*.94) then return false end
  end
  rise=pitch
 end
 if not b.edge or f-.14<b.edge then b.rise=rise end
 b.edge=math.min(b.edge or math.huge,math.max(.14,f-.14))
 if r.time>=(r.bankAt or 0) then
  log(string.format('relief sol pente=%.2f d=%.2f profil=%s',rise,f,tostring(not strong)));r.bankAt=r.time+.85
 end
 return true
end
-- All intermediate floor checks and the flight integration are transactional.
-- Carry the velocity of a sustained climb across a crest, not a single kerb.
local GRAVITY=14.5
local function track(r,dist,dt)
 if dist<=.00001 then return false,false end
 local dx,dy=-math.sin(r.h)*dist,math.cos(r.h)*dist
 local count=math.max(1,math.ceil(dist/.22));local ds=dist/count;local step=dt/count
 local ground=r.ground or r.z
 local z,v=r.z,r.flight
 local grade,run=r.grade or 0,r.ascent or 0
 local lift,land,road=nil,nil,0
 local hold=r.settle or 0
 for j=1,count do
  local px,py=r.x+dx*j/count,r.y+dy*j/count
  local f,nz=floorAt(px,py,ground+.62)
  if not f or f~=f then return false,true end
  local dh=f-ground
  local regular=math.abs(dh)<=math.max(.18,.93*ds+.035) and (nz==0 or (nz>.71 and nz<=1.02))
  if not regular then
   local pitch,incoming=nil,nil
   if nz>0 and nz<=1.02 and math.abs(dh)<=math.min(.31,1.27*ds+.05) then
    pitch,incoming=profileAt(px,py,f,r.h)
   end
   if not pitch or math.min(math.abs(dh-pitch*ds),math.abs(dh-incoming*ds))>.062+.39*ds then
    if r.time>=(r.stepNote or 0) then log(string.format('relief bloque delta=%.2f nZ=%.2f',dh,nz));r.stepNote=r.time+.8 end
    return false,true
   end
   if r.time>=(r.rollNote or 0) then log(string.format('relief continu delta=%.2f nZ=%.2f',dh,nz));r.rollNote=r.time+.9 end
  end
  local slope=dh/ds
  road=if math.abs(slope)<1.28 then slope else 0
  if not v then
   -- Require a real loss of uphill support. The vertical speed follows the
   -- incoming tangent and is capped independently of horizontal speed.
   if speed>=8.25 and run>=.62 and grade>=.135 and grade-slope>.018+GRAVITY*.42/(speed*speed) and grade*speed>=1.68
     and slope<grade*.92 and slope*speed<8.25 and math.abs(slope)<1.02 and not r.freeStep and r.time>=hold then
    v=math.min(8.6,grade*speed*1.08);lift=v;run=0
   elseif slope>.065 and slope<1.28 then
    grade+=(slope-grade)*(1-math.exp(-ds/.34));run+=ds
   else grade=0;run=0 end
  end
  if v then
   z+=v*step-.5*GRAVITY*step*step;v-=GRAVITY*step
   if z<=f+.0001 then
    z=f;v=nil;land=true;run=0;grade=0;hold=r.time+.28
   end
  else z=f end
  ground=f
 end
 r.x,r.y,r.z=r.x+dx,r.y+dy,z;r.travel+=dist
 r.grade,r.ascent,r.flight,r.ground,r.settle=grade,run,v,ground,hold
 r.road=road
 if lift then log(string.format('saut %.1f km/h vz=%.2f',speed*3.6,lift)) end
 if land then log('reception sol') end
 return true,false
end
-- Gravity must continue even when steering into a wall, braking to zero or
-- waiting for an asynchronous sweep. Never consume a rejected horizontal step.
local function fallInPlace(r,dt,hit)
 local v=if hit then math.min(0,r.flight) else r.flight
 r.z+=v*dt-.5*GRAVITY*dt*dt;r.flight=v-GRAVITY*dt
 if r.z<=r.ground then
  r.z=r.ground;r.flight=nil;r.grade=0;r.ascent=0;r.settle=r.time+.28;log('reception verticale')
 end
end
-- Advisory only: give the rider room to slow down before a vertical wall
-- enters the mandatory short sweeps. No extra clearance, no target writes.
local function anticipate(r,p,prior,dt)
 local w=r.warning
 local rolling=speed>3 and not r.flight and math.abs(r.road or 0)<.24 and not r.freeStep
 local fx,fy=-math.sin(r.h),math.cos(r.h)
 if w and w.id then
  local st=call('SHAPETEST::GET_SHAPE_TEST_RESULT','i32,buf,buf,buf,buf,b->u32',w.id,w.hit,w.pos,w.normal,w.entity,false)
  if st~=1 or r.time-w.at>.19 then
   w.id=nil;w.x=nil
   if rolling and st==2 and buffer.readi32(w.hit,0)~=0 and r.time-w.at<.15 and math.abs(w.h-r.h)<.085 then
    local q=buffer.tostring(w.entity)
    local kind=contactType(r,p,q)
    w.target=nil
    local nx,ny,nz=buffer.readf32(w.normal,0),buffer.readf32(w.normal,4),buffer.readf32(w.normal,8)
    -- Read-only early approach. No ragdoll, force or refusal at range.
    if kind=='pieton' or kind=='vehicule' then
     if call('ENTITY::IS_ENTITY_A_MISSION_ENTITY','h->b',q) then w.target=2
     elseif kind=='vehicule' then
      local vx,vy=call('ENTITY::GET_ENTITY_VELOCITY','h,i32->v3',q,-1)
      local flow=vx*fx+vy*fy
      if flow<speed-1 then w.target=if vx*vx+vy*vy<.65^2 then 7 else math.max(0,flow)+14 end
     end
    end
    if w.target or (kind=='decor' or kind=='objet') and math.abs(nz)<.38 and nx*fx+ny*fy<-.65 then
     w.x=buffer.readf32(w.pos,0);w.y=buffer.readf32(w.pos,4);w.untilTime=r.time+.11
    end
   end
  end
 end
 if not rolling then if w then w.x=nil end;return end
 if not w then
  w={hit=buffer.create(16),pos=buffer.create(16),normal=buffer.create(16),entity=buffer.create(16)};r.warning=w
 end
 if w.x and r.time<w.untilTime then
  local dx,dy=w.x-r.x,w.y-r.y
  local d=dx*fx+dy*fy
  if d>.55 and d<42 and math.abs(dx*fy-dy*fx)<.43 then
   local cap=math.max(3,prior-21*dt,math.sqrt((w.target or 0)^2+27*math.max(0,d-1.1-.17*speed)))
   if cap<speed then
    if r.time>=(r.earlyAt or 0) then
     log(string.format('freinage anticipe d=%.1f v=%.1f type=%s',d,speed*3.6,if w.target then 'mobile' else 'fixe'));r.earlyAt=r.time+1.6
    end
    speed=cap
   end
  else w.x=nil end
 end
 if not w.id and r.time>=(w.next or 0) then
  local far=math.min(40,2+.32*speed+speed*speed/27)
  local slope=r.road or 0
  local id=call('SHAPETEST::START_SHAPE_TEST_CAPSULE','v3,v3,f32,i32,h,i32->i32',
   r.x+fx,r.y+fy,r.z+.93+slope,r.x+fx*far,r.y+fy*far,r.z+.93+slope*far,.24,31,p,7)
  if id and id~=0 and id~=-1 then
   -- Reused output blocks may retain the previous hit on a miss.
   buffer.fill(w.hit,0,0);buffer.fill(w.pos,0,0);buffer.fill(w.normal,0,0);buffer.fill(w.entity,0,0)
   w.id=id;w.at=r.time;w.h=r.h
  end
  w.next=r.time+.055
 end
end
local clearPath
do
-- A descending sweep may finish below the road AFTER the wheel has landed.
-- An underside can never clear the path. On a low, backwards-facing return
-- under the projected lane, re-sweep once from the ground, holding XY only.
local function groundRetry(r,b,probe)
 if r.flight or r.bankRetry and not b.bankRetry then return false end
 local nz=buffer.readf32(probe.norm,8)
 if not (nz>=-1.02 and nz<-.76) then return false end
 local x,y,z=buffer.readf32(probe.pos,0),buffer.readf32(probe.pos,4),buffer.readf32(probe.pos,8)
 local fx,fy=-math.sin(b.h),math.cos(b.h)
 local f=(x-b.x)*fx+(y-b.y)*fy
 local side=(x-b.x)*fy-(y-b.y)*fx
 if not (f>=-.12 and f<=b.reach+.53 and math.abs(side)<.50) then return false end
 local landed=b.air and b.slope<0 and r.time<=(r.settle or 0)
 local floor,n=floorAt(x,y,math.max(z+.48,r.z+.52))
 if not (floor and n>.51 and n<=1.02 and z-floor>-.62) then return false end
 if z-floor>=.11 and not (landed and z-b.z<-.24 and z-floor<.36) then return false end
 if not landed and (math.abs(z-floor)>.085 or math.abs(floor-r.z)>.19) then return false end
 return profileAt(x,y,floor,b.h)~=nil
end
-- GET_SHAPE_TEST_RESULT writes into these buffers synchronously. Pending
-- batches return before issuance; no pending slot is shared with a new pass.
local function capsule(r,list,id,level,held,traffic)
 if not id or id==0 or id==-1 then list.invalid=true;return end
 local slots=r.slots
 if not slots then slots={};r.slots=slots end
 local p=slots[level]
 if not p then
  p={level=level,hit=buffer.create(16),pos=buffer.create(16),norm=buffer.create(16),entity=buffer.create(16)}
  slots[level]=p
 else
  buffer.fill(p.hit,0,0);buffer.fill(p.pos,0,0);buffer.fill(p.norm,0,0);buffer.fill(p.entity,0,0)
 end
 p.id=id;p.done=false;p.held=held;p.traffic=traffic
 table.insert(list,p)
end
clearPath=function(r,p,want)
 r.freeStep=nil;r.lostStop=false
 local held=if want or r.probes then heldWeapon(r,p) else nil
 local batch=r.probes;local clear=false
 if batch then
  local waiting=false
  for _,probe in ipairs(batch) do
   if not probe.done then
    local state=call('SHAPETEST::GET_SHAPE_TEST_RESULT','i32,buf,buf,buf,buf,b->u32',probe.id,probe.hit,probe.pos,probe.norm,probe.entity,false)
    if state==1 then waiting=true
    else
     probe.done=true
     if state~=2 then batch.invalid=true
     elseif buffer.readi32(probe.hit,0)~=0 then
      local q=buffer.tostring(probe.entity)
      -- The third capsule excludes the gun, NOT its owner. 084 braked on its
      -- own rider. Exclude only the two exact handles; inspect every other result.
      local gear=false
      if batch.armed and q~=p and q~=r.obj and q~=nullHandle and q~=held then
       local ok,res=pcall(carriedObject,r,p,q);gear=ok and res==true
      end
      if probe.traffic and contactType(r,p,q)~='vehicule' then
       -- Supplement only: the mandatory mixed tests still evaluate all types.
      elseif q==nullHandle and groundRetry(r,batch,probe) then
       if not batch.bankRetry then log(if batch.air then 'reception resonde sol' else 'relief resonde sol') end
       batch.bankRetry=true;batch.recheck=true;batch.level=true
      elseif q==nullHandle and rampSurface(r,batch,probe) then
       -- Still consume every other result, including armed overlap probes.
      elseif q==nullHandle and not r.flight and buffer.readf32(probe.norm,8)>=.70
       and buffer.readf32(probe.norm,8)<=1.02 and (batch.bankRetry or not r.bankRetry) then
       -- Ambiguous upward face: a fresh sweep from the actual position,
       -- with no XY travel. A second unconfirmed face is a solid obstacle.
       batch.bankRetry=true;batch.recheck=true
      elseif q==nullHandle and r.flight and r.flight>0 and not batch.air and buffer.readf32(probe.norm,8)<-.70 then
       -- This downward-facing echo predates takeoff. Hold XY and resweep
       -- from the airborne position; a real ceiling still blocks next tick.
       batch.recheck=true;log('relief reprise en vol')
      elseif gear then
       if r.gear~=q then r.gear=q;log('sonde : accessoire lie au pilote');pcall(contactInfo,r,q,probe,batch) end
       if batch.exclude~=q then batch.recheck=true;r.extraProbe=q end
      elseif q==p or q==r.obj then
       if not r.selfNoted then log('sonde '..probe.level..' : '..(if q==p then 'pilote' else 'roue')..' exclu');r.selfNoted=true end
      elseif (q==held or q==probe.held) and held~=probe.held then
       batch.recheck=true -- changed weapon during the sweep; withhold travel until retested
      elseif q==probe.held and q==held then
       if not r.weaponProbe then log('sonde : arme en main, controle avant supplementaire');r.weaponProbe=true end
      else
       local read,mobile,why=pcall(mobileHit,r,p,batch,q,probe)
       if not batch.hit and not (read and mobile) then
        batch.hit=true;obstacle(r,p,q,if read then why else mobile)
        if q==nullHandle and r.time>=(r.faceNote or 0) then
         log(string.format('relief face hauteur=%.2f nZ=%.2f',buffer.readf32(probe.pos,8)-batch.z,buffer.readf32(probe.norm,8)))
         r.faceNote=r.time+.8
        end
        if batch.armed and q~=nullHandle and r.lastDetail~=q then
         pcall(contactInfo,r,q,probe,batch)
         r.lastDetail=q
         log(string.format('sonde %d impact relatif %.2f %.2f %.2f',probe.level,buffer.readf32(probe.pos,0)-r.x,buffer.readf32(probe.pos,4)-r.y,buffer.readf32(probe.pos,8)-r.z))
        end
       end
      end
     end
    end
   end
  end
  if r.touchProp then
   if waiting or not batch.prop or batch.prop.q~=r.touchProp.q or r.touchProp.clear>0 then r.touchProp.retry=nil end
   if batch.prop then r.touchProp.clear=0 end
  end
  if waiting and r.time-batch.time<.25 then return false,batch.hit or batch.invalid end
  if waiting or r.time-batch.time>=.16 then batch.invalid=true end
  r.bankRetry=batch.bankRetry or false
  clear=not waiting and not batch.recheck and not batch.invalid and not batch.hit and r.time-batch.time<.16 and math.abs(r.h-batch.h)<.20
  if clear and want then
   -- Never consume clearance from the previous ray if the new end point
   -- leaves the tested capsule. Delayed probes do not create distance debt.
   local ds=speed*(r.driveDt or 0)
   local dx,dy=r.x-batch.x-math.sin(r.h)*ds,r.y-batch.y+math.cos(r.h)*ds
   local along=dy*math.cos(batch.h)-dx*math.sin(batch.h)
   local lateral=math.abs(dx*math.cos(batch.h)+dy*math.sin(batch.h))
   local passed=(r.y-batch.y)*math.cos(batch.h)-(r.x-batch.x)*math.sin(batch.h)
   if along>batch.reach-.24 or lateral>.16 or math.abs(r.z-batch.z-batch.slope*passed)>.30 then clear=false end
   if clear and batch.flank then
    local room=math.max(0,batch.flank-passed)
    r.freeStep=room;speed=math.min(speed,math.max(.45,math.sqrt(32*room)))
   end
  end
  r.probes=nil
 end
 local blocked=r.time<(r.blockedUntil or 0) or (batch and (batch.hit or batch.invalid))
 if want then
  local fx,fy=-math.sin(r.h),math.cos(r.h)
  -- Each result is evaluated one frame later. Include travel both at
  -- issuance and on receipt (2 x 80 ms), with headroom for acceleration.
  local reach=.72+.17*speed
  local extra=r.extraProbe
  if extra then
   local ok,linked=pcall(carriedObject,r,p,extra)
   if not r.gun or not ok or not linked then extra=nil;r.extraProbe=nil end
  end
  local drop=math.max(0,r.z-(r.ground or r.z))
  local slope=math.clamp((batch and batch.rise) or r.road or 0,-1.08,1.19)
  if r.flight then slope=math.clamp(r.flight/math.max(5,speed),-.64,.55)
  elseif batch and (batch.air or batch.level) then slope=math.clamp(r.road or 0,-.8,.8) end
  local nextBatch={reach=reach,air=r.flight~=nil,h=r.h,time=r.time,x=r.x,y=r.y,z=r.z,armed=r.gun,exclude=extra,drop=drop,slope=slope}
  if clear and batch.edge then
   local passed=(r.y-batch.y)*math.cos(batch.h)-(r.x-batch.x)*math.sin(batch.h)
   r.edgeStep=math.max(.14,batch.edge-passed)
  else r.edgeStep=nil end
  -- The previous pass has cleared the next displacement before we advance.
  -- During continuous forward fire sweep toward the front of the rider, not
  -- out from the chest. Keep close coverage on startup, turns and after a gap.
  local forward=r.gun and speed<=25/3.6 and clear and not blocked and not batch.mobile and r.travel>0 and math.abs(batch.h-r.h)<.035 and speed>1
  if forward then reach=math.max(.92,reach) end
  -- A hit on the held weapon is not clearance. Require a second forward sweep
  -- ignoring that exact handle in the same batch, without masking world props.
  local lowCarry=held and not r.gun
  for i=1,(if lowCarry then 6 elseif extra then 5 elseif held then 3 else 2) do
   if (i==3 and not held) or ((i==4 or i==5) and not extra) then continue end
   local low=i==1 or i==4 or i==6
   local start=if low then .43 elseif i==3 then .61 else .14
   local z=r.z+(if low then .58 else 1.17)
   local finish=reach
   if forward then start,finish=reach,.73
   elseif i>=3 then start,finish=math.max(reach,1.08),start end
   local ignore=if i==3 or i==6 then held elseif i>=4 then extra else p
   local id=call('SHAPETEST::START_SHAPE_TEST_CAPSULE','v3,v3,f32,i32,h,i32->i32',r.x+fx*start,r.y+fy*start,z+start*slope,r.x+fx*finish,r.y+fy*finish,z+finish*slope,.32,31,ignore,7)
   capsule(r,nextBatch,id,if i==6 then 7 else i,if i~=3 and i~=6 then held else nil,nil)
  end
  -- Extra traffic channel: a rifle, ankle or a rising bank may be the
  -- first result of both mixed capsules. Start close to the nose and cover
  -- an additional frame of closing speed. Keep the two mixed probes mandatory.
  local horizon=reach+math.min(2.4,.28+28*r.driveDt)
  local high=r.z+.79
  local traffic=call('SHAPETEST::START_SHAPE_TEST_CAPSULE','v3,v3,f32,i32,h,i32->i32',
   r.x+fx*.09,r.y+fy*.09,high+.09*slope,r.x+fx*horizon,r.y+fy*horizon,high+horizon*slope,.39,2,p,7)
  capsule(r,nextBatch,traffic,6,nil,horizon)
  if nextBatch.invalid then
   if r.time>=(r.probeNote or 0) then log('sonde indisponible - frein');r.probeNote=r.time+3 end
   blocked=true
  end
  r.probes=nextBatch
  if r.touchProp and (not clear or blocked) then r.touchProp.retry=nil end
  if clear and not blocked and batch.prop then
   local ok,pass,why=pcall(leanOn,r,p,batch.prop)
   if not ok or not pass then
    obstacle(r,p,batch.prop.q,if ok then why else 'contact indisponible : '..tostring(pass));blocked=true
   end
  elseif clear and not blocked and r.touchProp then
   local c=r.touchProp
   if batch.mobile or batch.flank then blocked=true
   else
    c.clear+=1
    if c.clear<2 then r.freeStep=0
    else
     pcall(propReport,r,p,c)
     log('contact '..c.kind..' : passage libre');r.touchProp=nil
    end
   end
  end
  if blocked and r.touchProp then pcall(propReport,r,p,r.touchProp);r.touchProp=nil end
  if r.bumper then
   local ok=pcall(followContact,r,p,clear and not blocked and (not batch.mobile or batch.mobile.q==r.bumper.q))
   if not ok then r.bumper=nil;blocked=true end
  end
  if blocked then r.nearby=nil
  elseif clear and not batch.mobile and r.nearby then
   local ok,surface=pcall(recentSurface,r,p)
   if ok then batch.mobile=surface else blocked=true end
  end
  if clear and not blocked and not r.lostStop and batch.mobile then
   batch.mobile.flank=batch.flank
   local ok,allowed,why=pcall(bump,r,p,batch.mobile)
   if not ok or not allowed then
    if not ok then log('poussee refusee : '..tostring(allowed)) end
    obstacle(r,p,batch.mobile.q,if ok then why else 'native');blocked=true
   end
  end
 end
 if r.lostStop then
  r.bumper=nil;r.nearby=nil;blocked=true;log('trafic stop prudent')
 end
 return clear and not blocked,blocked
end
end -- clearPath helpers
local function bone(p,name)
 local h=vise.joaat(name);if h>=2147483648 then h-=4294967296 end
 local id=call('ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME','h,i32->i32',p,h)
 assert(id and id>0,name);return id
end
local function point(p,r,id)
 local x,y,z=call('ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE','h,i32->v3',p,id)
 local a,b,c=call('ENTITY::GET_OFFSET_FROM_ENTITY_GIVEN_WORLD_COORDS','h,v3->v3',r.obj,x,y,z)
 assert(math.abs(a)<1 and math.abs(b)<1 and math.abs(c)<2,'repere');return {a,b,c}
end
-- Use the full 16-byte handle. The 0.8 FK bridge could not resolve this rider.
-- No global pose clearing or blanket task cancellation (other mods share this ped).
local anim,BASE,FIT=vise.anim,'v3_mr01_rider071','v3_mr01_rider079'
local bypass,quarantine=false,false
local aimArms,clearArms
local balance={}
do
-- In aim mode, 079 owns the seat and left arm. Only the right chain is posed.
-- Generated from that skeleton by ride089/arm.py; rotations are xyzw.
local rightRest={{{-0.09329825,0.62263315,0.03568530,0.77611207},{0.00000000,0.00000000,0.19080900,0.98162718}},{{-0.09070636,0.60958634,0.03615388,0.78668275},{0.00000000,0.00000000,0.23344536,0.97236992}}}
local clavInv,upperBase,elbow,handBase={0.01727340,-0.02592919,0.09981770,0.99451784},{0.34052832,0.42291622,0.52665620,0.65407613},{0.00000000,0.00000000,0.23041097,0.97309341},{0.00000000,0.00000000,-0.12467473,0.99219767}
clearArms=function(r)
 if r.armOwned then
  local ok,done=pcall(anim.pose.clear_all);r.armOwned=false
  if not ok or not done then r.balanceExpiry=r.time+.19 end
 end
 r.raise=0;r.armAt=nil;r.aimPoint=nil;r.ray=nil;r.marker=nil;r.wristFix=nil;r.gunDir=nil;r.trackWeapon=nil;r.axisGap=nil;r.armYaw=nil;r.armPitch=nil
end
local function qm(a,b,t)
 local s=if a[1]*b[1]+a[2]*b[2]+a[3]*b[3]+a[4]*b[4]<0 then -t else t
 local x,y,z,w=(1-t)*a[1]+s*b[1],(1-t)*a[2]+s*b[2],(1-t)*a[3]+s*b[3],(1-t)*a[4]+s*b[4]
 local f=1/math.sqrt(x*x+y*y+z*z+w*w)
 return {x*f,y*f,z*f,w*f}
end
local function mul(a,b)
 local x,y,z,w=a[1],a[2],a[3],a[4];local i,j,k,t=b[1],b[2],b[3],b[4]
 return {w*i+x*t+y*k-z*j,w*j-x*k+y*t+z*i,w*k+x*j-y*i+z*t,w*t-x*i-y*j-z*k}
end
local I={0,0,0,1}
local function inv(q) return {-q[1],-q[2],-q[3],q[4]} end
local function row(q) return {rot={x=q[1],y=q[2],z=q[3],w=q[4]}} end
-- 0913: one additive, rotation-only layer above the pelvis. VISE 1.2
-- post-multiplies local rotations and stores blend mode for the whole ped.
-- Never mix these rows with the absolute weapon grip, even for one tick.
do
 local function dot(a,b) return a[1]*b[1]+a[2]*b[2]+a[3]*b[3] end
 -- Resolve the wheel's right/forward axes in the animated bone, once on
 -- verified neutral support. No assumption about spine roll, heading or scale.
 local function frame(p,r,name)
  local idx=bone(p,name)
  local tag=vise.joaat(name);if tag>=2147483648 then tag-=4294967296 end
  local function at(x,y,z)
   local a,b,c=call('PED::GET_PED_BONE_COORDS','h,i32,v3->v3',p,tag,x,y,z)
   return call('ENTITY::GET_OFFSET_FROM_ENTITY_GIVEN_WORLD_COORDS','h,v3->v3',r.obj,a,b,c)
  end
  local x,y,z=at(0,0,0)
  local origin=point(p,r,idx)
  assert(math.abs(x-origin[1])+math.abs(y-origin[2])+math.abs(z-origin[3])<.045,'origine '..name)
  local function axis(i,j,k)
   local a,b,c=at(i,j,k);a-=x;b-=y;c-=z
   local n=math.sqrt(a*a+b*b+c*c);assert(n>.21 and n<.65,'axe '..name)
   return {a/n,b/n,c/n}
  end
  local i,j,k=axis(.5,0,0),axis(0,.5,0),axis(0,0,.5)
  local cross={i[2]*j[3]-i[3]*j[2],i[3]*j[1]-i[1]*j[3],i[1]*j[2]-i[2]*j[1]}
  assert(dot(cross,k)>.995 and math.abs(dot(i,j))<.025,'base '..name)
  return {id=idx,i=i,j=j,k=k}
 end
 local function chest(p,r,b)
  local base=point(p,r,b.low.id)
  local l=point(p,r,b.left);local d=point(p,r,b.right)
  local z=(d[3]+l[3])*.5-base[3]
  assert(z>.14 and z<.72 and d[1]-l[1]>.19,'epaules')
  return math.deg(math.atan2((d[2]+l[2])*.5-base[2],z)),math.deg(math.atan2(base[1]-(d[1]+l[1])*.5,z))
 end
 function balance.calibrate(p,r)
  assert(anim.pose and anim.pose.is_available(),'API pose')
  local b={pitch=0,bank=0,drive=0,curve=0,spread=0,fade=0,phase=0,relax=0}
  local ok,why=pcall(function()
   b.low=frame(p,r,'skel_spine0');b.high=frame(p,r,'skel_spine1')
   b.left=bone(p,'skel_l_upperarm');b.right=bone(p,'skel_r_upperarm')
   b.forward,b.leftward=chest(p,r,b)
  end)
  if not ok then
   -- Never guess a spine basis. The four arm axes already come from 079.
   b.low=nil;b.high=nil;log('equilibre : bras seuls '..tostring(why))
  else log('equilibre : repere 079 calibre') end
  r.balance=b
 end
 function balance.clear(r)
  local b=r.balance
  if not b or not b.owned then return end
  local ok,done=pcall(anim.pose.clear_all)
  if not ok or not done then r.balanceExpiry=r.time+.19 end
  b.owned=false;b.pitch=0;b.bank=0;b.drive=0;b.curve=0;b.spread=0;b.fade=0;b.relax=0;b.carry=0;b.gearAt=nil
 end
 function balance.disable(r,why)
  balance.clear(r);r.balance=nil
  log('equilibre : retour 079 '..tostring(why))
 end
 -- Small rotation vectors in degrees, converted to unit local quaternions.
 local function rotation(x,y,z)
  local n=math.sqrt(x*x+y*y+z*z)
  if n<1e-6 then return row(I) end
  local a=math.rad(n)*.5;local k=math.sin(a)/n
  return row({x*k,y*k,z*k,math.cos(a)})
 end
 local function lean(f,pitch,bank,share)
  local x,y=-pitch*share,-bank*share
  return rotation(x*f.i[1]+y*f.i[2],x*f.j[1]+y*f.j[2],x*f.k[1]+y*f.k[2])
 end
 -- +X points down the arm in 079. Let the outside elbow open and come
 -- forward, relax the inner arm, catch the body with both hands on braking.
 local function arm(b,side,wave)
  local load=math.abs(b.drive)
  -- Combined braking and cornering already raise the outside shoulder;
  -- keep the elbows more symmetric as longitudinal load increases.
  local turn=side*b.curve*(1-.64*load)
  local open=b.spread+2.9*turn+wave*1.35
  local swing=-3*b.drive+4.4*turn+wave*2.7
  local bend=1.6+2.6*load+2.4*math.abs(turn)+.8*turn+wave*2.25
  -- Unequal periods: one elbow opens, its wrist rolls, then the hand
  -- settles. Fade this gesture out under load, not the steering response.
  local ease=b.relax*(1-math.min(1,load+math.abs(b.curve)))
  local u=b.phase*(if side<0 then .77 else .86)+(if side<0 then .35 else 2.85)
  local reach=(.5+.5*math.sin(u))^2
  local loosen=math.sin(1.63*u+.5)
  local lift=(.5+.5*math.sin(.53*u-.8))^3
  open+=ease*(2.8+5.6*reach+1.25*loosen)
  swing+=ease*(3.7*math.sin(u-.85)-1.8*lift-1.6)
  bend+=ease*(3.6+7.5*reach+6.2*lift)
  -- A firearm follows the hand. Bring the forearm in front of the hip
  -- instead of swinging the muzzle past the knee. Keep the free hand alive.
  local carry=if side>0 then b.carry*(1-.28*load-.24*math.abs(b.curve)) else 0
  open+=(3.6-open)*.72*carry
  swing+=(-4+1.3*wave-swing)*carry
  bend+=(32+2.7*loosen-bend)*carry
  local a=ease*b.fade*(1-.82*carry)
  return rotation(0,-side*open*b.fade,swing*b.fade),
   rotation(side*3.4*loosen*a,0,bend*b.fade),
   rotation(side*(6*math.sin(u-.7)+2*loosen)*a,side*3.2*loosen*a,(5*math.sin(u-1.2)-3*lift)*a+6*carry*b.fade)
 end
 function balance.apply(p,r,dt,prior,steer,turn,gas,brake,moved)
  local b=r.balance
  if not r.checked or not r.showMeter or not r.render or r.camGood==false or r.returning or r.choice or r.action or r.armOwned
    or r.stepMs>150 or r.stepMs<=0 or r.time<(r.balanceExpiry or 0) then balance.clear(r);return end
  -- Use this frame's speed change, not held throttle at the limiter or
  -- readback jitter. A collision, pending probe or flight is not hard braking.
  local v=(prior+speed)*.5
  local roll=math.min(1,v/5)
  local drive,curve=0,0
  if moved and not r.flight then
   local dv=(speed-prior)/dt
   if gas and dv>0 then drive=math.min(1,dv/r.profile.accel)
   elseif brake and dv<0 then drive=math.max(-1,dv/r.profile.brake) end
   curve=steer*math.min(1,v*turn/8.04)
  end
  local cruise=if r.flight then 0 else math.min(1,v/12)
  local pitch=if drive<0 then 11.5*drive else 3*cruise+(13-3*cruise)*drive
  local function follow(a,target,rate) return a+(target-a)*(1-math.exp(-dt*rate)) end
  b.pitch=follow(b.pitch,pitch,if brake then 10 else 7.8)
  b.bank=follow(b.bank,7.5*curve,9)
  b.drive=follow(b.drive,drive,6.2);b.curve=follow(b.curve,curve,6.6)
  b.spread=follow(b.spread,1.4+2.2*roll+2.4*math.abs(drive)+3.6*math.abs(curve)+(if r.flight then 6 else 0),6)
  if r.time>=(b.gearAt or 0) then
   b.gearAt=r.time+.18
   local ok,q=pcall(call,'WEAPON::GET_CURRENT_PED_WEAPON_ENTITY_INDEX','h,i32->h',p,0)
   b.armed=ok and type(q)=='string' and #q==16 and q~=nullHandle and q~=r.obj and q~=p
    and call('ENTITY::DOES_ENTITY_EXIST','h->b',q) and call('WEAPON::IS_PED_ARMED','h,i32->b',p,4)
  end
  b.carry=follow(b.carry or 0,if b.armed and not r.flight then 1 else 0,9)
  b.relax=follow(b.relax,if r.flight then 0 else 1-.40*roll,4.2)
  b.phase+=dt*(1.55+.45*roll);b.fade=follow(b.fade,1,7)
  local wave=math.sin(b.phase);local drift=math.sin(b.phase*1.71+.8)
  local pitchOut=b.pitch+.38*wave*b.fade
  local rows={}
  if b.low then
   rows.skel_spine0=lean(b.low,pitchOut,b.bank,.60)
   rows.skel_spine1=lean(b.high,pitchOut,b.bank,.40)
  end
  rows.skel_l_upperarm,rows.skel_l_forearm,rows.skel_l_hand=arm(b,-1,.72*wave+.38*drift)
  rows.skel_r_upperarm,rows.skel_r_forearm,rows.skel_r_hand=arm(b,1,.65*math.sin(b.phase+.8)-.46*drift)
  local ok,why=anim.pose.set_many(p,rows,{weight=1,additive=true,ttl=180})
  assert(ok,why or 'pose refusee');b.owned=true
 end
 -- Read the last rendered pose before refreshing it. A submitted FK batch
 -- alone does not establish that the skeleton actually moved.
 function balance.observe(p,r)
  local b=r.balance;local pitch,bank=chest(p,r,b)
  assert(math.abs(pitch-b.forward)<24 and math.abs(bank-b.leftward)<18,'buste hors plage')
  log(string.format('equilibre %s demande AV/G %.1f %.1f mesure epaules %.1f %.1f',r.clip,b.pitch,b.bank,pitch-b.forward,bank-b.leftward))
 end
end
-- Camera and muzzle converge on the first visible surface. A ray is depth
-- only: apply its distance to THIS frame's crosshair, never the old bearing.
local function aimPoint(p,r,dt)
 local pitch,_,yaw=call('CAMERA::GET_FINAL_RENDERED_CAM_ROT','i32->v3',2)
 local rel=deltaAngle(yaw-r.h)
 local y,x=r.sightYaw or math.clamp(rel,-ARC,ARC),r.sightPitch or math.clamp(pitch,-TILT,TILT)
 -- If the engine delays the view, keep the dot within the visible field.
 -- Clamp this frame's ray only, never the independent camera command.
 if r.sightYaw then
  y=math.clamp(y,rel-.34,rel+.34);x=math.clamp(x,pitch-.26,pitch+.26)
  y=math.clamp(y,-ARC,ARC);x=math.clamp(x,-TILT,TILT)
 end
 local cx,cy,cz=call('CAMERA::GET_FINAL_RENDERED_CAM_COORD','->v3')
 local dx,dy,dz=-math.sin(r.h+y)*math.cos(x),math.cos(r.h+y)*math.cos(x),math.sin(x)
 local range=120;local ray=r.ray;local now=r.time
 if ray then
  local hit,at,who=buffer.create(16),buffer.create(16),buffer.create(16)
  local st=call('SHAPETEST::GET_SHAPE_TEST_RESULT','i32,buf,buf,buf,buf,b->u32',ray.id,hit,at,buffer.create(16),who,false)
  if st~=1 or now-ray.t>.13 then r.ray=nil end
  if st==2 and buffer.readi32(hit,0)~=0 and now-ray.t<.13 and dx*ray.dx+dy*ray.dy+dz*ray.dz>.998 then
   local q=buffer.tostring(who)
   local depth=(buffer.readf32(at,0)-cx)*dx+(buffer.readf32(at,4)-cy)*dy+(buffer.readf32(at,8)-cz)*dz
   if q~=p and q~=r.obj and q~=r.trackWeapon and depth>.15 and depth<range then range=depth end
  end
 end
 if not r.ray then
  local id=call('SHAPETEST::START_SHAPE_TEST_LOS_PROBE','v3,v3,i32,h,i32->i32',cx,cy,cz,cx+120*dx,cy+120*dy,cz+120*dz,31,p,7)
  if id and id>0 then r.ray={id=id,dx=dx,dy=dy,dz=dz,t=now} end
 end
 local tx,ty,tz=cx+range*dx,cy+range*dy,cz+range*dz
 local c,s=math.cos(r.h),math.sin(r.h)
 local rx,ry=tx-r.x,ty-r.y
 local side,front=rx*c+ry*s,-rx*s+ry*c
 local up=tz-r.z-r.height-.464
 -- Do not shoot behind the wheel when a wall blocks the camera or the
 -- line of sight starts behind the rider. Keep the requested ray inside 90 degrees.
 local valid=front>.72 and math.abs(rel)<=ARC+.06 and math.abs(rel-y)<.37 and math.abs(pitch-x)<.29
 if front>.72 then
  side=math.clamp(side,-front,front)
  tx,ty=r.x+c*side-s*front,r.y+s*side+c*front
  y=math.clamp(math.atan2(.191-side,front+.039),-ARC,ARC)
  x=math.clamp(math.atan2(up,math.sqrt((front+.039)^2+(side-.191)^2)),-TILT,TILT)
 end
 r.aimPoint=if valid then {tx,ty,tz} else nil
 -- Our scripted view uses its own projection even if the native aim flag flickers.
 r.marker=nil
 if vise.ui and vise.ui.draw_line then
  local bx,by=buffer.create(16),buffer.create(16)
  if call('GRAPHICS::GET_SCREEN_COORD_FROM_WORLD_COORD','v3,buf,buf->b',tx,ty,tz,bx,by) then
   local xx,yy=buffer.readf32(bx,0),buffer.readf32(by,0)
   if xx>.02 and xx<.98 and yy>.02 and yy<.98 then r.marker={xx,yy,valid} end
  end
 end
 return y,x
end
-- Entity forward was perpendicular to the actual grip on a sidearm. Use a
-- measured barrel-to-muzzle axis when the model exposes both landmarks.
-- Otherwise only trust a basis axis already close to the requested aim.
local function barrel(r,gun,prev)
 local c,s=math.cos(r.h),math.sin(r.h)
 local along=mul(mul(prev,{1,0,0,0}),inv(prev))
 local function align(x,y,z) return (x*c+y*s)*along[1]+(-x*s+y*c)*along[2]+z*along[3] end
 if r.sockets==nil then
  local a,tip=pcall(bone,gun,'gun_muzzle');local b,back=pcall(bone,gun,'gun_barrel')
  r.sockets=if a and b and tip~=back then {tip,back} else false
 end
 if r.sockets then
  local x,y,z=call('ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE','h,i32->v3',gun,r.sockets[1])
  local a,b,d=call('ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE','h,i32->v3',gun,r.sockets[2])
  local n=math.sqrt((x-a)^2+(y-b)^2+(z-d)^2)
  if n>.035 and n<1.3 and align(x-a,y-b,z-d)>.72*n then
   r.barrel='canon';return (x-a)/n,(y-b)/n,(z-d)/n
  end
 end
 local x,y,z=call('ENTITY::GET_ENTITY_FORWARD_VECTOR','h->v3',gun)
 if align(x,y,z)>.85 then r.barrel='Y';return x,y,z end
 local a,b,d=call('ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS','h,v3->v3',gun,0,0,0)
 x,y,z=call('ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS','h,v3->v3',gun,1,0,0)
 if align(x-a,y-b,z-d)>.85 then r.barrel='X';return x-a,y-b,z-d end
 r.barrel='inconnu';return nil
end
local function grip(r,gun,pose)
 if gun~=r.trackWeapon then r.trackWeapon=gun;r.wristFix=nil;r.gunDir=nil;r.sockets=nil;r.axisGap=nil;r.barrel=nil end
 local fix=r.wristFix or I
 if gun and r.gunDir and not r.shot and not r.loading and r.raise==1 then
  local prev=r.gunDir
  local dot=math.abs(prev[1]*pose[1]+prev[2]*pose[2]+prev[3]*pose[3]+prev[4]*pose[4])
  if dot>.99965 then
   local ok,x,y,z=pcall(barrel,r,gun,prev)
   if ok and type(x)=='number' and math.abs(x*x+y*y+z*z-1)<.025 then
    local c,s=math.cos(r.h),math.sin(r.h)
    local dir=mul(mul(inv(prev),{x*c+y*s,-x*s+y*c,z,0}),prev)
    r.axisGap=math.deg(math.acos(math.clamp(dir[1],-1,1)))
    local hand=mul(prev,fix)
    local v=mul(mul(inv(hand),{x*c+y*s,-x*s+y*c,z,0}),hand)
    if v[1]>.32 then
     local n=math.sqrt(2+2*v[1]);local wanted={0,v[3]/n,-v[2]/n,n*.5}
     if wanted[4]<math.cos(.12) then wanted=qm(I,wanted,.12/math.acos(wanted[4])) end
     fix=qm(fix,wanted,.28);r.wristFix=fix
    end
   end
  end
 end
 r.gunDir=if r.raise==1 then pose else nil
 return fix
end
aimArms=function(p,r,dt,wheel)
 if r.dict~=FIT or r.armFault or r.time<(r.balanceExpiry or 0) then return end
 local asked=(r.action=='visee' or r.action=='tir') and not wheel and not r.loading and r.time>=(r.wheelGrace or 0)
 if not asked or not ownView(r) or not call('WEAPON::IS_PED_ARMED','h,i32->b',p,4) or call('ANIMSCENE::_IS_CUTSCENE_PLAYING','->b') or call('CAMERA::IS_CINEMATIC_CAM_RENDERING','->b') then clearArms(r);return end
 assert(anim.pose and anim.pose.is_available(),'API bras indisponible')
 local y,x=aimPoint(p,r,dt)
 local k=math.min(1,dt*24)
 r.armYaw=(r.armYaw or y)*(1-k)+y*k
 r.armPitch=(r.armPitch or x)*(1-k)+x*k
 r.raise=math.min(1,(r.raise or 0)+dt*7.5)
 local a,b=.5*r.armYaw,.5*r.armPitch
 local rot=mul({0,0,math.sin(a),math.cos(a)},{math.sin(b),0,0,math.cos(b)})
 -- Shift the grip toward the sight line without yawing the muzzle with
 -- the shoulder. Fade the offset at the travel limits to avoid crossing.
 local centre=math.max(0,1-(r.armYaw/ARC)^2)
 local roll=.064*centre;local lift=.071*math.max(0,1-(r.armPitch/TILT)^2)
 local tuck=mul({0,0,math.sin(roll),math.cos(roll)},{math.sin(lift),0,0,math.cos(lift)})
 local upper=mul(mul(rot,tuck),upperBase);local rest=rightRest[if r.clip=='support' then 1 else 2]
 local aim=mul(mul(mul(rot,upperBase),elbow),handBase)
 local hand=mul(inv(mul(upper,elbow)),aim)
 local fix=grip(r,heldWeapon(r,p),aim)
 local rows={skel_r_upperarm=row(qm(rest[1],mul(clavInv,upper),r.raise)),
  skel_r_forearm=row(qm(rest[2],elbow,r.raise)),skel_r_hand=row(qm(I,mul(hand,fix),r.raise))}
 local ok,reason=anim.pose.set_many(p,rows,{weight=1,additive=false,ttl=180})
 assert(ok,reason or 'rotation refusee');r.armOwned=true
 if not r.armAt then r.armAt=r.time+.25 end
 if r.fired or r.time>=r.armAt then
  local l=point(p,r,bone(p,'skel_l_hand'));local d=point(p,r,bone(p,'skel_r_hand'))
  log(string.format('main droite %s cible=%s cap=%.1f pitch=%.1f poignet=%s axe=%.1f ref=%s point=%s mainD %.2f %.2f %.2f reposG %.2f %.2f %.2f',r.clip,tostring(r.aimPoint~=nil),math.deg(r.armYaw),math.deg(r.armPitch),tostring(r.wristFix~=nil),r.axisGap or -1,r.barrel or '-',tostring(r.marker~=nil),d[1],d[2],d[3]-r.height,l[1],l[2],l[3]-r.height))
  r.armAt=r.time+.7
 end
end
end -- scoped FK helpers
-- Read back the live root, independent of the requested speed, rider IK and
-- variable frame times. Discard the first sample, stalls and discontinuities.
local function sample(r,now)
 local x,y=call('ENTITY::GET_ENTITY_COORDS','h,b->v3',r.obj,true)
 -- Stop rather than snapping a moved or stuck prop back to our planned
 -- line. Allow one complete 80 ms frame for asynchronous world readback.
 local drift=(x-r.x)^2+(y-r.y)^2
 if drift~=drift or drift>(r.profile.limit/3.6*.08+.32)^2 then return false end
 -- Position sampled on this tick was committed during the PREVIOUS one.
 -- Pair it with that step's duration or uneven FPS distort the peak.
 local gap=now-(r.meterAt or now)
 local dt=r.stepMs or 0
 local ds=if r.meterX then math.sqrt((x-r.meterX)^2+(y-r.meterY)^2) else 0
 r.meterX,r.meterY,r.meterAt=x,y,now
 if gap<=0 or gap>150 or dt<=0 or dt>150 or ds~=ds or ds>r.profile.limit/3.6*(r.stepDt or .08)+.085 then
  r.metres,r.elapsed,r.kmh,r.stillMs=0,0,0,0;return
 end
 r.trip+=ds;r.metres+=ds;r.elapsed+=dt
 r.stillMs=if ds<.0005 then (r.stillMs or 0)+dt else 0
 if (speed==0 and ds<.005) or r.stillMs>=120 then r.kmh=0;r.metres=0;r.elapsed=0
 elseif r.elapsed>=120 then
  local value=math.min(r.profile.limit,3600*r.metres/r.elapsed)
  r.kmh=math.floor(value+.5);r.peak=math.max(r.peak,r.kmh)
  r.metres,r.elapsed=0,0
 end
end
-- An older overlay bridge may draw primitives but return false for sized
-- type. Keep a legible digital speed without external fonts, files or hooks.
local segments={'abcdef','bc','abdeg','abcdg','bcfg','acdfg','acdefg','abc','abcdefg','abcdfg'}
local strips={{4,0,15,4},{19,3,4,16},{19,22,4,16},{4,37,15,4},{0,22,4,16},{0,3,4,16},{4,18.5,15,4}}
local function basicDial(r,f,w,h,ink)
 local ui=vise.ui;if not ui.draw_text then return end
 local u=math.clamp(math.min(w/650,h/680),.85,1.8)
 local x,y=w-299*u,h-173*u
 local function bar(a,b,ww,hh,c,o)
  ui.draw_rect(x+a*u,y+b*u,ww*u,hh*u,c[1]/255,c[2]/255,c[3]/255,o,1.8*u)
 end
 local function label(a,b,word,c)
  ui.draw_text(x+a*u,y+b*u,word,c[1]/255,c[2]/255,c[3]/255,1)
 end
 local white={246,251,255};local accent=f.rgb
 bar(0,0,264,135,{7,17,28},.89);bar(13,11,4,15,accent,1)
 label(25,9,f.make..'  '..f.name,white)
 local digits=tostring(if r.choice then f.limit else r.kmh)
 for i=1,#digits do
  local lit=segments[string.byte(digits,i)-47]
  for j=1,#lit do
   local q=strips[string.byte(lit,j)-96]
   bar(14+(i-1)*29+q[1],40+q[2],q[3],q[4],if r.choice then accent else white,1)
  end
 end
 label(104,59,'KM/H',white)
 local percent=if r.choice then (r.time-r.pickAt)/1.15 else r.kmh/(if r.city then 25 else f.limit)
 bar(14,92,235,5,white,.16)
 if percent>0 then bar(14,92,235*math.min(percent,1),5,ink,1) end
 if r.choice then
  label(166,36,'MAX',accent);label(153,60,if r.pending then 'Attente' else 'Choix',white)
  label(14,105,'1/3 ou L3 + > : changer',white)
 else
  label(163,36,if r.city then 'VILLE 25' else 'MAX '..f.limit,accent)
  label(163,61,if r.safety then 'STOP' elseif r.braking then 'FREIN' else 'PIC '..r.peak,ink)
  label(14,105,if r.canPick then '1/3 : roue' else 'TRAJET',white)
  label(147,105,if r.trip>=1000 then string.format('%.2f km',r.trip/1000) else string.format('%d m',r.trip),white)
 end
end
local function dial(r) -- always pixel coordinates, colours normalized per SDK
 local ui=vise.ui
 if not r.showMeter or not r.render or r.camGood==false or not ui.draw_rect then return end
 local w,h=ui.viewport_size();if not w or not h or w<320 or h<200 then return end
 local u=math.min(math.max(h/1080,.85),w/1100,h/560);local x,y=w-320*u,h-205*u
 local f=if r.choice then fleet[r.choice] else r.profile
 local c=f.rgb;local light={246,251,255};local muted={177,196,211}
 local function rect(a,b,s,t,col,alpha,round)
  ui.draw_rect(x+a*u,y+b*u,s*u,t*u,col[1]/255,col[2]/255,col[3]/255,alpha/255,(round or 0)*u)
 end
 local function text(a,b,label,size,col,weight,align)
  return ui.draw_text_px(x+a*u,y+b*u,label,size*u,col[1]/255,col[2]/255,col[3]/255,1,weight or 1,align or 0)
 end
 local frac=math.clamp(r.kmh/(if r.city then 25 else f.limit),0,1)
 local ink=if r.safety then {255,114,95} elseif frac>=.9 then {255,196,90} else c
 if r.basic or not ui.draw_text_px then basicDial(r,f,w,h,ink);return end
 rect(0,0,264,139,{7,17,28},225,13)
 rect(15,15,4,15,c,255,2)
 if not text(27,11,f.make..'  '..f.name,16,light,2) then r.basic=true;basicDial(r,f,w,h,ink);return end
 text(248,12,string.format('%02d / %02d',r.choice or r.index,#fleet),13,c,1,2)
 if r.choice then
  text(15,33,tostring(f.limit),47,c,2)
  text(248,41,'MAX   KM/H',14,muted,1,2)
  text(248,62,if r.pending then 'CHARGEMENT' else f.preview,13,c,2,2)
  rect(15,94,234,5,muted,54,2)
  rect(15,94,math.max(1,234*math.clamp((r.time-r.pickAt)/1.15,0,1)),5,c,255,2)
  text(15,109,'1/3 : choix   ·   Rouler pour annuler',13,light)
  return
 end
 text(14,32,tostring(r.kmh),50,light,2)
 text(116,58,'KM/H',14,muted,1)
 text(248,42,if r.city then 'VILLE  25' else 'MAX  '..f.limit,16,c,2,2)
 text(248,65,if r.safety then 'OBSTACLE' elseif r.braking then 'FREIN' else 'PIC  '..r.peak,13,ink,1,2)
 rect(15,94,234,5,muted,54,2)
 if frac>0 then rect(15,94,math.max(1,234*frac),5,ink,255,2) end
 if r.canPick then text(15,109,if f.limit==25 then '1/3 ou L3 + > : roue' elseif r.city then '1/3 : roue    . : libre' else '1/3 : roue    . : ville',14,c,1)
 else text(15,109,if r.gun then 'VISEE' else 'TRAJET',13,muted,1) end
 local trip=if r.trip>=1000 then string.format('%.2f km',r.trip/1000) else string.format('%d m',math.floor(r.trip))
 text(248,108,trip,14,light,2,2)
end
if vise.ui and vise.ui.on_hud and vise.ui.viewport_size then
 vise.ui.on_hud(function()
  if ready and ride and not ride.dialFault then
   local ok,e=pcall(dial,ride);if not ok then ride.dialFault=true;log('compteur suspendu : '..tostring(e)) end
  end
  local m=ride and ride.gun and ride.armOwned and ride.marker
  if not m or not vise.ui.draw_line then return end
  local w,h=vise.ui.viewport_size();if not w or w<=0 or h<=0 then return end
  local x,y=m[1]*w,m[2]*h;local s=math.clamp(h/850,1,2)
  vise.ui.draw_line(x-s,y,x+s,y,12/255,16/255,19/255,205/255,5*s)
  vise.ui.draw_line(x-s,y,x+s,y,1,if m[3] then 247/255 else 155/255,if m[3] then 225/255 else 38/255,251/255,2.4*s)
 end)
end
local function dropClips(p,r)
 if not anim then return end
 balance.clear(r);clearArms(r)
 for clip in pairs(r.sent or {}) do pcall(anim.stop,p,r.dict,clip,8) end
 if r.requested then pcall(anim.release_dict,r.dict) end
 r.requested=false;r.sent={};r.clip=nil
end
local steps={
 ['support']={rise=0,duration=0.11,up='stroke',down=nil},
 ['stroke']={rise=0,duration=0.17,up='lift',down='support'},
 ['lift']={rise=0.1,duration=0.095,up='raise',down='land'},
 ['raise']={rise=0.3,duration=0.085,up='edge',down='drop'},
 ['edge']={rise=0.53,duration=0.085,up='over',down='clear'},
 ['over']={rise=0.76,duration=0.09,up='seat',down='clear'},
 ['seat']={rise=0.918,duration=0.09,up='glide',down='out'},
 ['glide']={rise=1,duration=0.095,up=nil,down='out'},
 ['out']={rise=0.87,duration=0.1,up='seat',down='clear'},
 ['clear']={rise=0.58,duration=0.105,up='over',down='drop'},
 ['drop']={rise=0.31,duration=0.1,up='edge',down='land'},
 ['land']={rise=0.11,duration=0.1,up='raise',down='support'},
}
-- Only constant rotations go through the clip decoder; the animation task
-- blends two neighbouring poses. Never jump from one extreme to the other.
local function playClip(p,r,name)
 local node=steps[name];local duration=if r.clip then node.duration else .18
 local from=if r.clip then steps[r.clip].rise else 0
 r.sent=r.sent or {};r.sent[name]=true
 local result=anim.play(p,r.dict,name,{auto_request=false,loop=true,hold_last_frame=false,
  blend_in=duration,blend_out=.09,duration_ms=-1,rate=1,weight=1,
  secondary=false,upper_body=false,additive=false,block_ik=true,ik_flags=1})
 assert(result and result.status=='playing',name..' '..tostring(result and result.status))
 if name=='support' then r.checked=false end
 r.clip=name;r.since=r.time;r.fitPass=0;r.sample=r.time+duration+.17
 r.blend={from=from,to=node.rise,seconds=duration}
 if name=='support' or name=='stroke' or name=='glide' or name=='out' then log('clip '..name..' envoye') end
end
local function traceStep(p,r)
 local foot=point(p,r,bone(p,'skel_l_foot'));local right=point(p,r,bone(p,'skel_r_foot'))
 local knee=point(p,r,bone(p,'skel_l_calf'));local hip=point(p,r,bone(p,'skel_l_thigh'))
 local along=math.clamp((knee[3]-hip[3])/(foot[3]-hip[3]),0,1)
 local forward=knee[2]-(hip[2]+along*(foot[2]-hip[2]))
 log(string.format('phase %s h=%.3f appuiG=%.3f solD=%.3f genouG_av=%.3f',r.clip,r.height,foot[3]-.227,right[3]-.100,forward))
end
local function blendStep(p,r)
 local b=r.blend
 local u=math.clamp((r.time-r.since)/b.seconds,0,1)
 if u>.99999 then u=1 end
 anchor(p,r,b.from+(b.to-b.from)*u,false)
 if u<1 then return end
 r.blend=nil
 if not r.observed[r.clip] then r.observed[r.clip]=true;pcall(traceStep,p,r) end
end
local function wristCheck(p,r)
 local l=point(p,r,bone(p,'skel_l_hand'));local q=point(p,r,bone(p,'skel_r_hand'))
 local a,b=l[3]-r.height,q[3]-r.height
 -- Only allow the wider counterbalance arc *after* two neutral samples.
 local moving=r.balance and r.balance.owned
 local width,top,tilt=if moving then .51 else .43,if moving then .10 else .05,if moving then .175 else .115
 local ok=l[1]<-.14 and l[1]>-width and q[1]>.14 and q[1]<width and math.abs(l[2])<.28 and math.abs(q[2])<.28 and a>-.24 and b>-.24 and a<top and b<top and math.abs(a-b)<tilt
 log(string.format('079 poignets %s G %.3f %.3f %.3f D %.3f %.3f %.3f ecart=%.3f valide=%s',r.clip,l[1],l[2],a,q[1],q[2],b,q[1]-l[1],tostring(ok)))
 -- Some brief game gestures raise just one hand after holstering. This
 -- is not a valid support pose; it only qualifies for a timed neutral test.
 local function raised(w,h) return math.abs(w[1])<.45 and w[2]>.14 and w[2]<.56 and h>.16 and h<.62 end
 local function down(w,h) return math.abs(w[1])<.43 and math.abs(w[2])<.26 and h>-.24 and h<.05 end
 local gesture=l[1]<-.14 and q[1]>.14 and ((raised(l,a) and down(q,b)) or (raised(q,b) and down(l,a)))
 return ok,(q[1]-l[1])>0 and (q[1]-l[1])<.52 and math.abs(a-b)<.21,gesture
end
local function assess(p,r)
 local support=r.clip=='support'
 local lx,rx=-.124,if support then .242 else .124
 local lz,rz=.227,if support then .100 else .227
 local left=point(p,r,bone(p,'skel_l_foot'));local right=point(p,r,bone(p,'skel_r_foot'))
 local dx,dy,dz=(lx+rx-left[1]-right[1])*.5,-.055-(left[2]+right[2])*.5,(lz+rz-left[3]-right[3])*.5
 local spread=math.abs(right[1]-left[1]-(rx-lx))
 local delta=math.abs(right[3]-left[3]-(rz-lz))
 local parallel=math.abs(left[2]-right[2])
 local shape=spread<.048 and delta<.048 and parallel<.065
 local active=anim.is_playing(p,r.dict,r.clip,3)
 r.fitPass+=1
 local good=shape and math.abs(dz)<.023 and math.abs(dx)<.026 and math.abs(dy)<.048
 log(string.format('appuis %s lecture=%s G %.3f %.3f %.3f D %.3f %.3f %.3f cible=%s h=%.3f',r.clip,tostring(active),left[1],left[2],left[3],right[1],right[2],right[3],tostring(good),r.height))
 -- Fail closed on separated, flipped, airborne or non-finite feet, even if play succeeded.
 local plausible=left[1]<-.015 and right[1]>.015 and spread<.19 and delta<.19 and parallel<.20
  and math.abs(dx)<.16 and math.abs(dy)<.20 and math.abs(dz)<.18
 -- A settled 079 can lose support for a frame even while playback stays true.
 -- Freeze first. Only re-sample once, at rest, for low feet still in order.
 -- No replay, no recenter, no task clearing, and never ride on a bad pair.
 if support and not good and r.dict==FIT and r.validated and r.checked and active
  and not r.restRetry and not r.gun and not r.returning and not r.flight and not r.action
  and speed==0 and r.actual<.35 and r.kmh==0 and r.showMeter and left[1]<right[1]
  and left[3]>.02 and left[3]<.33 and right[3]>.02 and right[3]<.24
  and math.abs(left[1])<.45 and math.abs(right[1])<.45 and math.abs(left[2])<.4 and math.abs(right[2])<.4 then
  r.restRetry=true;r.rechecking=true;r.checked=false;r.validated=false;r.firstHands=false
  balance.clear(r);r.balance=nil;r.sample=r.time+.24;r.wristAt=0
  log('079 appuis decales au repos : controle neutre');return
 end
 if not plausible or not active or (not good and (r.fitPass>=2 or r.rechecking)) then
  r.supportFault=support and speed==0 and not r.flight
  error((if not plausible then 'appuis incoherents ' elseif not active then 'pose inactive ' else 'appuis non valides ')..r.clip)
 end
 -- Correction belongs to this endpoint only. Never accumulate it across rides.
 if shape and active and math.abs(dz)>.009 and r.fitPass==1 and not r.trimmed[r.clip] and math.abs(dz)<.095 then
  r.trimmed[r.clip]=math.clamp(dz,-.060,.060)
  anchor(p,r,steps[r.clip].rise,false)
  log(string.format('origine %s %.3f %.3f %.3f',r.clip,r.ox,r.oy,r.height))
 end
 if not r.gun and r.dict==FIT and good and (not r.validated or r.fitPass<=2 or r.time>=(r.wristAt or 0)) then
  r.wristAt=r.time+2.5
  local valid,holding,gesture=wristCheck(p,r)
  local parked=support and r.proven and r.validated and speed==0 and not r.flight and not r.returning
  if parked and (gesture or r.handPause) then
   if not r.handPause then
    r.handPause=r.time+1.55;balance.clear(r);log('079 geste au repos : attente neutre')
   end
   if not valid and (not gesture or r.time>=r.handPause) then
    r.supportFault=gesture;error('geste non resolu support')
   end
   if not valid or not r.onceNeutral then
    r.onceNeutral=valid;r.checked=false;r.sample=r.time+(if valid then .16 else .24);r.wristAt=0;return
   end
   r.handPause=nil;r.onceNeutral=nil;log('079 geste termine : reprise')
  end
  if r.balance and r.balance.owned then
   if not valid then
    -- One neutral retry after expiry, only with confirmed feet. Never
    -- quarantine the base clip just for an overextended counterbalance.
    balance.disable(r,'poignets');r.sample=r.time+.24;r.wristAt=0;return
   elseif r.balance.low then
    local ok,why=pcall(balance.observe,p,r)
    if not ok then balance.disable(r,why) end
   end
  end
  if not valid and holding and r.returning and r.time<r.handDeadline then
   -- Hands can remain on the gun while both pedal positions already pass.
   r.checked=false;r.sample=r.time+.15;r.wristAt=0;return
  end
  if not valid and (r.fitPass>=2 or not support) then error('poignets hors cible '..r.clip) end
  if r.returning then good=good and valid end
  if support and not r.validated then
   good=valid and r.firstHands==true
   r.firstHands=valid
   if good then
    if r.rechecking then r.rechecking=nil;log('079 appuis retrouves au repos') end
    r.validated=true;r.proven=true;log('079 appuis et poignets confirmes')
    local ok,why=pcall(balance.calibrate,p,r)
    if not ok then balance.disable(r,why) end
   end
  end
 elseif not good then r.firstHands=false end
 r.sample=r.time+(if r.fitPass==1 or (support and not good) then .23 else .65)
 r.checked=good
end
local function feet(p,r)
 if not r.clip then
  assert(anim and anim.play,'API anim absente')
  if not r.requested then
   if not anim.dict_exists(r.dict) then
    if r.time<1.5 then return end
    error('dictionnaire '..r.dict..' absent - relancer le jeu')
   end
   r.requested=anim.request_dict(r.dict);assert(r.requested,'requete refusee')
  end
  if not anim.has_dict_loaded(r.dict) then assert(r.time<4,'chargement trop long');return end
  playClip(p,r,'support');return
 end
 if r.blend then blendStep(p,r) end
 if not r.blend and (r.clip=='support' or r.clip=='glide') and r.time>=r.sample then
  assess(p,r)
 end
end
local function transition(p,r,moved)
 if r.blend then return end
 local node=steps[r.clip]
 if speed==0 and not r.flight then
  if node.down then playClip(p,r,node.down) end
 elseif node.up and (moved or r.clip~='support') then
  playClip(p,r,node.up)
 end
end
-- Read only. The story ABI uses ped, count OUT, guid IN in that order.
local function clipCount(p)
 local uid,n=buffer.create(16),buffer.create(16)
 buffer.writei32(n,0,-1)
 if not call('WEAPON::_GET_CURRENT_PED_WEAPON_GUID','h,buf->b',p,uid) then return nil end
 call('WEAPON::GET_AMMO_IN_CLIP_BY_INVENTORY_UID','h,buf,buf->',p,n,uid)
 local count=buffer.readi32(n,0)
 if count>=0 and count<=999 then return count,buffer.tostring(uid),uid end
 return nil
end
-- 093: allow-list by equipped spec, NOT by clip capacity or the whole rifle
-- group. Burst pistols, ordinary pistols, semi-auto shotguns and unknowns
-- stay single-press. Native calls still own the projectile, clip and reload.
local intervals={
 [0x58A6DAA2]=.085,[0x62315124]=.19, -- polymer_auto / shotgun_auto
 [0x78F78BAD]=.085,[0x5EA6E528]=.105,[0x3B209582]=.09,[0x42A2194A]=.09,
 [0x9B877501]=.085,[0xEDDA1BF8]=.085,[0x241C85A2]=.085,[0x817F229B]=.09,
 [0xD20C3144]=.12,[0x298D4E30]=.10,[0x1CDD313E]=.095,[0x01B42DD9]=.10,
 [0x5DD5E66D]=.10,[0xB371B958]=.095,[0xD1882243]=.105,[0xF2FB85F4]=.10,
}
-- Some paths report the base weapon rather than the inventory spec.
for _,name in ipairs({'AUTORIFLE_ASSAULT','AUTORIFLE_BATTLE','AUTORIFLE_BULLPUP','AUTORIFLE_CARBINE',
 'AUTORIFLE_SPECIAL','SMG_ASSAULT','SMG_COMPACT','SMG_HEAVY','SMG_MACHINE','SMG_MICRO',
 'SMG_TACTICAL','HEAVY_COMBATMG','SHOTGUN_AUTO'}) do
 intervals[vise.joaat('WEAPON_'..name)]=if name=='SHOTGUN_AUTO' then .19 else .10
end
local function equipped(p)
 local out=buffer.create(16)
 if call('WEAPON::GET_CURRENT_PED_WEAPON','h,buf,i32,b->b',p,out,0,false) then
  return buffer.readu32(out,0)
 end
 return nil
end
local function autoInterval(key)
 local gap=intervals[key]
 if not gap then return nil end
 local tuning=vise.weapon and vise.weapon.tuning
 if tuning and tuning.get_field then
  local ok,field=pcall(tuning.get_field,key,'time_between_shots')
  if ok and type(field)=='table' and type(field.value)=='number' and field.value>=.045 and field.value<=1 then
   return field.value
  end
 end
 return gap
end
local function cancelHold(r)
 if r.burst then
  log(string.format('maintien : demandes=%d baisses=%d duree=%.2f',r.burst.sent,r.burst.spent,r.time-r.triggerAt))
  r.burst=nil
 end
end
local function inspectShot(p,r)
 local e=r.requestShot
 if not e then return end
 if r.shot then e.seen=true end
 if r.time<e.at and not e.seen and (not e.hold or r.time<e.probe) then return end
 local ok,n,id=pcall(clipCount,p)
 local same=ok and n~=nil and e.id~=nil and id==e.id
 local spent=same and n<e.count
 if spent and n==0 then r.emptyCheck=id end
 if spent or r.time>=e.at then
  if e.hold and e.hold==r.burst then
   if spent then e.hold.spent+=1
   else cancelHold(r);r.suppress=true end -- no blind repeats on a dry/ignored request
  end
  log(string.format('detente bilan : tir=%s chargeur=%s=>%s baisse=%s',tostring(e.seen),tostring(e.count),if same then tostring(n) else '?',tostring(spent)))
  r.requestShot=nil
 end
end
-- Re-evaluate the live target at each request; no timer callback can shoot.
local function directShot(p,r,recovery,hold)
 if not r.rawAim or not r.rawFire or not r.aimPoint or not r.armOwned or r.scope or r.shot then return end
 if not hold and (r.forwarded or r.triggerSeen or r.time-r.triggerAt>.16) then return end
 if r.time<(r.gap or 0) or not r.checked or r.returning or r.blend or r.requestShot then return end
 if vise.gameui and vise.gameui.phone and vise.gameui.phone.is_open and vise.gameui.phone.is_open() then r.suppress=true;return end
 if not call('CAMERA::IS_SCREEN_FADED_IN','->b') or not ownView(r) then
  log('detente suspendue : camera ou transition');r.suppress=true;return
 end
 local target=r.aimPoint
 local known,count,uid=pcall(clipCount,p)
 if not known then count=nil;uid=nil end
 r.forwarded=true
 if count==0 then r.emptyCheck=uid;log('detente : chargeur vide');return end
 if hold and (not count or uid~=hold.id) then r.suppress=true;cancelHold(r);return end
 if recovery then
  if not count or count<=0 or uid~=recovery.id or count>recovery.count or r.requestShot then return end
  if recovery.key then
   -- This is a pre-press observation, not permission to fire a different item.
   local read,key=pcall(equipped,p)
   if not read or key~=recovery.key then return end
   if not hold then log(string.format('reprise : selection %08X chargeur=%d pret=false',key,count)) end
  elseif not hold then log('reprise : nouveau clic confirme sur chargeur '..count..' malgre pret=false') end
 end
 if not hold and uid and uid~=nullHandle and count then
  local key=if recovery then recovery.key else nil
  if not key then
   local read,value=pcall(equipped,p)
   if read then key=value end
  end
  local gap=if key then autoInterval(key) else nil
  if key~=r.lastSpec or not r.specLogged then
   r.lastSpec=key;r.specLogged=true
   log(string.format('arme : %08X mode=%s intervalle=%.3f',key or 0,if gap then 'auto' else 'clic',gap or .135))
  end
  if gap then hold={id=uid,interval=gap,sent=0,spent=0,key=key} end
 end
 local delay=if hold then hold.interval else .135
 r.gap=r.time+delay
 -- Match the in-game 0xEA479CCD story call: ped, vector, 1, -1.0, 0, -1.0.
 local ok,reason=pcall(call,'PED::_SHOOT_TRIGGER_AT_COORDS','h,v3,i32,f32,i32,f32->',p,target[1],target[2],target[3],1,-1.0,0,-1.0)
 if not ok then cancelHold(r);r.suppress=true;log('detente refusee '..tostring(reason));return end
 if hold then r.burst=hold;hold.sent+=1 end
 r.requestShot={count=count,id=uid,seen=false,hold=hold,probe=r.time+math.min(.06,delay),at=r.time+(if hold then math.max(.18,delay) else .115)}
 log(string.format('detente demandee : cap=%.1f pitch=%.1f XY=%.1f chargeur=%s',math.deg(r.armYaw),math.deg(r.armPitch),r.actual*3.6,tostring(count)))
end
-- 090: 0=>8 and 0=>30 were real clip increases but READY remained false.
-- Do not queue a second on-foot task behind a blocked task. Let a reload
-- already in progress finish; otherwise request only the equipped GUID.
local function serviceMagazine(p,r,wheel)
 local now=r.time;local job=r.magazine;local manual=r.reloadEdge
 -- READY may remain false across a mount or after switching from a dry gun.
 -- Observe the *current* clip before a physical click, never probe by firing.
 local watch=r.rawAim and not r.scope and not r.loading and not r.returning and not r.blend and r.checked
 if not watch or manual then r.aimClip=nil end
 if wheel or now<(r.wheelGrace or 0) then
  r.magazine=nil;r.emptyCheck=nil;r.requestShot=nil;r.dryId=nil;r.loadedClip=nil;r.aimClip=nil;r.wasWatching=false;return
 end
 local sampling=watch and not r.rawFire and not manual
 local first=sampling and not r.wasWatching
 r.wasWatching=sampling
 if not job and not manual and not r.emptyCheck and not (r.rawAim or r.rawFire) then return end
 if not job and not manual and not r.emptyCheck and now<(r.magCheck or 0) and not first then return end
 if job and now<job.poll and not r.loading then return end
 r.magCheck=now+.19
 if call('ANIMSCENE::_IS_CUTSCENE_PLAYING','->b') or call('CAMERA::IS_CINEMATIC_CAM_RENDERING','->b')
  or not call('CAMERA::IS_SCREEN_FADED_IN','->b') or not ownView(r)
  or (vise.gameui and vise.gameui.phone and vise.gameui.phone.is_open and vise.gameui.phone.is_open())
  or not call('WEAPON::IS_PED_ARMED','h,i32->b',p,4) then
  r.magazine=nil;r.emptyCheck=nil;r.loadedClip=nil;r.aimClip=nil;return
 end
 local n,id,uid=clipCount(p)
 if n==nil or not id or not uid or id==nullHandle then r.magazine=nil;r.emptyCheck=nil;r.loadedClip=nil;r.aimClip=nil;return end
 if r.aimClip and (id~=r.aimClip.id or n==0) then r.aimClip=nil end
 if r.emptyCheck and id~=r.emptyCheck then r.emptyCheck=nil;if n==0 then return end end
 if n>0 or id~=r.dryId then r.dryId=nil end
 if r.loadedClip and (r.loadedClip.id~=id or n==0) then r.loadedClip=nil end
 if r.loadedClip and r.loadedClip.blocked and call('WEAPON::IS_PED_WEAPON_READY_TO_SHOOT','h->b',p) then
  r.loadedClip.blocked=false;log('reprise : pret=true')
 end
 if job then
  if job.id~=id then
   r.magazine=nil;r.emptyCheck=nil;r.wasWatching=false;log('recharge annulee : autre arme');return
  end
  job.poll=now+.06
  if n>job.before then
   r.untilGun=math.max(r.untilGun or 0,now+.45)
   local ready=call('WEAPON::IS_PED_WEAPON_READY_TO_SHOOT','h->b',p)
   log(string.format('recharge confirmee : %d=>%d via %s pret=%s',job.before,n,job.via,tostring(ready)))
   r.magazine=nil;r.emptyCheck=nil
   r.loadedClip={id=id,count=n,blocked=not ready and (job.sent==true or job.before==0)}
   -- Story 0x9EDAAB12: force the SAME current item in hand, once only.
   -- Never switch to a different gun, synthesize ammunition or replay a click.
   if not ready and job.sent and not r.loading and not r.shot and not r.blend and r.checked
    and not call('ENTITY::IS_ENTITY_IN_AIR','h->b',p) and not call('PED::IS_PED_FALLING','h->b',p) then
    local ok=pcall(call,'WEAPON::SET_CURRENT_PED_WEAPON_BY_GUID','h,buf,b,i32,b,b,i32->',p,uid,true,0,false,false,4)
    log('reprise : meme arme en main demandee='..tostring(ok))
   end
   return
  end
  if now>=job.deadline then
   r.magazine=nil;r.emptyCheck=nil;r.dryId=if n==0 then id else nil
   log('recharge non confirmee : chargeur '..n..' ; R ou Cercle pour reessayer');return
  end
  if r.loading then job.observed=true;job.next=math.max(job.next,now+.20);return end
  if job.observed and job.before>0 and not job.sent then
   job.finish=job.finish or now+.18
   if now>=job.finish then r.magazine=nil;log('recharge native terminee : chargeur inchange') end
   return
  end
  if job.sent or now<job.next or r.shot or r.blend or not r.checked then return end
  if call('ENTITY::IS_ENTITY_IN_AIR','h->b',p) or call('PED::IS_PED_FALLING','h->b',p) then return end
  job.sent=true;job.via='GUID'
  local ok,accepted=pcall(call,'WEAPON::_RELOAD_PED_WEAPON_BY_GUID','h,buf->b',p,uid)
  log('recharge GUID : requete='..tostring(ok and accepted));return
 end
 if n>0 then
  r.emptyCheck=nil
  if sampling and not r.shot and not r.requestShot then
   r.aimClip=nil
   if not call('WEAPON::IS_PED_WEAPON_READY_TO_SHOOT','h->b',p) then
    local ok,key=pcall(equipped,p)
    if ok and key and key~=0 then r.aimClip={id=id,key=key,count=n,at=now} end
   end
  end
 end
 if not manual and (n~=0 or r.dryId==id) then return end
 if manual and r.loadedClip and n>=r.loadedClip.count then return end
 if r.shot or not r.checked or r.blend or r.returning then return end
 if call('ENTITY::IS_ENTITY_IN_AIR','h->b',p) or call('PED::IS_PED_FALLING','h->b',p) then return end
 r.emptyCheck=nil
 r.magazine={id=id,before=n,next=now+1.25,deadline=now+3.4,poll=now+.06,via='moteur',observed=r.loading}
 log(string.format('recharge %s : chargeur=%d attente GUID',if manual then 'manuelle' else 'auto',n))
end
local function trigger(p,r,wheel)
 if not r.rawFire then cancelHold(r);r.triggerAt=nil;r.received=false;r.suppress=false;return end
 local hold=r.burst
 if hold then
  if wheel or not r.rawAim or r.action~='tir' or r.scope or r.time<(r.wheelGrace or 0)
   or r.suppress or (vise.gameui and vise.gameui.phone and vise.gameui.phone.is_open and vise.gameui.phone.is_open())
   or not ownView(r) or not call('CAMERA::IS_SCREEN_FADED_IN','->b')
   or call('ANIMSCENE::_IS_CUTSCENE_PLAYING','->b') or call('CAMERA::IS_CINEMATIC_CAM_RENDERING','->b') then
   cancelHold(r);r.suppress=true;return
  end
  if r.loading or r.magazine then
   if not r.magazine or r.magazine.id~=hold.id or r.magazine.before~=0 then cancelHold(r);r.suppress=true end
   return
  end
  if r.dryId==hold.id then cancelHold(r);r.suppress=true;return end
  if r.shot or r.requestShot or r.time<(r.gap or 0) or hold.spent<hold.sent then return end
  local read,key=pcall(equipped,p)
  if not read or key~=hold.key then cancelHold(r);r.suppress=true;return end
 end
 if wheel or r.loading or r.magazine or r.action~='tir' or r.time<(r.wheelGrace or 0) then r.suppress=true end
 if r.suppress then return end
 if not r.triggerAt then r.triggerAt=r.time;r.triggerSeen=false;r.forwarded=false;r.noted=false end
 if r.shot then r.triggerSeen=true end
 if not hold and (r.triggerSeen or r.forwarded) then return end
 local live=pressed(FIRE)
 if live then r.received=true end
 local armed=call('WEAPON::IS_PED_ARMED','h,i32->b',p,4)
 local can=call('WEAPON::IS_PED_WEAPON_READY_TO_SHOOT','h->b',p)
 local air=call('ENTITY::IS_ENTITY_IN_AIR','h->b',p) or call('PED::IS_PED_FALLING','h->b',p)
 local ready=armed and can and not air
 if not r.noted or r.fireReady~=ready then
  log(string.format('clic entree=%s arme=%s pret=%s air=%s vise=%s XY=%.1f cible=%s appuis=%s demande=%s',tostring(live),tostring(armed),tostring(can),tostring(air),tostring(r.scope),r.actual*3.6,tostring(r.aimPoint~=nil),tostring(r.checked and not r.blend),tostring(r.rawAim)))
  if armed and not air and not can and not r.scope and not r.noted then
   local read,n,id=pcall(clipCount,p);local spec,key=pcall(equipped,p)
   log(string.format('selection : arme=%08X chargeur=%s meme=%s',if spec and key then key else 0,if read then tostring(n) else '?',tostring(r.aimClip~=nil and r.aimClip.id==id)))
  end
  r.noted=true;r.fireReady=ready
 end
 -- No delayed trigger: same refilled weapon or loaded selection confirmed
 -- before this click, re-read inside directShot. Holds require ammo drops.
 if (hold or not r.scope) and (not armed or air) then cancelHold(r);r.suppress=true;return end
 if can then r.aimClip=nil;if r.loadedClip then r.loadedClip.blocked=false end end
 local recovery=nil
 if armed and not air and not r.scope and not can then
  if r.loadedClip and r.loadedClip.blocked then recovery=r.loadedClip
  elseif r.aimClip and (hold or r.time-r.aimClip.at<=.45) then recovery=r.aimClip end
 end
 if not ready and not recovery then return end
 if call('ANIMSCENE::_IS_CUTSCENE_PLAYING','->b') or call('CAMERA::IS_CINEMATIC_CAM_RENDERING','->b') or not ownView(r) then return end
 if not r.scope then directShot(p,r,recovery,hold);return end
 -- One bridge only for a missed physical press, not another shot on an active action.
 if not live and not r.received then
  r.forwarded=true
  local sent=call('PAD::SET_CONTROL_VALUE_NEXT_FRAME','i32,u32,f32->b',0,FIRE,1.0)
  log('clic relais INPUT_ATTACK='..tostring(sent))
 end
end
-- Yield weapon inputs only, not the camera or primary riding stance. Keep our
-- collision probes; never drag a displaced player back or alter inventory/ammo.
local function enterGun(p,r)
 r.audit=0
 r.triggerAt=nil;r.received=false;r.suppress=false
 r.aimNote=false;r.carried=true
 call('PED::_CLEAR_PED_MAX_MOVE_BLEND_RATIO','h->',p)
 r.gun=true;r.freed=r.time
 log(string.format('armes : embarque a %.1f km/h',speed*3.6))
end
-- Relinquish only the riding camera, as in 089, not attachment or propulsion.
-- Never echo a game action back into itself. Only a physical button can feed
-- a missing hold. Stop on release; leave the axes and commit to the game.
local function radial(p,r,wheel)
 local allowed=wheel and call('CAMERA::IS_SCREEN_FADED_IN','->b') and not call('CAMERA::IS_CINEMATIC_CAM_RENDERING','->b')
   and not call('ANIMSCENE::_IS_CUTSCENE_PLAYING','->b')
 if allowed and not r.lastWheel then
  local ok,disabled=pcall(call,'WEAPON::_IS_WEAPON_SELECTION_DISABLED_FOR_PED','h,i32->b',p,0)
  r.noRelay=not ok or disabled;r.relay=false;r.wheelReport=nil
  r.wheelStart=equipped(p);r.suppress=r.rawFire
  log(string.format('roue : %s OPEN=%s selection interdite=%s',r.wheelSource,tostring(r.openLive),if ok then tostring(disabled) else '?'))
  if r.cam then releaseCam(r) end
  r.sight=nil;r.shoulder=0;r.focus=false
  clearArms(r);cancelHold(r);r.requestShot=nil;r.magazine=nil
 end
 if allowed then
  r.wheelCam=r.time+.14
  if not r.noRelay then
   for _,id in ipairs(radialKeys) do call('PAD::ENABLE_CONTROL_ACTION','i32,u32->',0,id) end
   if r.wheelPhysical and (r.relay or not r.openLive) then
    local sent=call('PAD::SET_CONTROL_VALUE_NEXT_FRAME','i32,u32,f32->b',0,OPEN,1)
    if not r.relay then log('roue : relais OPEN='..tostring(sent)) end
    r.relay=true
   end
  end
 elseif r.lastWheel then
  -- A queued value expires by itself. Do not write a synthetic release over
  -- another device, or replay a trigger that was held during selection.
  r.relay=false;r.wheelReport=r.time+.32
  if not r.noRelay and not r.skipWheel and not wheel then
   for _,id in ipairs(radialKeys) do call('PAD::ENABLE_CONTROL_ACTION','i32,u32->',0,id) end
  end
  log('roue : relachee')
 elseif r.wheelReport and r.time>=r.wheelReport then
  local now=equipped(p)
  log(string.format('roue : arme %08X -> %08X',r.wheelStart or 0,now or 0))
  r.wheelReport=nil
 end
 r.lastWheel=allowed
end
local function gunControl(p,r,want)
 if not r.gun then
  if not want or not r.checked or not r.clip or r.returning then return end
  if call('ANIMSCENE::_IS_CUTSCENE_PLAYING','->b') then return end
  enterGun(p,r)
 end
 if not call('ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY','h,h->b',p,r.obj) then return 'lost' end
 local px,py=call('ENTITY::GET_ENTITY_COORDS','h,b->v3',p,true)
 if (px-r.x)^2+(py-r.y)^2>.60^2 then return 'lost' end
 if not want then
  cancelHold(r);clearArms(r);r.focus=false;r.carried=nil;r.emptyCheck=nil;r.magazine=nil;r.requestShot=nil
  r.gun=false;r.returning=true;r.shot=false;r.scope=false;r.loading=false;r.aimClip=nil;r.wasWatching=false
  r.checked=false;r.sample=r.time+.24;r.wristAt=0;r.handDeadline=r.time+1.02
  log('armes : retour '..r.clip);return 'restoring'
 end
end
-- Never replace or stop the riding clip for an aim, shot, wheel or reload.
local function guardRide(p,r)
 if r.blend or (r.clip~='support' and r.clip~='glide') then return end
 if not r.fired and r.time<(r.guardAt or 0) then return end
 local l=point(p,r,bone(p,'skel_l_foot'));local d=point(p,r,bone(p,'skel_r_foot'))
 local support=r.clip=='support';local x=if support then .242 else .124;local z=if support then .100 else .227
 local err=math.max(math.abs(l[1]+.124),math.abs(d[1]-x),math.abs(l[2]+.055),math.abs(d[2]+.055),math.abs(l[3]-.227),math.abs(d[3]-z))
 if r.fired or err>.095 or r.time>=(r.guardReport or 0) then
  log(string.format('corps %s tir=%s ecart=%.3f G %.3f %.3f %.3f D %.3f %.3f %.3f',r.clip,tostring(r.fired),err,l[1],l[2],l[3],d[1],d[2],d[3]));r.guardReport=r.time+.85
 end
 assert(err<.31 and d[1]>l[1],'appuis perdus pendant visee')
 r.guardAt=r.time+.08
end
-- Only operate from a stationary support pose. A new choice previews for
-- 1.15 seconds. Stream it before detaching, and release cancelled requests.
local function cancelChoice(r)
 if r.pending then pcall(call,'STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED','u64->',r.pending) end
 r.pending=nil;r.choice=nil
end
local function garage(r,gas,brake,steer,wheel)
 local phone=vise.gameui and vise.gameui.phone
 r.showMeter=not wheel and not r.skipWheel and r.time>=(r.wheelGrace or 0) and not (phone and phone.is_open and phone.is_open())
  and ownView(r) and call('CAMERA::IS_SCREEN_FADED_IN','->b')
  and not call('ANIMSCENE::_IS_CUTSCENE_PLAYING','->b') and not call('CAMERA::IS_CINEMATIC_CAM_RENDERING','->b')
 r.braking=brake and speed>0
 r.canPick=r.showMeter and r.checked and r.clip=='support' and not r.blend and not r.gun and not r.action
  and not r.flight and not r.magazine and not r.loading and not r.returning and not r.safety and not gas and not brake and steer==0 and speed==0 and r.actual<.35 and r.kmh==0
 local prev=key('NUMPAD1');local nxt=key('NUMPAD3') or (pad('LS') and pad('DPAD_RIGHT') and not pad('LB') and not pad('DPAD_LEFT'))
 local step=(if nxt and not r.nextKey then 1 else 0)-(if prev and not r.prevKey then 1 else 0)
 local city=key('DECIMAL') or (pad('LS') and pad('DPAD_DOWN') and not pad('LB') and not pad('DPAD_LEFT'))
 local toggleCity=city and not r.cityKey
 r.nextKey,r.prevKey,r.cityKey=nxt,prev,city
 if not r.canPick or (prev and nxt) or (city and (prev or nxt)) then
  if r.choice then cancelChoice(r) end
  return
 end
 if toggleCity and not r.choice and r.profile.limit>25 then
  r.city=not r.city
  tell(if r.city then 'Mode ville : 25 km/h' else ('Limite modele : '..r.profile.limit..' km/h'))
  return
 end
 if step~=0 then
  local i=((r.choice or r.index)-1+step)%#fleet+1
  cancelChoice(r)
  if i~=r.index then r.choice=i;r.pickAt=r.time end
 end
 if not r.choice or r.time-r.pickAt<1.15 then return end
 if not r.pending then
  if not validModel(r.choice) then cancelChoice(r);tell('Modele absent du VFS - roue conservee');return end
  r.pending=vise.mm3_64(fleet[r.choice].asset)
  call('STREAMING::REQUEST_MODEL','u64->',r.pending)
 end
 if call('STREAMING::HAS_MODEL_LOADED','u64->b',r.pending) then return r.choice end
 if r.time-r.pickAt>6 then cancelChoice(r);tell('Chargement trop long - roue conservee') end
end
local function stop(reason)
 if ride and reason~='shutdown' then
  cancelChoice(ride)
  log(string.format('trajet %s : %.1f m, pic %d km/h',ride.profile.id,ride.trip,ride.peak))
  dropClips(rider,ride)
  releaseCam(ride)
  pcall(call,'PED::_CLEAR_PED_MAX_MOVE_BLEND_RATIO','h->',rider)
  local ok,attached=pcall(call,'ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY','h,h->b',rider,ride.obj)
  if ok and attached then pcall(call,'ENTITY::DETACH_ENTITY','h,b,b->',rider,true,true) end
 end
 ride=nil
 if model and reason~='shutdown' then pcall(call,'STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED','u64->',model) end
 model,loaded,refused,accepted=nil,false,0,false
 rider=nil;speed=0;age=0;ready=false
 log(reason or 'off');prop:remove(reason)
end
local function startModel(p,i,heldModel)
 local f=fleet[i];selected=i
 model=heldModel or vise.mm3_64(f.asset)
 -- BodyProp caches model_i and model across :remove(). Keep its deferred
 -- deletion queues; never feed the old hash to a new spawn.
 prop.models={f.asset};prop.model_i=1;prop.model=model;prop.tries=0
 prop.place_key='body_prop_place:'..f.asset
 if not heldModel then call('STREAMING::REQUEST_MODEL','u64->',model) end
 rider=p;log(string.format('garage %s : %s vmax=%d',f.id,f.asset,f.limit))
end
local function tick()
 local now=call('MISC::GET_GAME_TIMER','->i32')
 if now==last then return end
 local frameMs=now-(last or now)
 local dt=math.clamp(frameMs/1000,0,.08);last=now
 if #prop.asked>0 or #prop.leftover>0 then
  if not rider then prop:update(dt,false)
  elseif ride then
   -- During a ride we own the transform and no longer call BodyProp:update.
   -- Keep its deferred deletion queue alive, never sweep the mounted object.
   prop.clock+=dt;prop.since_sweep+=dt
   if prop.since_sweep>=1 then prop.since_sweep=0;prop:drop_leftover();prop:sweep() end
  end
 end
 local held=key('NUMPAD5') or (pad('LS') and pad('DPAD_LEFT') and not pad('LB'));local toggle=held and not down;down=held
 if toggle and rider then
  if ride and ride.flight then ride.landOff=true else stop('off');return end
 end
 if ride and ride.landOff and not ride.flight then stop('off');return end
 if not toggle and not rider then return end
 local p=call('PLAYER::PLAYER_PED_ID','->h')
 if not p or p==0 or (rider and rider~=p) or call('ENTITY::IS_ENTITY_DEAD','h->b',p) or call('PED::IS_PED_IN_ANY_VEHICLE','h,b,b,b->b',p,true,false,false) or call('PED::IS_PED_RAGDOLL','h->b',p) or call('ENTITY::IS_ENTITY_IN_WATER','h->b',p) or (not ride and call('ENTITY::IS_ENTITY_IN_AIR','h->b',p)) then stop('sol requis');return end
 local vx,vy,vz=call('ENTITY::GET_ENTITY_VELOCITY','h,i32->v3',p,-1)
 local actual=math.sqrt(vx*vx+vy*vy)
 if not rider then
  if actual>.45 then tell('Arrete-toi avant de monter');return end
  if not validModel(selected) then
   if selected==1 or not validModel(1) then tell('MR01 introuvable - verifier le catalogue');return end
   selected=1;tell('Modele absent - retour MR01')
  end
  bypass=not not key('NUMPAD2')
  startModel(p,selected,nil);tell('Chargement '..fleet[selected].name..' - reste immobile')
 end
 age+=dt
 if not loaded then
  if not call('STREAMING::HAS_MODEL_LOADED','u64->b',model) then
   if age>10 then tell('modele non charge');stop('streaming timeout');selected=1 end
   return
  end
  loaded=true;age=0;log('modele charge')
 end
 local prev,stage=refused,prop.stage
 if not ride then prop:update(dt,true,p) end
 if refused>prev and refused<10 then prop.next_spawn=prop.clock+.23 end
 if stage~=prop.stage then log('etape '..tostring(prop.stage)) end
 if prop.stage~='vehicle' then
  if age>15 or refused>=10 or (accepted and prop.stage=='none') then tell('Roue indisponible');stop('fin '..prop.stage);selected=1 end
  return
 end
 if not ride then
  mount(p);ride.dict=BASE
  local known=anim and anim.dict_exists(FIT)
  if known and not bypass and not quarantine then ride.dict=FIT end
  log('catalogue '..FIT..'='..tostring(known)..' choix='..ride.dict)
  if not known and not bypass then tell('rescan VFS pour 079, secours 071 actif') end
  return
 end
 local r=ride;r.time+=dt
 -- Velocity readback is zero for a transported ped. Measure the player, not the prop.
 local px,py=call('ENTITY::GET_ENTITY_COORDS','h,b->v3',p,true)
 if r.mx and now>r.ms and now-r.ms<=150 then
  actual=math.sqrt((px-r.mx)^2+(py-r.my)^2)*1000/(now-r.ms)
 else actual=0 end
 r.mx,r.my,r.ms=px,py,now;r.actual=actual
 if not call('ENTITY::DOES_ENTITY_EXIST','h->b',r.obj) or (not r.gun and not call('ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY','h,h->b',p,r.obj)) then
  if ready or r.time>.4 then tell('Fixation pilote perdue');stop('detach') end
  return
 end
 if not ready then
  ready=true
  local kind=input.pad_type and input.pad_type() or 'none'
  local sony=kind=='dualsense' or kind=='dualshock'
  log('pad '..kind..' / '..(input.pad_backend and input.pad_backend() or '?'))
  tell(if pad('LS') or kind~='none' then (if sony then 'L3 + droite : roue | L3 + bas : ville | L3 + gauche : descendre' else 'LS + droite : roue | LS + bas : ville | LS + gauche : descendre') else 'ZQSD / WASD | Pave : 1/3 roue, decimal ville, 5 descendre')
 end
 if sample(r,now)==false then stop('ecart de position roue');return end
 r.stepMs=frameMs
 if frameMs>150 or frameMs<0 then
  if r.probes then r.probes.invalid=true end
  cancelChoice(r)
 end
 local gas,brake,steer,power=driveInput(r)
 local want,wheel=weaponInput(p,r,actual)
 for _,id in ipairs(controls) do call('PAD::DISABLE_CONTROL_ACTION','i32,u32,b->',0,id,true) end
 if want or r.gun then balance.clear(r) end
 local state=gunControl(p,r,want)
 if not r.gun then call('PED::SET_PED_MAX_MOVE_BLEND_RATIO','h,f32->',p,0.0) end
 if state=='lost' then stop('armes : pilote hors rayon');return end
 -- Selection must work even during the short post-shot foot check.
 radial(p,r,wheel)
 if r.gun then
  if r.action and not wheel and r.time>=(r.wheelGrace or 0) then
   call('PAD::ENABLE_CONTROL_ACTION','i32,u32->',0,AIM)
   if r.magazine or (r.rawAim and not r.scope and r.dict==FIT and not r.armFault and r.rawFire and r.action=='tir') then
    call('PAD::DISABLE_CONTROL_ACTION','i32,u32,b->',0,FIRE,true)
   else call('PAD::ENABLE_CONTROL_ACTION','i32,u32->',0,FIRE) end
   call('PAD::ENABLE_CONTROL_ACTION','i32,u32->',0,RELOAD)
  end
  if r.carried and r.time-r.freed>.45 and not r.scope and r.action=='visee' and not r.aimNote then
   log('visee ViceGlide, camera 90 H x 30 V');r.aimNote=true
  end
 end
 if r.history then
  for j=#r.history,1,-1 do
   local c=r.history[j]
   if r.time>=c.check then
    c.sampleTime=r.time
    pcall(inspectContact,c,if c.late then 'suivi' else 'apres')
    if c.lateCheck and r.time<c.lateCheck then c.late=true;c.check=c.lateCheck;c.lateCheck=nil
    else table.remove(r.history,j) end
    if c==r.contact then r.contact=nil end
   end
  end
 end
 if not gas then r.safety=false end
 r.pressProp=gas and not brake
 if r.bumper and not r.bumper.ped and not r.pressProp then
  r.bumper.pressEnd=0;r.bumper.released=true
 end
 if not gas and r.touchProp then r.touchProp=nil end
 if r.checked and not r.saved then
  if r.index~=preference() then remember(r.index) end
  r.saved=true
 end
 local change=garage(r,gas,brake,steer,wheel)
 if change then
  local heldModel=r.pending;r.pending=nil
  stop('garage');startModel(p,change,heldModel);return
 end
 local ok,msg=true,nil
 ok,msg=pcall(feet,p,r)
 if ok and r.gun then ok,msg=pcall(guardRide,p,r) end
 if not ok then
  -- A late support loss doesn't invalidate a previously proven dictionary.
  -- If the automatic fallback ALSO fails on support, do not pin that broken
  -- fallback for the whole session. Only a new manual mount can try again.
  if not r.gun and not r.returning then
   if r.supportFault and ((r.dict==FIT and r.proven) or (r.dict==BASE and quarantine and not bypass)) then
    quarantine=false;log('appuis perdus au repos : 079 a reverifier a la prochaine montee')
   elseif r.dict==FIT then quarantine=true;log('079 suspendu : secours 071') end
  end
  stop('securite : '..tostring(msg))
  tell(if r.gun then 'appuis perdus en visee, descente' elseif r.returning then 'retour arme impossible, descente' elseif r.supportFault and not quarantine and not bypass then 'Appuis perdus - remonte a l arret' elseif r.dict==FIT then 'pose refusee, prochaine montee en 071' else 'animation invalide, descente');return
 end
 if r.returning and r.checked then r.returning=false;log('armes : appuis recuperes') end
 if r.handPause or not r.clip or (r.clip=='support' and not r.checked and speed==0 and not r.gun) then
  if r.probes then clearPath(r,p,false) end
  balance.clear(r);updateCam(r,dt);return
 end
 local focused=r.gun and r.focus
 -- Never reverse steering at speed. Keep MR01's original low-speed response;
 -- above its cap limit angular rate by lateral acceleration instead.
 local f=r.profile;local cap=(if r.city then 25 else f.limit)/3.6
 local prior=speed
 local accel=if brake then -f.brake*math.max(.45,power) elseif not gas then -1.2-.001*speed*speed elseif speed>power*cap+.03 then -2.2 else f.pull(f,speed)*power
 local turn=if speed<=25/3.6 then 2.2-.15*speed else 8.04/speed
 r.h+=dt*steer*turn*(if r.flight then .16 elseif focused then .65 else 1)
 if r.flight then accel=-.38 end
 local limit=if gas and speed<=power*cap then power*cap else cap
 speed=math.clamp(speed+dt*accel,0,limit)
 local moved=false
 if r.safety then speed=0 end
 r.driveDt=dt
 local clear,blocked=clearPath(r,p,speed>0)
 if not r.warningOff and (clear or r.warning) then
  local seen,err=pcall(anticipate,r,p,prior,dt)
  if not seen then r.warningOff=true;log('anticipation indisponible : '..tostring(err)) end
 end
 if speed>0 then
  if clear then
   local dist=math.min(speed*dt,r.freeStep or math.huge,r.edgeStep or math.huge)
   moved,blocked=track(r,dist,dt)
  end
  -- A delayed or invalid sweep must not bank acceleration for a jump.
  if not moved and r.freeStep and r.freeStep<.01 and prior>0 then
   -- Waiting for a physical body or a car: don't keep 80 km/h stored
   -- while stationary, or surge ahead the instant the path reopens.
   speed=math.min(prior,speed,math.max(.45,prior*math.exp(-4.2*dt)))
  end
  if not moved and not r.freeStep and prior>0 and f.id~='mr01' then speed=math.min(prior,speed) end
  if blocked then
   speed=0;r.safety=gas;r.kmh=0;r.metres=0;r.elapsed=0
   if gas and r.time>=(r.brakeTip or 0) then tell('Obstacle - relache et tourne');r.brakeTip=r.time+5 end
  end
 end
 if r.flight and not moved then fallInPlace(r,dt,blocked);moved=true end
 if speed==0 and not r.flight then r.ascent=0;r.grade=0;r.road=0;r.nearby=nil end
 r.stepDt=dt
 if moved or r.push>.24 then r.push=math.min(.66,r.push+dt) end
 if speed==0 and (not gas or r.safety) then r.push=0;r.travel=0 end
 if not r.returning or (r.clip~='support' and r.clip~='glide') then ok,msg=pcall(transition,p,r,moved) end
 if not ok then stop('transition refusee : '..tostring(msg));return end
 if moved then place(r) elseif steer~=0 then call('ENTITY::SET_ENTITY_HEADING','h,f32->',r.obj,r.h) end
 updateCam(r,dt)
 if r.gun then
  inspectShot(p,r)
  if r.magazine and r.rawFire and not r.burst then r.suppress=true end
  if not r.reloadFault then
   local ran,err=pcall(serviceMagazine,p,r,wheel)
   if not ran then r.magazine=nil;r.aimClip=nil;r.reloadFault=true;log('recharge suspendue : '..tostring(err)) end
  end
  local okArm,why=pcall(aimArms,p,r,dt,wheel)
  if not okArm then clearArms(r);r.armFault=true;log('bras desactives : '..tostring(why)) end
  trigger(p,r,wheel)
 elseif r.balance then
  local okPose,why=pcall(balance.apply,p,r,dt,prior,steer,turn,gas,brake,moved)
  if not okPose then balance.disable(r,why) end
 end
 if (gas or r.gun) and r.time>=r.report then
  r.report=r.time+1
  local x,y,z=call('ENTITY::GET_ENTITY_COORDS','h,b->v3',r.obj,true)
  log(string.format('roulage %.1f km/h XY=%.1f armes=%s porteur=%s move=%s erreur roue %.2f modele=%s HUD=%d/%d',speed*3.6,actual*3.6,tostring(r.gun),tostring(r.carried),tostring(moved),math.sqrt((x-r.x)^2+(y-r.y)^2+(z-r.z)^2),f.id,r.kmh,f.limit))
 end
end
vise.on_tick(function() local ok,e=pcall(tick);if not ok then pcall(stop,tostring(e)) end end)
vise.on_unload(stop)
log('1.0.0-rc.2 | One Wheel. No Rules. | TEST | visee | contact doux | balises | 12 departs | poussee | portes | objets | prise | idle | equilibre | Tab/LB/* armes | relax | approche | reception | BeGlide | visee large | Garage 1/3 | 079 | ZQSD/WASD, stick G, pavé | 5 ou LS + gauche | 079 continu | main droite | camera jeu + pave 7/9 +/- | sans ASI souris | camera 90 H x 30 V | tir auto')