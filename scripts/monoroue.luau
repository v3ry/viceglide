-- MR01 0.9.3 | VISE 1.2.0 | story mode only
-- ZQSD/WASD / LX,LY : conduite | Tab/L1, RMB/L2, LMB/R2, R/Cercle | Numpad 5 : monter / descendre | 8 : accelerer | 2 : freiner | 4 / 6 : tourner | 0 : vue
local Body = require("body_prop")
local function log(m) vise.log('MR01: '..m) end
local call=vise.native.call
local key=vise.input.is_down
local PROP='v3_mr01'
local prop=Body.new({models={PROP},bone=-1,log=log})
local ride=nil
-- Use Body only for streaming, asynchronous acquisition and deletion.
function prop:take(obj)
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
 if vise.gameui and vise.gameui.notice then pcall(vise.gameui.notice,'tip','MonoRoue',m,nil,3) end
end
local function floorAt(x,y,z)
 local out,norm=buffer.create(16),buffer.create(16)
 if call('MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD','v3,buf,buf->b',x,y,z,out,norm) then return buffer.readf32(out,0) end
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
local function weaponInput(p,r,actual)
 local wheel=key('TAB') or pad('LB') or pressed(SELECT)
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
-- 093: the game can give the scripted camera *no* INPUT_LOOK events.
-- Poll an optional VISE DirectInput/XInput adapter only during active free look.
-- Treat mouse counts as displacement, never as a per-second stick value.
local VERTICAL=math.rad(15)
local axes=vise.events
if axes and axes.on and axes.emit then
 local ok=pcall(axes.on,'mr01.look.axes',function(a)
  local r=ride
  if not r or not r.pollLook or type(a)~='table' then return end
  local x,y,rx,ry=a.x,a.y,a.rx,a.ry
  if type(x)~='number' or type(y)~='number' or type(rx)~='number' or type(ry)~='number' then return end
  if not (math.abs(x)<=2048 and math.abs(y)<=2048 and math.abs(rx)<=1000 and math.abs(ry)<=1000) then return end
  r.axes={x,y,rx*.001,ry*.001,r.time}
  if r.devices~=a.devices then
   r.devices=a.devices;log('camera DirectInput/XInput : peripheriques='..tostring(a.devices))
  end
 end)
 if not ok then axes=nil end
else axes=nil end
local function lookAxis(id)
 local ok,v=pcall(call,'PAD::GET_CONTROL_UNBOUND_NORMAL','i32,u32->f32',0,id)
 if ok and type(v)=='number' and math.abs(v)>.0001 then return math.clamp(v,-1,1) end
 ok,v=pcall(call,'PAD::GET_CONTROL_UNBOUND_NORMAL','i32,u32->f32',2,id)
 if ok and type(v)=='number' and math.abs(v)>.0001 then return math.clamp(v,-1,1) end
 local read,value=pcall(call,'PAD::GET_CONTROL_NORMAL','i32,u32->f32',0,id)
 return if read and type(value)=='number' and math.abs(value)>.0001 then math.clamp(value,-1,1) else 0
end
local function lookPair(r)
 local a=r.axes;r.axes=nil
 local x=(if key('NUMPAD9') then 1 else 0)-(if key('NUMPAD7') then 1 else 0)
 local y=(if key('ADD') then 1 else 0)-(if key('SUBTRACT') then 1 else 0)
 if x~=0 or y~=0 then return x,y,'pave' end
 if a and r.time-a[5]<=.09 then
  if a[1]~=0 or a[2]~=0 then
   r.mouseUntil=r.time+.055
   return a[1],-a[2],'souris-DI'
  end
  if a[3]^2+a[4]^2>.04 then
   local scale=math.sqrt(a[3]^2+a[4]^2)
   local rate=math.min(1,(scale-.2)/.8)/scale
   return a[3]*rate,a[4]*rate,'stick-XI'
  end
 end
 if r.time<(r.mouseUntil or 0) then return 0,0,'-' end
 local rx,ry=0,0
 if input.pad_axis then rx=input.pad_axis('RX') or 0;ry=input.pad_axis('RY') or 0 end
 if rx==rx and ry==ry and rx*rx+ry*ry>.0036 then
  return math.clamp(rx,-1,1),math.clamp(ry,-1,1),'stick'
 end
 return lookAxis(lookX),-lookAxis(lookY),'jeu'
end
local function trackLook(r,dt)
 local locked=r.lastWheel or r.time<(r.wheelGrace or 0) or
  (vise.gameui and vise.gameui.phone and vise.gameui.phone.is_open and vise.gameui.phone.is_open())
 local aimed=r.gun and r.rawAim and not locked
 local k=1-math.exp(-16*dt)
 r.shoulder=(r.shoulder or 0)+((if aimed then 1 else 0)-(r.shoulder or 0))*(1-math.exp(-11*dt))
 if not r.sightYaw then
  r.sightYaw=0;r.lookPitch=PITCH;r.viewYaw=0;r.viewPitch=PITCH
 end
 local side,up,source=0,0,'-'
 if not locked and r.render and r.camGood~=false then
  r.pollLook=true
  if axes and not pcall(axes.emit,'mr01.look.poll',true) then axes=nil end
  side,up,source=lookPair(r)
  -- Only suppress the underlying gameplay orbit after sampling. The phone
  -- and weapon wheel keep both axes, including the wheel closing grace time.
  call('PAD::DISABLE_CONTROL_ACTION','i32,u32,b->',0,lookX,true)
  call('PAD::DISABLE_CONTROL_ACTION','i32,u32,b->',0,lookY,true)
 else r.pollLook=false;r.axes=nil;r.mouseUntil=nil end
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
 if source=='souris-DI' then
  local gain=if aimed then .0013 else .0018
  dx=math.clamp(side*gain,-.38,.38);dy=math.clamp(up*gain,-.30,.30)
 end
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
 r.pollLook=false;r.axes=nil;r.cam=nil;r.render=nil;r.prevCam=nil;r.camGood=nil;r.fov=nil;r.missed=0;r.audit=0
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
 log(string.format('vue id=%d active=%s rendu=%s jeu=%s ecart=%.2fm recul=%.2f pitch=%.3f objet=%s Y sol/moyeu/haut=%.2f/%.2f/%.2f',r.cam,tostring(active),tostring(rendered),tostring(gameplay),err,r.dist,pitch,tostring(screen),frameY(r,0),frameY(r,.22),frameY(r,.47)))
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
local function frameRide(r,dt)
 local toggle=key('NUMPAD0')
 if toggle and not r.toggle then
  if not r.camFail then r.closeView=not r.closeView end
  r.alt=nil;r.lost=0;r.camFail=nil
  log(if r.closeView then 'vue MR01 proche' else 'vue MR01 large')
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
 local pivot=r.z+.98+.63*mix+.41*lift*lift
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
 local dist=math.min(r.dist,FAR-1.22*mix-.68*r.zoom*(1-mix))
 -- Lift over the rider at very short distances instead of crossing his back.
 pivot=math.max(pivot,r.z+2.01-1.10*math.clamp((dist-.42)/1.04,0,1))
 local cx,cy,cz=r.x+a*dist,r.y-b*dist,math.max(r.z+.46,pivot+slope*dist)
 local fov=math.clamp(2*math.deg(math.atan((1.37-.78*mix)/dist)),49,87)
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
 r.prevCam={cx,cy,cz,r.h,r.viewYaw,r.viewPitch,r.wasAiming,r.lookSource}
end
local function updateCam(r,dt)
 local ok,e=pcall(frameRide,r,dt)
 if not ok then releaseCam(r);r.camFail=true;log('camera '..tostring(e)) end
end
-- Read-only obstacle probes. Never write to a hit entity, even if it is ambient.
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
 if not call('ENTITY::DOES_ENTITY_EXIST','h->b',q) then
  log('contact '..c.kind..' '..stage..' handle absent');return
 end
 local vis=call('ENTITY::IS_ENTITY_VISIBLE','h->b',q)
 local screen=call('ENTITY::IS_ENTITY_ON_SCREEN','h->b',q)
 local alpha=call('ENTITY::GET_ENTITY_ALPHA','h->i32',q)
 log(string.format('contact %s %s visible=%s ecran=%s alpha=%d',c.kind,stage,tostring(vis),tostring(screen),alpha))
end
local function obstacle(r,p,q)
 r.blockedUntil=r.time+.19
 if r.time<(r.noteAfter or 0) and r.lastBlock==q then return end
 local ok,kind=pcall(contactType,r,p,q);if not ok then kind='inconnu' end
 r.lastBlock=q;r.noteAfter=r.time+1.5
 log(string.format('frein %s %.1f km/h',kind,speed*3.6))
 if kind=='pieton' or kind=='vehicule' then
  local c={q=q,kind=kind,check=r.time+.45}
  r.contact=c;pcall(inspectContact,c,'avant')
 end
end
-- Two overlapping swept volumes, with the lower start in front of the MR01 shell.
-- Advance only on a complete, recent pair taken along this heading. No stale pass.
local function heldWeapon(r,p)
 if not r.gun then return nil end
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
local function clearPath(r,p,want)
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
      if gear then
       if r.gear~=q then r.gear=q;log('sonde : accessoire lie au pilote');pcall(contactInfo,r,q,probe,batch) end
       if batch.exclude~=q then batch.recheck=true;r.extraProbe=q end
      elseif q==p or q==r.obj then
       if not r.selfNoted then log('sonde '..probe.level..' : '..(if q==p then 'pilote' else 'roue')..' exclu');r.selfNoted=true end
      elseif q==held and held~=probe.held then
       batch.recheck=true -- changed weapon during the sweep; withhold travel until retested
      elseif q==probe.held and q==held then
       if not r.weaponProbe then log('sonde : arme en main, controle avant supplementaire');r.weaponProbe=true end
      else
       if not batch.hit then
        obstacle(r,p,q)
        if batch.armed and q~=nullHandle and r.lastDetail~=q then
         pcall(contactInfo,r,q,probe,batch)
         r.lastDetail=q
         log(string.format('sonde %d impact relatif %.2f %.2f %.2f',probe.level,buffer.readf32(probe.pos,0)-r.x,buffer.readf32(probe.pos,4)-r.y,buffer.readf32(probe.pos,8)-r.z))
        end
       end
       batch.hit=true
      end
     end
    end
   end
  end
  if waiting and r.time-batch.time<.25 then return false,batch.hit or batch.invalid end
  if waiting or r.time-batch.time>=.16 then batch.invalid=true end
  clear=not waiting and not batch.recheck and not batch.invalid and not batch.hit and r.time-batch.time<.16 and math.abs(r.h-batch.h)<.20
  r.probes=nil
 end
 local blocked=r.time<(r.blockedUntil or 0) or (batch and (batch.hit or batch.invalid))
 if want then
  local fx,fy=-math.sin(r.h),math.cos(r.h)
  local reach=.72+.105*speed
  local extra=r.extraProbe
  if extra then
   local ok,linked=pcall(carriedObject,r,p,extra)
   if not r.gun or not ok or not linked then extra=nil;r.extraProbe=nil end
  end
  local nextBatch={h=r.h,time=r.time,x=r.x,y=r.y,z=r.z,armed=r.gun,exclude=extra}
  -- The previous pass has cleared the next .24 m before the wheel advances.
  -- During continuous forward fire sweep toward the front of the rider, not
  -- out from the chest. Keep close coverage on startup, turns and after a gap.
  local forward=r.gun and clear and not blocked and r.travel>0 and math.abs(batch.h-r.h)<.035 and speed>1
  if forward then reach=math.max(.92,reach) end
  -- A hit on the held weapon is not clearance. Require a second forward sweep
  -- ignoring that exact handle in the same batch, without masking world props.
  for i=1,(if extra then 5 elseif held then 3 else 2) do
   if i==3 and not held then continue end
   local low=i==1 or i==4
   local start=if low then .43 elseif i==3 then .61 else .14
   local z=r.z+(if low then .58 else 1.17)
   local finish=reach
   if forward then start,finish=reach,.73
   elseif i>=3 then start,finish=math.max(reach,1.08),start end
   local ignore=if i>=4 then extra elseif i==3 then held else p
   local id=call('SHAPETEST::START_SHAPE_TEST_CAPSULE','v3,v3,f32,i32,h,i32->i32',r.x+fx*start,r.y+fy*start,z,r.x+fx*finish,r.y+fy*finish,z,.32,31,ignore,7)
   if id and id~=0 and id~=-1 then
    table.insert(nextBatch,{id=id,held=if i~=3 then held else nil,level=i,hit=buffer.create(16),pos=buffer.create(16),norm=buffer.create(16),entity=buffer.create(16)})
   else nextBatch.invalid=true end
  end
  if nextBatch.invalid then
   if r.time>=(r.probeNote or 0) then log('sonde indisponible - frein');r.probeNote=r.time+3 end
   blocked=true
  end
  r.probes=nextBatch
 end
 return clear and not blocked,blocked
end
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
-- 079 continuously owns the seat and left arm. Only the right chain is posed.
-- Generated from that skeleton by ride089/arm.py; rotations are xyzw.
local rightRest={{{-0.09329825,0.62263315,0.03568530,0.77611207},{0.00000000,0.00000000,0.19080900,0.98162718}},{{-0.09070636,0.60958634,0.03615388,0.78668275},{0.00000000,0.00000000,0.23344536,0.97236992}}}
local clavInv,upperBase,elbow,handBase={0.01727340,-0.02592919,0.09981770,0.99451784},{0.34052832,0.42291622,0.52665620,0.65407613},{0.00000000,0.00000000,0.23041097,0.97309341},{0.00000000,0.00000000,-0.12467473,0.99219767}
local function clearArms(r)
 if r.armOwned then pcall(anim.pose.clear_all);r.armOwned=false end -- owner only, TTL on failure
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
-- Read the current weapon's forward axis, not the other hand. Estimate the
-- grip correction in hand-local space on stable frames; never rotate the prop.
local function grip(r,gun,pose)
 if gun~=r.trackWeapon then r.trackWeapon=gun;r.wristFix=nil;r.gunDir=nil end
 local fix=r.wristFix or I
 if gun and r.gunDir and not r.shot and not r.loading and r.raise==1 then
  local prev=r.gunDir
  local dot=math.abs(prev[1]*pose[1]+prev[2]*pose[2]+prev[3]*pose[3]+prev[4]*pose[4])
  if dot>.99965 then
   local ok,x,y,z=pcall(call,'ENTITY::GET_ENTITY_FORWARD_VECTOR','h->v3',gun)
   if ok and type(x)=='number' and math.abs(x*x+y*y+z*z-1)<.025 then
    local c,s=math.cos(r.h),math.sin(r.h)
    local dir=mul(mul(inv(prev),{x*c+y*s,-x*s+y*c,z,0}),prev)
    r.axisGap=math.deg(math.acos(math.clamp(dir[1],-1,1)))
    local hand=mul(prev,fix)
    local v=mul(mul(inv(hand),{x*c+y*s,-x*s+y*c,z,0}),hand)
    if v[1]>.32 then
     local n=math.sqrt(2+2*v[1]);local wanted={0,v[3]/n,-v[2]/n,n*.5}
     if wanted[4]<.955 then wanted=qm(I,wanted,.302/math.acos(wanted[4])) end
     fix=qm(fix,wanted,.28);r.wristFix=fix
    end
   end
  end
 end
 r.gunDir=if r.raise==1 then pose else nil
 return fix
end
local function aimArms(p,r,dt,wheel)
 if r.dict~=FIT or r.armFault then return end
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
 local upper=mul(rot,upperBase);local rest=rightRest[if r.clip=='support' then 1 else 2]
 local fix=grip(r,heldWeapon(r,p),mul(mul(upper,elbow),handBase))
 local rows={skel_r_upperarm=row(qm(rest[1],mul(clavInv,upper),r.raise)),
  skel_r_forearm=row(qm(rest[2],elbow,r.raise)),skel_r_hand=row(qm(I,mul(handBase,fix),r.raise))}
 local ok,reason=anim.pose.set_many(p,rows,{weight=1,additive=false,ttl=180})
 assert(ok,reason or 'rotation refusee');r.armOwned=true
 if not r.armAt then r.armAt=r.time+.25 end
 if r.fired or r.time>=r.armAt then
  local l=point(p,r,bone(p,'skel_l_hand'));local d=point(p,r,bone(p,'skel_r_hand'))
  log(string.format('main droite %s cible=%s cap=%.1f pitch=%.1f poignet=%s axe=%.1f point=%s mainD %.2f %.2f %.2f reposG %.2f %.2f %.2f',r.clip,tostring(r.aimPoint~=nil),math.deg(r.armYaw),math.deg(r.armPitch),tostring(r.wristFix~=nil),r.axisGap or -1,tostring(r.marker~=nil),d[1],d[2],d[3]-r.height,l[1],l[2],l[3]-r.height))
  r.armAt=r.time+.7
 end
end
if vise.ui and vise.ui.on_hud and vise.ui.viewport_size and vise.ui.draw_line then
 vise.ui.on_hud(function()
  local m=ride and ride.gun and ride.armOwned and ride.marker
  if not m then return end
  local w,h=vise.ui.viewport_size();if not w or w<=0 or h<=0 then return end
  local x,y=m[1]*w,m[2]*h;local s=math.clamp(h/850,1,2)
  vise.ui.draw_line(x-s,y,x+s,y,12,16,19,205,5*s)
  vise.ui.draw_line(x-s,y,x+s,y,255,if m[3] then 247 else 155,if m[3] then 225 else 38,251,2.4*s)
 end)
end
local function dropClips(p,r)
 if not anim then return end
 clearArms(r)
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
 local ok=l[1]<-.14 and l[1]>-.43 and q[1]>.14 and q[1]<.43 and math.abs(l[2])<.28 and math.abs(q[2])<.28 and a>-.24 and b>-.24 and a<.05 and b<.05 and math.abs(a-b)<.115
 log(string.format('079 poignets %s G %.3f %.3f %.3f D %.3f %.3f %.3f ecart=%.3f valide=%s',r.clip,l[1],l[2],a,q[1],q[2],b,q[1]-l[1],tostring(ok)))
 return ok,(q[1]-l[1])>0 and (q[1]-l[1])<.52 and math.abs(a-b)<.21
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
 if not plausible then error('appuis incoherents '..r.clip) end
 if not active then error('pose inactive '..r.clip) end
 -- Correction belongs to this endpoint only. Never accumulate it across rides.
 if shape and active and math.abs(dz)>.009 and r.fitPass==1 and not r.trimmed[r.clip] and math.abs(dz)<.095 then
  r.trimmed[r.clip]=math.clamp(dz,-.060,.060)
  anchor(p,r,steps[r.clip].rise,false)
  log(string.format('origine %s %.3f %.3f %.3f',r.clip,r.ox,r.oy,r.height))
 end
 if not good and r.fitPass>=2 then error('appuis non valides '..r.clip) end
 if not r.gun and r.dict==FIT and good and (not r.validated or r.fitPass<=2 or r.time>=(r.wristAt or 0)) then
  r.wristAt=r.time+2.5
  local valid,holding=wristCheck(p,r)
  if not valid and holding and r.returning and r.time<r.handDeadline then
   -- Hands can remain on the gun while both pedal positions already pass.
   r.checked=false;r.sample=r.time+.15;r.wristAt=0;return
  end
  if not valid and (r.fitPass>=2 or not support) then error('poignets hors cible '..r.clip) end
  if r.returning then good=good and valid end
  if support and not r.validated then
   good=valid and r.firstHands==true
   r.firstHands=valid
   if good then r.validated=true;log('079 appuis et poignets confirmes') end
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
 if speed==0 then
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
  if not hold then log('reprise : nouveau clic confirme sur chargeur '..count..' malgre pret=false') end
 end
 if not hold and uid and uid~=nullHandle and count then
  local read,key=pcall(equipped,p)
  if not read then key=nil end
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
 if wheel or now<(r.wheelGrace or 0) then
  r.magazine=nil;r.emptyCheck=nil;r.requestShot=nil;r.dryId=nil;r.loadedClip=nil;return
 end
 if not job and not manual and not r.emptyCheck and not (r.rawAim or r.rawFire) then return end
 if not job and not manual and not r.emptyCheck and now<(r.magCheck or 0) then return end
 if job and now<job.poll and not r.loading then return end
 r.magCheck=now+.19
 if call('ANIMSCENE::_IS_CUTSCENE_PLAYING','->b') or call('CAMERA::IS_CINEMATIC_CAM_RENDERING','->b')
  or not call('CAMERA::IS_SCREEN_FADED_IN','->b') or not ownView(r)
  or (vise.gameui and vise.gameui.phone and vise.gameui.phone.is_open and vise.gameui.phone.is_open())
  or not call('WEAPON::IS_PED_ARMED','h,i32->b',p,4) then
  r.magazine=nil;r.emptyCheck=nil;r.loadedClip=nil;return
 end
 local n,id,uid=clipCount(p)
 if n==nil or not id or not uid or id==nullHandle then r.magazine=nil;r.emptyCheck=nil;r.loadedClip=nil;return end
 if r.emptyCheck and id~=r.emptyCheck then r.emptyCheck=nil;return end
 if n>0 or id~=r.dryId then r.dryId=nil end
 if r.loadedClip and (r.loadedClip.id~=id or n==0) then r.loadedClip=nil end
 if r.loadedClip and r.loadedClip.blocked and call('WEAPON::IS_PED_WEAPON_READY_TO_SHOOT','h->b',p) then
  r.loadedClip.blocked=false;log('reprise : pret=true')
 end
 if job then
  if job.id~=id then r.magazine=nil;r.emptyCheck=nil;log('recharge annulee : autre arme');return end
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
 if n>0 then r.emptyCheck=nil end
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
  r.noted=true;r.fireReady=ready
 end
 -- Only a fresh press or a continuously held, confirmed automatic burst on
 -- the same refilled weapon can recover from a latched false READY.
 if hold and (not armed or air) then cancelHold(r);r.suppress=true;return end
 if can and r.loadedClip then r.loadedClip.blocked=false end
 local recovery=if armed and not air and not r.scope and not can and r.loadedClip and r.loadedClip.blocked then r.loadedClip else nil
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
local function gunControl(p,r,want,wheel)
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
  r.gun=false;r.returning=true;r.lastWheel=false;r.shot=false;r.scope=false;r.loading=false
  r.checked=false;r.sample=r.time+.24;r.wristAt=0;r.handDeadline=r.time+1.02
  log('armes : retour '..r.clip);return 'restoring'
 end
 if wheel and not r.lastWheel then
  local ok,disabled=pcall(call,'WEAPON::_IS_WEAPON_SELECTION_DISABLED_FOR_PED','h,i32->b',p,0)
  log('roue : selection interdite='..(if ok then tostring(disabled) else '?'))
 end
 r.lastWheel=wheel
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
local function stop(reason)
 if ride and reason~='shutdown' then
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
local function tick()
 local now=call('MISC::GET_GAME_TIMER','->i32')
 if now==last then return end
 local dt=math.clamp((now-(last or now))/1000,0,.08);last=now
 if not rider and (#prop.asked>0 or #prop.leftover>0) then prop:update(dt,false) end
 local held=key('NUMPAD5') or (pad('LS') and pad('DPAD_LEFT') and not pad('LB'));local toggle=held and not down;down=held
 if toggle and rider then stop('off');return end
 if not toggle and not rider then return end
 local p=call('PLAYER::PLAYER_PED_ID','->h')
 if not p or p==0 or (rider and rider~=p) or call('ENTITY::IS_ENTITY_DEAD','h->b',p) or call('PED::IS_PED_IN_ANY_VEHICLE','h,b,b,b->b',p,true,false,false) or call('PED::IS_PED_RAGDOLL','h->b',p) or call('ENTITY::IS_ENTITY_IN_WATER','h->b',p) or (not ride and call('ENTITY::IS_ENTITY_IN_AIR','h->b',p)) then stop('sol requis');return end
 local vx,vy,vz=call('ENTITY::GET_ENTITY_VELOCITY','h,i32->v3',p,-1)
 local actual=math.sqrt(vx*vx+vy*vy)
 if not rider then
  if actual>.45 then tell('Arrete-toi avant de monter');return end
  if not call('STREAMING::IS_MODEL_VALID','u64->b',vise.mm3_64(PROP)) then tell('MR01 introuvable - verifier le catalogue');return end
  model=vise.mm3_64(PROP)
  call('STREAMING::REQUEST_MODEL','u64->',model)
  bypass=not not key('NUMPAD2')
  rider=p;tell('Chargement MR01 - reste immobile')
 end
 age+=dt
 if not loaded then
  if not call('STREAMING::HAS_MODEL_LOADED','u64->b',model) then
   if age>10 then tell('MR01 : modele non charge');stop('streaming timeout') end
   return
  end
  loaded=true;age=0;log('modele charge')
 end
 local prev,stage=refused,prop.stage
 if not ride then prop:update(dt,true,p) end
 if refused>prev and refused<10 then prop.next_spawn=prop.clock+.23 end
 if stage~=prop.stage then log('etape '..tostring(prop.stage)) end
 if prop.stage~='vehicle' then
  if age>15 or refused>=10 or (accepted and prop.stage=='none') then tell('MR01 indisponible');stop('fin '..prop.stage) end
  return
 end
 if not ride then
  mount(p);ride.dict=BASE
  local known=anim and anim.dict_exists(FIT)
  if known and not bypass and not quarantine then ride.dict=FIT end
  log('catalogue '..FIT..'='..tostring(known)..' choix='..ride.dict)
  if not known and not bypass then tell('MR01 : rescan VFS pour 079, secours 071 actif') end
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
  tell(if pad('LS') or kind~='none' then (if sony then 'Stick G conduite, D camera | L1 armes | L2/R2 viser/tirer | L3 + gauche : descendre' else 'Stick G conduite, D camera | LB armes | LT/RT viser/tirer | LS + gauche : descendre') else 'ZQSD / WASD ou pave | Tab armes | souris camera/viser/tirer | 5 descendre')
 end
 local gas,brake,steer,power=driveInput(r)
 local want,wheel=weaponInput(p,r,actual)
 for _,id in ipairs(controls) do call('PAD::DISABLE_CONTROL_ACTION','i32,u32,b->',0,id,true) end
 local state=gunControl(p,r,want,wheel)
 if not r.gun then call('PED::SET_PED_MAX_MOVE_BLEND_RATIO','h,f32->',p,0.0) end
 if state=='lost' then stop('armes : pilote hors rayon');return end
 if r.gun then
  -- Preserve the native weapon wheel and firing task.
  if wheel then call('PAD::ENABLE_CONTROL_ACTION','i32,u32->',0,SELECT) end
  if r.action and not wheel then
   call('PAD::ENABLE_CONTROL_ACTION','i32,u32->',0,AIM)
   if r.magazine or (r.rawAim and not r.scope and r.dict==FIT and not r.armFault and r.rawFire and r.action=='tir') then
    call('PAD::DISABLE_CONTROL_ACTION','i32,u32,b->',0,FIRE,true)
   else call('PAD::ENABLE_CONTROL_ACTION','i32,u32->',0,FIRE) end
   call('PAD::ENABLE_CONTROL_ACTION','i32,u32->',0,RELOAD)
  end
  if r.carried and r.time-r.freed>.45 and not r.scope and r.action=='visee' and not r.aimNote then
   log('visee MR01, camera 90 H x 30 V');r.aimNote=true
  end
 end
 if r.contact and r.time>=r.contact.check then
  pcall(inspectContact,r.contact,'apres');r.contact=nil
 end
 if not gas then r.safety=false end
 local ok,msg=true,nil
 ok,msg=pcall(feet,p,r)
 if ok and r.gun then ok,msg=pcall(guardRide,p,r) end
 if not ok then
  if r.dict==FIT and not r.gun and not r.returning then quarantine=true;log('079 suspendu pour cette session') end
  stop('securite : '..tostring(msg))
  tell(if r.gun then 'MR01 : appuis perdus en visee, descente' elseif r.returning then 'MR01 : retour arme impossible, descente' elseif r.dict==FIT then 'MR01 : pose refusee, prochaine montee en 071' else 'MR01 : animation invalide, descente');return
 end
 if r.returning and r.checked then r.returning=false;log('armes : appuis recuperes') end
 if not r.clip or (r.clip=='support' and not r.checked and speed==0 and not r.gun) then
  if r.probes then clearPath(r,p,false) end
  updateCam(r,dt);return
 end
 local focused=r.gun and r.focus
 local cap=25/3.6
 local accel=if brake then -5*math.max(.45,power) elseif not gas then -1.2 elseif speed>power*cap+.03 then -2.2 elseif r.push<.24 then 4.1*power else 2.2*power
 r.h+=dt*steer*(2.2-.15*speed)*(if focused then .65 else 1)
 speed=math.clamp(speed+dt*accel,0,cap)
 local moved=false
 if r.safety then speed=0 end
 local clear,blocked=clearPath(r,p,speed>0)
 if speed>0 then
  if clear then
   local dist=math.min(.24,speed*dt)
   local x,y=r.x-math.sin(r.h)*dist,r.y+math.cos(r.h)*dist
   local z=floorAt(x,y,r.z+.55)
   if z and math.abs(z-r.z)<.18 then
    moved=true;r.x,r.y,r.z=x,y,z;r.travel+=dist
   else speed=0 end
  elseif blocked then
   speed=0;r.safety=gas
   if gas and r.time>=(r.brakeTip or 0) then tell('Obstacle - relache et tourne');r.brakeTip=r.time+5 end
  end
 end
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
   if not ran then r.magazine=nil;r.reloadFault=true;log('recharge suspendue : '..tostring(err)) end
  end
  local okArm,why=pcall(aimArms,p,r,dt,wheel)
  if not okArm then clearArms(r);r.armFault=true;log('bras desactives : '..tostring(why)) end
  trigger(p,r,wheel)
 end
 if (gas or r.gun) and r.time>=r.report then
  r.report=r.time+1
  local x,y,z=call('ENTITY::GET_ENTITY_COORDS','h,b->v3',r.obj,true)
  log(string.format('roulage %.1f km/h XY=%.1f armes=%s porteur=%s move=%s erreur roue %.2f',speed*3.6,actual*3.6,tostring(r.gun),tostring(r.carried),tostring(moved),math.sqrt((x-r.x)^2+(y-r.y)^2+(z-r.z)^2)))
 end
end
vise.on_tick(function() local ok,e=pcall(tick);if not ok then pcall(stop,tostring(e)) end end)
vise.on_unload(stop)
log('0.9.3 | 079 | ZQSD/WASD, stick G, pavé | 5 ou LS + gauche | 079 continu | main droite | DirectInput/XInput + pave 7/9 +/- | camera 90 H x 30 V | tir auto')