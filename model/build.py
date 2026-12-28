import bpy as b, mathutils as mu, os
from math import *
b.ops.wm.read_factory_settings(use_empty=True)
s=b.context.scene
D=os.path.dirname(os.path.abspath(__file__))+'/'
M={}
for n,col,metal,r in [('Ice',(.86,.91,.98),.16,.22),('Pad',(.38,.45,.56),.05,.44),('Rim',(.105,.13,.18),.86,.24),('Grip',(.012,.017,.024),0,.62),('Alloy',(.45,.52,.62),.79,.31),('Cobalt',(.015,.19,.68),.48,.24),('Light',(.19,.8,1),.2,.19),('Stop',(.96,.025,.02),.2,.23)]:
 m=b.data.materials.new(n);m.use_nodes=True;m.diffuse_color=(*col,1);p=m.node_tree.nodes['Principled BSDF'];p.inputs['Base Color'].default_value=m.diffuse_color;p.inputs['Metallic'].default_value=metal;p.inputs['Roughness'].default_value=r;M[n]=m
Z=.207
b.ops.object.empty_add(location=(0,0,Z));wheel=b.context.object;wheel.name='Rotor_X';wheel.empty_display_size=.035
def finish(o,n,m,rot=False):
 o.name=n;o.data.materials.append(M[m]);o.select_set(False)
 if rot:o.parent=wheel;o.location.z-=Z
 return o
def ring(n,m,profile,z=Z,rot=False):
 N=64;v=[];f=[]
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
def radial(n,m,x,a,r,size,bevel,z=Z,rot=False):return box(n,m,(x,-r*sin(a),z+r*cos(a)),size,0 if rot or n=='Spine' else bevel,a,rot,1)
ring('Slick','Grip',[(.031*cos(i*tau/16),.175+.030*sin(i*tau/16)) for i in range(16)],rot=True)
for i in range(64):
 for k in [-1,1]:
  ob=radial('Tread','Grip',k*.011,tau*i/64,.201,(.023,.013,.008),.0015,rot=True);ob.rotation_mode='QUATERNION';ob.rotation_quaternion=mu.Quaternion((1,0,0),tau*i/64) @ mu.Quaternion((0,1,0),k*.31) @ mu.Quaternion((0,0,1),k*.32)
ring('Hub','Rim',[(0,.001),(.028,.001),(.028,.17),(-.028,.17),(-.028,.001)],rot=True)
H=.259
for k in [-1,1]:
 def side(n,m,P):ring(n,m,[(k*x,r) for x,r in P[::k]],H)
 side('Pearl','Ice',[(.033,.001),(.056,.001),(.056,.13),(.055,.175),(.052,.197),(.046,.207),(.038,.211),(.033,.21)])
 side('Orbit','Rim',[(.053,.168),(.057,.169),(.059,.171),(.059,.183),(.057,.186),(.053,.186)])
 side('Edge','Alloy',[(.057,.17),(.0595,.17),(.0595,.1715),(.057,.1715)])
 for i in range(5):radial('Charge','Light' if i<4 else 'Pad',k*.059,i*.081-.162,.178,(.003,.011,.003),.001,H)
 # arched shin cushion, scaled contour layers
 P=[(-.104,-.018),(-.101,-.028),(-.09,-.032),(.09,-.032),(.101,-.028),(.104,-.018)]+[(.104*cos(i*pi/28),.042+.106*sin(i*pi/28)) for i in range(29)]
 v=[];f=[];N=len(P)
 for x,t in [(.053,.98),(.059,1),(.073,.965),(.081,.89),(.084,.78),(.085,.45)]:
  v.extend([(k*x,y*t,H+.05+(z-.05)*t) for y,z in P])
 for j in range(5):
  for i in range(N):
   a=j*N+i;c=j*N+(i+1)%N;f.append((a,c,c+N,a+N)[::k])
 f.append(tuple(range(5*N,6*N))[::k]);mesh=b.data.meshes.new('Pad');mesh.from_pydata(v,[],f);o=b.data.objects.new('Pad',mesh);s.collection.objects.link(o);finish(o,'Calf','Pad')
 for p in mesh.polygons:p.use_smooth=True
 box('Hinge','Rim',(k*.061,0,.142),(.029,.095,.073),.014)
 box('Plate','Alloy',(k*.119,0,.115),(.112,.209,.015),.007)
 box('Insert','Rim',(k*.124,0,.122),(.089,.188,.005),.002)
 for i in range(-5,6):box('Grip','Grip',(k*.124,i*.015,.125),(.075-.001*i*i,.008,.004),.0019,seg=2)
 for y in [-.097,.097]:box('Pin','Rim',(k*.162,y,.123),(.006,.006,.002),.0009)
# centre fender only over top arc
for i in range(-15,16):radial('Spine','Rim',0,i*.104,.206,(.068,.023,.013),.001,H)
radial('Latch','Cobalt',0,-.63,.216,(.055,.064,.013),.005,H)
radial('Headlamp','Light',0,-.73,.224,(.042,.009,.006),.002,H)
radial('Tail','Stop',0,1.19,.214,(.045,.026,.008),.003,H)
for i in range(6):radial('Vent','Grip',0,.1+i*.047,.213,(.043,.005,.003),.001,H)
b.ops.object.select_all(action='SELECT');b.ops.wm.obj_export(filepath=D+'mr01.obj',forward_axis='Y',up_axis='Z',export_triangulated_mesh=True,export_selected_objects=True)
b.ops.wm.save_as_mainfile(filepath=D+'MR01.blend')
s.render.engine='CYCLES';s.cycles.samples=3;s.cycles.use_denoising=True;s.render.resolution_x=760;s.render.resolution_y=810;s.render.resolution_percentage=100
s.world=b.data.worlds.new('Studio');s.world.color=(.32,.37,.49)
b.ops.mesh.primitive_plane_add(size=200);finish(b.context.object,'Ground','Rim')
def aim(o):o.rotation_euler=(mu.Vector((0,0,.231))-o.location).to_track_quat('-Z','Y').to_euler()
for pos,pow,size in [((1,.4,1),23,.8),((-.5,-.4,.7),36,.5),((-.4,1,.45),12,.6)]:
 b.ops.object.light_add(type='AREA',location=pos);o=b.context.object;o.data.energy=pow;o.data.size=size;aim(o)
b.ops.object.camera_add(location=(.87,1.14,.65));s.camera=b.context.object;s.camera.data.type='ORTHO';s.camera.data.ortho_scale=.61;aim(s.camera);s.render.filepath=D+'MR01.png';b.ops.render.render(write_still=True)
