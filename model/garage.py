"""Original ViceGlide fleet — isolated Python with bpy 4.3 (not a live scene).
Usage: python garage.py fresh_output_directory [--render] [--new-only]. Metres, +Y forward.
The pedal decks match MR01 079. Shells are stylised, not manufacturer CAD.
"""
from pathlib import Path
import sys
out=Path(sys.argv[1]).absolute()
out.mkdir(exist_ok=False,parents=True)
styles={
 # outer radius, crown, shell width fore/aft, colour, kick panel slope
 'v8s':(.203,.465,.360,'Light',.08),
 'v9': (.205,.494,.315,'Stop',-.16),
 'aero':(.206,.527,.286,'Ice',.19),
 's16':(.214,.500,.350,'Cobalt',-.20),
 's22':(.248,.585,.385,'Stop',.32),
 'v13':(.276,.639,.415,'Cobalt',-.08),
 'f18':(.235,.578,.354,'Light',-.31),
 'falko':(.182,.446,.306,'Light',-.23),
 't4x':(.217,.542,.356,'Stop',.12),
 'xr30':(.254,.631,.465,'Cobalt',-.07),
 'p6': (.273,.662,.448,'Alloy',.16),
}
import bpy as b, mathutils as mu, os
from math import *



def setup():
 global s,M,wheel
 b.ops.wm.read_factory_settings(use_empty=True)
 s=b.context.scene;M={}
 for n,col,metal,r in [('Ice',(.86,.91,.98),.16,.22),('Pad',(.38,.45,.56),.05,.44),('Rim',(.105,.13,.18),.86,.24),('Grip',(.012,.017,.024),0,.62),('Alloy',(.45,.52,.62),.79,.31),('Cobalt',(.015,.19,.68),.48,.24),('Light',(.19,.8,1),.2,.19),('Stop',(.96,.025,.02),.2,.23)]:
  m=b.data.materials.new(n);m.use_nodes=True;m.diffuse_color=(*col,1);p=m.node_tree.nodes['Principled BSDF'];p.inputs['Base Color'].default_value=m.diffuse_color;p.inputs['Metallic'].default_value=metal;p.inputs['Roughness'].default_value=r;M[n]=m
 b.ops.object.empty_add(location=(0,0,Z));wheel=b.context.object;wheel.name='Rotor_X';wheel.empty_display_size=.035
def finish(o,n,m,rot=False):
 o.name=n;o.data.materials.append(M[m]);o.select_set(False)
 if rot:o.parent=wheel;o.location.z-=Z
 return o
def ring(n,m,profile,z=None,rot=False):
 if z is None:z=Z
 N=48;v=[];f=[]
 for x,r in profile:
  for i in range(N):
   a=i*tau/N;v.append((x,r*cos(a),z+r*sin(a)))
 for j in range(len(profile)):
  for i in range(N):
   a=j*N+i;c=j*N+(i+1)%N;f.append((a,(a+N)%len(v),(c+N)%len(v),c))
 mesh=b.data.meshes.new(n);mesh.from_pydata(v,[],f);o=b.data.objects.new(n,mesh);s.collection.objects.link(o)
 for p in mesh.polygons:p.use_smooth=True
 return finish(o,n,m,rot)
def box(n,m,pos,size,r,ang=0,rot=False,seg=3):
 b.ops.mesh.primitive_cube_add(size=1,location=pos);o=b.context.object;o.dimensions=size;b.ops.object.transform_apply(location=False,rotation=False,scale=True);o.rotation_euler.x=ang
 if r:
  mod=o.modifiers.new('Fillet','BEVEL');mod.width=r;mod.segments=seg;mod.harden_normals=True;o.modifiers.new('Normals','WEIGHTED_NORMAL')
 return finish(o,n,m,rot)
def radial(n,m,x,a,r,size,bevel,z=None,rot=False):return box(n,m,(x,-r*sin(a),(Z if z is None else z)+r*cos(a)),size,0 if rot or n=='Spine' else bevel,a,rot,1)

def panel(name,mat,x,thick,pts,r=.005):
 # Counterclockwise outline in the YZ plane; bevel both face and return.
 if sum(y*v-z*u for (y,z),(u,v) in zip(pts,pts[1:]+pts[:1]))<0:pts=pts[::-1]
 n=len(pts);v=[(x+q*thick/2,y,z) for q in (-1,1) for y,z in pts]
 f=[tuple(reversed(range(n))),tuple(range(n,2*n))]+[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)]
 mesh=b.data.meshes.new(name);mesh.from_pydata(v,[],f);mesh.update()
 o=b.data.objects.new(name,mesh);s.collection.objects.link(o)
 mod=o.modifiers.new('Edges','BEVEL');mod.width=min(r,thick*.44);mod.segments=2;mod.harden_normals=True;o.modifiers.new('Normal','WEIGHTED_NORMAL');finish(o,name,mat)

def shell(k):
 x=.060*k;bottom=.172;W=L/2
 box('Hinge','Rim',(k*.061,0,.142),(.029,.095,.073),.014)
 box('Plate','Alloy',(k*.119,0,.115),(.112,.209,.015),.007)
 box('Insert','Rim',(k*.124,0,.122),(.089,.188,.005),.002)
 for i in range(-5,6):box('Grip','Grip',(k*.124,i*.015,.125),(.075-.001*i*i,.008,.004),.0019,seg=1)
 if key=='v8s':
  midH=.255
  for n,m,rad,x0,x1,inner in [('Mask','Rim',.207,.033,.059,.001),('Neon','Light',.174,.059,.061,.17),('Inner','Grip',.169,.059,.063,.001)]:
   ring(n,m,[(k*a,z) for a,z in [(x0,inner),(x1,inner),(x1,rad-.006),(x1-.002,rad),(x0,rad)][::k]],midH)
  for i in range(9):radial('Tick',C if i<7 else 'Pad',k*.064,.09*(i-4),.15,(.003,.009,.004),.001,midH)
  box('Rest','Grip',(k*.067,0,.317),(.023,.166,.106),.011);return
 if key=='falko':
  # Compact beak with a narrow wing and short travel, light outer shell.
  P=[(-.153,.278),(-.086,.164),(.067,.164),(.149,.238),(.153,.337),(.110,.409),(-.044,.431),(-.130,.393)]
  panel('Pod','Ice',x,.048,P,.015)
  panel('Recess','Grip',k*.084,.012,[(-.134,.275),(-.069,.18),(.05,.18),(.136,.257),(.11,.324),(-.045,.381)],.008)
  panel('Wing',C,k*.091,.012,[(-.124,.273),(-.054,.195),(.096,.262),(.122,.303),(-.029,.251)],.006)
  for i in range(4):box('Feather','Alloy',(.093*k,-.078+.024*i,.31+i*.009),(.012,.012,.038),.003,-.45)
  box('Cuff','Grip',(.094*k,.002,.378),(.029,.151,.072),.014,-.085)
  for end in (-1,1):
   box('Brace','Rim',(.094*k,end*.097,.343),(.027,.036,.106),.011,-end*.3)
   box('Bushing',C,(.109*k,end*.095,.352),(.006,.022,.035),.002,-end*.3)
  return
 if key=='t4x':
  # Exposed central shock, contrasting X-shaped cage and squared bump stops.
  panel('Case','Grip',x,.051,[(-.177,.22),(-.124,.168),(.12,.168),(.175,.244),(.172,.489),(-.172,.489)],.015)
  for end in (-1,1):
   box('Pack','Rim',(k*.084,end*.092,.345),(.019,.121,.289),.009)
   box('Bar',C,(k*.096,end*.153,.345),(.013,.023,.278),.006)
   for ss in (-1,1):box('Truss',C,(k*.095,end*.082,.345+ss*.073),(.015,.021,.178),.006,ss*end*.75)
   box('Pad','Grip',(k*.102,end*.094,.443),(.025,.083,.093),.012,.29*end)
  box('Strut','Alloy',(k*.085,0,.343),(.022,.038,.291),.01)
  for i in range(10):box('Coil','Ice',(k*.097,0,.288+i*.014),(.015,.051,.007),.002,.08,seg=2)
  for zz in (.256,.451):box('Bell',C,(k*.097,0,zz),(.02,.049,.048),.008)
  return
 if key=='xr30':
  # Long, low twin panniers under a raised bridge with layered cooling fins.
  panel('Keel','Rim',x,.049,[(-.232,.244),(-.169,.167),(.146,.167),(.232,.228),(.227,.416),(.166,.587),(-.178,.587),(-.222,.413)],.018)
  for end in (-1,1):
   box('Pack',C,(k*.086,end*.102,.295),(.024,.187,.209),.011)
   box('Cap','Grip',(k*.098,end*.102,.295),(.009,.17,.182),.004)
   for i in range(5):box('Cooling','Pad',(k*.103,end*.102,.25+i*.022),(.006,.13,.009),.003,end*.136,seg=2)
   box('Bullbar','Alloy',(k*.09,end*.201,.362),(.022,.026,.325),.01,.14*end)
   box('Knee','Grip',(k*.093,end*.114,.502),(.041,.107,.166),.019,.18*end)
   box('Beacon',C,(k*.114,end*.122,.518),(.006,.014,.101),.003,.18*end)
  panel('Slash','Ice',k*.096,.012,[(-.181,.399),(.19,.406),(.183,.445),(.016,.416),(-.149,.418)])
  for i in range(3):box('Gauge','Light',(k*.088,0,.472+.025*i),(.012,.072-i*.015,.01),.003)
  return
 if key=='v9':
  P=[(-W,.258),(-.082,.159),(.084,.159),(W,.247),(W-.012,H-.092),(.097,H-.021),(-.084,H-.021),(-W,H-.071)]
 elif key=='aero':
  P=[(-.132,.21),(-.082,.16),(.055,.16),(.143,.283),(.123,H-.055),(.091,H-.02),(-.09,H-.02),(-.116,H-.07)]
 elif key=='p6':
  P=[(-W,.25),(-.12,.154),(.102,.154),(W-.05,.22),(W,H-.127),(.1,H-.022),(-W+.06,H-.022),(-W,H-.113)]
 else:
  P=[(-W+.036,bottom),(.097,bottom),(W,.235),(W-.009,H-.053),(.10,H-.018),(-.112,H-.018),(-W,H-.071),(-W,.253)]
 panel('Enclosure','Ice' if key in ['v9','s16'] else 'Rim',x,.048,P,.014)
 Q=[(y*.92,.29+(z-.29)*.93) for y,z in P];panel('Sidewall','Grip',.084*k,.009,Q)
 if key in ['aero','s22','f18','v13','p6']:
  for end in (-1,1):
   # Twin exposed uprights / coil stacks.
   mid=(H+.208)/2;ly=end*(W-.021);ht=H-.26
   box('Rail','Alloy',(.087*k,ly,mid),(.018,.021,ht),.006)
   box('Sleeve',C if end==1 else 'Rim',(.088*k,ly,mid-.048),(.024,.031,ht*.49),.007)
   if key in ['s22','f18','aero']:
    for i in range(8):box('Spring',C if end<0 else 'Pad',(.088*k,ly,mid+.019+i*.009),(.024,.029,.005),.001,seg=1)
   for e in (-1,1):box('Clamp','Grip',(.09*k,ly,mid+e*(ht/2-.012)),(.022,.035,.021),.004)
 if key=='v13':
  box('Tower',C,(k*.093,.012,H-.228),(.014,.067,.331),.005)
  for i in range(3):box('Bars','Alloy',(k*.102,.019,.287+i*.023),(.005,.047,.009),.002,.28)
 elif key=='p6':
  panel('Blade','Alloy',k*.092,.009,[(-.16,.22),(.074,.312),(.144,.529),(.103,.481),(.04,.349),(-.156,.267)])
  for i in range(4):box('Gill','Cobalt',(k*.093,-.095+.019*i,.32),(.009,.009,.071),.003,-.46)
 elif key in ['s22','f18']:
  for angle in (slope,-slope):box('Crosslink',C,(k*.092,0,(H+.18)/2),(.013,.029,H-.21),.005,angle)
 elif key=='aero':
  panel('Spar','Ice',.091*k,.009,[(-.101,.2),(-.061,.193),(.104,H-.083),(.079,H-.053)])
 else:
  for i in range(3 if key=='s16' else 1):box('Fin',C,(k*.092,-.088+i*.03,.298),(.009,.018,.193),.004,slope*1.6)
  box('Bumper',C,(k*.091,.104,.320),(.018,.025,.17),.007,.06)
 # Adjustable split power pads leave a narrow shin channel.
 zc=H-.135;d=.105 if key not in ('aero','v9') else .09
 for e in (-1,1):
  def padshape(t):return [(e*(d+(y-d)*t),zc+z*t) for y,z in [(d-.045,.07),(d+.016,.085),(d+.039,.061),(d+.022,-.076),(d-.016,-.053),(d-.013,-.009)]]
  panel('Piping',C if key!='p6' else 'Cobalt',.093*k,.019,padshape(1))
  panel('Kick','Grip',.102*k,.021,padshape(.88))
  for j in range(3):box('Ribs','Rim',(.113*k,d*e,zc+.018+j*.011),(.005,.038,.004),.001,.16*e,seg=1)
 for i in range(4):box('Charge','Light' if i<3 else 'Pad',(.092*k,-.045+i*.02,H-.064),(.006,.013,.005),.001,seg=1)

def fleet():
 for key_ in styles:
  global key,Z,H,L,C,slope
  if '--new-only' in sys.argv and key_ not in ('falko','t4x','xr30'):continue
  key=key_;Z,H,L,C,slope=styles[key];setup()
  width=.030 if key in ('v8s','v9') else .036
  ring('Casing','Grip',[(width*cos(i*tau/16),Z-.039+.035*sin(i*tau/16)) for i in range(16)],rot=True)
  ring('Rim','Alloy',[(-.028,Z-.067),(.028,Z-.067),(.028,Z-.051),(-.028,Z-.051)],rot=True)
  ring('Hub','Rim',[(.026,.0008),(.026,Z-.064),(-.026,Z-.064),(-.026,.0008)],rot=True)
  for i in range(52):
   for k in (-1,1):
    o=radial('Chevron','Grip',k*.013,tau*i/52,Z-.005,(.029,.014,.009),0,rot=True)
    o.rotation_mode='QUATERNION';o.rotation_quaternion=mu.Quaternion((1,0,0),tau*i/52)@mu.Quaternion((0,0,1),k*.4)
  for k in [-1,1]:shell(k)
  for i in range(-16,17):radial('Guard','Grip',0,i*.101,Z+.009,(.073,.033,.012),0)
  d=min(.195,L/2-.013)
  if key=='v8s':
   box('Bridge','Rim',(0,0,.446),(.098,.137,.035),.014)
   for e in (-1,1):box('Light','Light' if e>0 else 'Stop',(0,.203*e,.283),(.052,.026,.037),.01)
  else:
   box('Deck','Rim',(0,0,H-.035),(.149,L-.059,.057),.021)
   box('Saddle','Grip',(0,-.013,H-.005),(.128,L-.135,.028),.012)
   for e in (-1,1):
    box('Crash bar',C,(0,e*d,H-.016),(.163,.029,.023),.008)
    box('Lamp pod','Grip',(0,e*(d+.009),H-.076),(.128,.058,.068),.012)
    for k in (-1,1):box('Beam','Light' if e>0 else 'Stop',(.027*k,e*(d+.04),H-.071),(.045,.009,.016 if key!='s22' else .032),.004)
    for j in range(3):box('Louvre','Pad',(0,e*(d+.04),H-.095-j*.006),(.068,.005,.003),.001,seg=1)
   if key=='falko':
    for k in (-1,1):box('Post','Alloy',(0,k*.068,H+.016),(.04,.023,.059),.009)
    box('Handle','Grip',(0,0,H+.051),(.059,.16,.026),.011)
   if key=='t4x':
    box('Skid','Stop',(0,-.196,.373),(.091,.027,.221),.01,.12)
    for j in range(4):box('Shock','Alloy',(0,-.216,.366+j*.016),(.07,.024,.009),.003)
   if key=='xr30':
    box('Seat','Grip',(0,-.027,H+.017),(.142,.286,.054),.023,-.05)
    box('Visor','Ice',(0,.206,H-.031),(.184,.072,.022),.009,-.15)
    box('Tailbar','Stop',(0,-.239,H-.058),(.124,.014,.013),.004)
   if key in ('s22','f18','p6','xr30'):
    box('Tail','Rim',(0,-Z-.005,Z+.039),(.072,.044,.18),.011,.26)
    box('Signal','Stop',(0,-Z-.031,Z+.056),(.061,.009,.044),.003,.26)
  b.ops.object.select_all(action='SELECT')
  name='v3_mr_'+key
  b.ops.wm.obj_export(filepath=str(out/(name+'.obj')),forward_axis='Y',up_axis='Z',export_triangulated_mesh=True,export_selected_objects=True)
  if '--render' in sys.argv:
   s.render.threads_mode='FIXED';s.render.threads=3;s.render.film_transparent=True
   s.render.engine='CYCLES';s.cycles.samples=6;s.cycles.use_denoising=True;s.render.resolution_x=530;s.render.resolution_y=550;s.render.resolution_percentage=100
   s.world=b.data.worlds.new('Studio');s.world.color=(.29,.34,.45)
   def aim(o):o.rotation_euler=(mu.Vector((0,0,H*.5))-o.location).to_track_quat('-Z','Y').to_euler()
   for pos,power,size in [((1,.4,1),24,.8),((-.5,-.4,.7),39,.5),((-.4,1,.45),14,.6)]:
    b.ops.object.light_add(type='AREA',location=pos);o=b.context.object;o.data.energy=power;o.data.size=size;aim(o)
   b.ops.object.camera_add(location=(1.34,.83,.68));s.camera=b.context.object;s.camera.data.type='ORTHO';s.camera.data.ortho_scale=.806;aim(s.camera);s.render.filepath=str(out/(key+'.png'));b.ops.render.render(write_still=True)
fleet()