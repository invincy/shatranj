import bpy,bmesh,math,sys,json
from pathlib import Path
from mathutils import Vector,Matrix,Quaternion
ROOT=Path.cwd();sys.path.insert(0,str(ROOT/'blender'))
import create_stone_study as s,pyada_refinement as p
from animate_royal_arms import solve,mixkeys
bpy.ops.wm.open_mainfile(filepath=str(ROOT/'blender/rani_anatomy.blend'))
arm=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE');mesh=max((o for o in bpy.context.scene.objects if o.type=='MESH'),key=lambda o:len(o.data.vertices))
tracks={t.name:(t.strips[0].action,t.strips[0].action_slot) for t in arm.animation_data.nla_tracks}
for t in arm.animation_data.nla_tracks:t.mute=True
arm.animation_data.action=None
for pb in arm.pose.bones:pb.matrix_basis=Matrix.Identity(4)
names={i:mesh.data.materials[f.material_index].name for f in mesh.data.polygons for i in f.vertices}
def weight(v,n):return sum(g.weight for g in v.groups if mesh.vertex_groups[g.group].name in n)
remove=[]
for v in mesh.data.vertices:
 k=names.get(v.index,'');x,y,z=v.co
 if weight(v,['head'])>.9 and z>1.025 and k.startswith(('LivingSkin','LivingSclera','LivingIris','LivingEye')):remove.append(v.index)
 elif weight(v,['head'])>.9 and k.startswith('LivingHair') and abs(x)<.065 and y<-.045 and z<1.21:remove.append(v.index)
 elif z<.34 and k.startswith(('Leather','LivingLeather')):remove.append(v.index)
 elif weight(v,['hand_l','hand_r'])>.99 and k.startswith(('LivingLeather','LivingWarsteel')):remove.append(v.index)
 elif weight(v,['hand_l'])>.99 and k.startswith(('Gold','Wood')):remove.append(v.index)
 elif weight(v,['head'])>.9 and k.startswith('LivingHair'):
  v.co.x*=.94
bm=bmesh.new();bm.from_mesh(mesh.data);bm.verts.ensure_lookup_table();bmesh.ops.delete(bm,geom=[bm.verts[i] for i in remove],context='VERTS');bm.to_mesh(mesh.data);bm.free()
s.parts=[];s.active_role='rani';s.materials={k:s.mat(n,c,m) for k,n,c,m in [('skin','LivingSkin',(.65,.48,.37),0),('sclera','LivingSclera',(.7,.68,.60),0),('iris','LivingIris',(.14,.08,.04),0),('eye','LivingEye',(.008,.006,.004),0),('hair','LivingHair',(.025,.017,.012),0),('leather','LivingLeather',(.15,.07,.03),0),('gold','AntiqueGold',(.65,.43,.14),.7),('wood','LivingWood',(.24,.10,.04),0)]}
def bell(x,c,w):return math.exp(-((x-c)/w)**2)
profile=[(1.022,.022,.027,-.004),(1.045,.025,.029,-.007),(1.060,.039,.039,-.011),(1.080,.060,.051,-.012),(1.105,.068,.060,-.009),(1.135,.080,.066,-.004),(1.165,.081,.066,-.002),(1.195,.078,.068,0),(1.225,.071,.065,.001),(1.25,.052,.050,.005),(1.27,.005,.008,.008)]
def shape(z):
 for i in range(len(profile)-1):
  b,c=profile[i:i+2]
  if b[0]<=z<=c[0]:
   a=profile[max(0,i-1)];d=profile[min(len(profile)-1,i+2)];t=(z-b[0])/(c[0]-b[0]);out=[]
   for k in range(1,4):
    m0=(c[k]-a[k])/(c[0]-a[0])*(c[0]-b[0]);m1=(d[k]-b[k])/(d[0]-b[0])*(c[0]-b[0])
    out.append((2*t**3-3*t*t+1)*b[k]+(t**3-2*t*t+t)*m0+(-2*t**3+3*t*t)*c[k]+(t**3-t*t)*m1)
   return out
 return profile[-1][1:]
def relief(x,z):
 # One continuous face: rounded cheek planes, shallow sockets and integrated nose/lips.
 nose=.012*bell(x,0,.015)*bell(z,1.161,.026)+.012*bell(x,0,.014)*bell(z,1.143,.009)
 nose+=.006*(bell(x,.013,.006)+bell(x,-.013,.006))*bell(z,1.139,.006)
 lips=.004*(bell(x,.007,.009)+bell(x,-.007,.009))*bell(z,1.115,.0035)+.005*bell(x,0,.024)*bell(z,1.108,.003)
 lips-=.0015*bell(x,0,.026)*bell(z,1.112,.0014)
 cheeks=.007*(bell(x,.050,.023)+bell(x,-.050,.023))*bell(z,1.143,.022)
 sockets=.008*(bell(x,.034,.019)+bell(x,-.034,.019))*bell(z,1.177,.011)
 brow=.002*(bell(x,.034,.023)+bell(x,-.034,.023))*bell(z,1.19,.007)
 return nose+lips+cheeks-sockets+brow
def surface_y(x,z):
 w,d,c=shape(z)
 front=math.sqrt(max(0,1-(x/w)**2))
 return c-d*front-relief(x,z)*front**4
verts=[];faces=[];rings=161;segments=128
for j in range(rings):
 z=1.022+(1.27-1.022)*j/(rings-1);w,d,c=shape(z)
 for i in range(segments):
  t=math.tau*i/segments;x=w*math.sin(t);front=max(0,math.cos(t))
  verts.append((x,c-d*math.cos(t)-relief(x,z)*front**4,z))
for j in range(rings-1):
 for i in range(segments):
  a=j*segments+i;b=j*segments+(i+1)%segments
  faces.append((a,b,b+segments,a+segments))
face=p.mesh_part(vars(s),'Queen continuous sculpted face',verts,faces,'skin','head')
bm=bmesh.new();bm.from_mesh(face.data);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(face.data);bm.free()
for sign in [-1,1]:
 s.ell('Queen ear',(sign*.078,.003,1.15),(.009,.015,.024),'skin','head',20)
 x=sign*.033;z=1.177;ey=surface_y(x,z)-.001
 s.ell('Queen almond sclera',(x,ey,z),(.015,.005,.0055),'sclera','head',32)
 s.ell('Queen brown iris',(x,ey-.0056,z),(.0042,.0007,.0042),'iris','head',24)
 s.ell('Queen pupil',(x,ey-.0062,z),(.0018,.0004,.0027),'eye','head',20)
 for upper in [True,False]:
  pts=[]
  for i in range(25):
   t=i/24;xx=x-.015+.030*t;zz=z+(.0052 if upper else -.004)*math.sin(t*math.pi)
   yy=ey-.0035*math.sin(t*math.pi)
   pts.append((xx,yy,zz))
  s.tube('Queen eyelid',pts,[.0013 if upper else .0009]*25,'skin','head',sides=8)
  if upper:s.tube('Queen upper lash',[(xx,yy-.0008,zz-.0004) for xx,yy,zz in pts],[.00035]*25,'hair','head',sides=5)
 pts=[]
 for i in range(25):
  t=i/24;xx=x-.017+.034*t;zz=1.19+.0035*math.sin(t*math.pi)
  pts.append((xx,surface_y(xx,zz)-.001,zz))
 s.tube('Queen natural brow',pts,[.00035+.0009*math.sin(math.pi*i/24)**.6 for i in range(25)],'hair','head',sides=8)
 # Tiny recessed nostril shadows, rather than separate bulbous nose parts.
 s.ell('Queen nostril',(sign*.009,surface_y(sign*.009,1.138)-.0003,1.138),(.0026,.0006,.0013),'leather','head',16)
pts=[]
for i in range(33):
 t=i/32;x=-.024+.048*t;z=1.112+.0008*math.cos(x/.024*math.pi)
 pts.append((x,surface_y(x,z)-.0004,z))
s.tube('Queen lip seam',pts,[.00015+.0003*math.sin(math.pi*i/32) for i in range(33)],'leather','head',sides=5)
# Fitted leather slippers: low toe box, narrow heel, ankle opening; flat sole retained.
for sign,side in [(-1,'l'),(1,'r')]:
 cx=sign*.10
 rows=[(.22,cx,-.026,.036,.079),(.226,cx,-.027,.037,.080),(.239,cx,-.025,.036,.077),(.254,cx,-.018,.033,.064),(.272,cx,-.004,.029,.044),(.298,cx,.002,.027,.030)]
 p.loft(vars(s),'Queen fitted leather shoe',rows,'leather','foot_'+side,0,40)
 pts=[(cx+.028*math.cos(i*math.tau/40),.002+.031*math.sin(i*math.tau/40),.296) for i in range(41)]
 s.tube('Queen shoe sewn edge',pts,[.0013]*41,'gold','foot_'+side,sides=5)
# Recurve bow uses the existing hand grip and string endpoints.
pts=[(-.29,.07,.322),(-.29,.045,.39),(-.29,-.025,.49),(-.29,-.072,.62),(-.29,-.08,.742),(-.29,-.072,.86),(-.29,-.025,.98),(-.29,.045,1.075),(-.29,.07,1.142)]
s.tube('Queen slender recurve bow',pts,[.006,.008,.010,.011,.013,.011,.010,.008,.006],'wood','hand_l',sides=12)
s.cylinder('Queen bow grip',(-.29,-.08,.706),(-.29,-.08,.778),.015,'leather','hand_l',vertices=20)
for z in [.322,1.142]:s.ell('Queen bow gold nock',(-.29,.07,z),(.007,.009,.012),'gold','hand_l',16)
# Narrow fingerless archer gloves with individually curled fingers around the grip.
for sign,side in [(-1,'l'),(1,'r')]:
 cx=sign*.29;bone='hand_'+side
 s.ell('Queen fitted glove palm',(cx,-.054,.742),(.025,.014,.030),'leather',bone,24)
 for j in range(4):
  z=.722+j*.011;pts=[]
  for i in range(17):
   t=-.6+3.5*i/16
   pts.append((cx+.020*math.cos(t),-.078-.020*math.sin(t),z))
  s.tube('Queen curled finger',pts,[.0044]*17,'skin',bone,sides=8)
 s.tube('Queen opposed thumb',[(cx+.021,-.052,.762),(cx+.019,-.072,.763),(cx+.008,-.094,.757),(cx-.005,-.098,.751)],[.007,.007,.006,.0045],'skin',bone,sides=10)
# Attach the replacement geometry with the same named bones and vertex paint.
for ob,bone in s.parts:
 transform=ob.matrix_world.copy()
 for v in ob.data.vertices:v.co=transform@v.co
 ob.matrix_world=mesh.matrix_world.copy();ob.vertex_groups.new(name=bone).add(list(range(len(ob.data.vertices))),1,'REPLACE')
 attr=ob.data.color_attributes.new(name='SkinPaint',type='FLOAT_COLOR',domain='POINT')
 for v in ob.data.vertices:
  x,y,z=v.co;front=max(0,min(1,(-y-.025)/.05));cheek=(bell(x,.044,.026)+bell(x,-.044,.026))*bell(z,1.133,.023)*front;lip=bell(x,0,.025)*bell(z,1.111,.006)*front
  attr.data[v.index].color=(1-.12*lip,1-.06*cheek-.48*lip,1-.055*cheek-.40*lip,.58)
bpy.ops.object.select_all(action='DESELECT');mesh.select_set(True)
for ob,_ in s.parts:ob.select_set(True)
bpy.context.view_layer.objects.active=mesh;bpy.ops.object.join()
held=next(o for o in bpy.context.scene.objects if o.name.startswith('RoyalHeldArrow'))
for v in held.data.vertices:
 v.co.x=.29+(v.co.x-.29)*.55;v.co.y=-.08+(v.co.y+.08)*.55;v.co.z=.75+(v.co.z-.75)*.75
# Re-bake arm poses, preserving sampled body, leg and cloth motion.
errors=[];generated={};scene=bpy.context.scene;scene.render.fps=30
for clip,(old,slot) in tracks.items():
 if clip not in ['idle','walk','attack','threat']:
  generated[clip]=old;continue
 poses=[];frames=49 if clip in ['attack','threat'] else 31
 for frame in range(1,frames+1):
  t=(frame-1)/(frames-1)
  for pb in arm.pose.bones:pb.matrix_basis=Matrix.Identity(4)
  arm.animation_data.action=old;arm.animation_data.action_slot=slot
  f=old.frame_range[0]+t*(old.frame_range[1]-old.frame_range[0]);scene.frame_set(int(f),subframe=f-int(f));bpy.context.view_layer.update()
  delta=arm.pose.bones['body'].matrix@arm.data.bones['body'].matrix_local.inverted()
  left=Vector((-.23,-.085,.785));right=Vector((.12,-.105,.78));lr=Quaternion((0,1,0),.28);rr=Quaternion((1,0,0),1.15)
  if clip=='walk':left.y+=.008*math.sin(t*math.tau);right.z+=.005*math.sin(t*math.tau)
  if clip in ['attack','threat']:
   raise_amount=mixkeys([(0,0),(.22,1),(.65,1),(1,0)],t)
   if clip=='threat':raise_amount=math.sin(math.pi*t)**2
   lr=lr.slerp(Quaternion(),raise_amount);rr=rr.slerp(Quaternion((1,0,0),math.pi/2),raise_amount)
   draw=mixkeys([(0,0),(.22,0),(.46,1),(.50,1),(.56,0),(.65,0),(1,0)],t)
   left=left.lerp(Vector((-.045,-.21,1.05))-lr@Vector((0,-.033,-.023)),raise_amount)
   right=right.lerp(Vector((-.045,-.065+.090*draw,1.05))-rr@Vector((0,-.033,-.015)),raise_amount)
  for side,wrist,rot in [('l',left,lr),('r',right,rr)]:
   err=solve(arm,side,wrist,delta,rot);errors.append(err)
   if err>.0001:print('WRIST_DRIFT',clip,frame,side,err,flush=True)
  aiming=clip in ['attack','threat'] and .22<=t<=.56
  centre=right+rr@Vector((0,-.033,-.015)) if aiming else left+lr@Vector((0,.117,-.023))
  m=delta@arm.data.bones['bow_draw'].matrix_local;m.translation=delta@centre;arm.pose.bones['bow_draw'].matrix=m;bpy.context.view_layer.update()
  poses.append({pb.name:pb.matrix_basis.copy() for pb in arm.pose.bones})
 action=bpy.data.actions.new('queen_rework_'+clip);arm.animation_data.action=action
 for frame,pose in enumerate(poses,1):
  for name,m in pose.items():
   pb=arm.pose.bones[name];pb.rotation_mode='QUATERNION';pb.matrix_basis=m
   pb.keyframe_insert('location',frame=frame);pb.keyframe_insert('rotation_quaternion',frame=frame);pb.keyframe_insert('scale',frame=frame)
 generated[clip]=action
arm.animation_data.action=None
for track in list(arm.animation_data.nla_tracks):arm.animation_data.nla_tracks.remove(track)
for clip,action in generated.items():track=arm.animation_data.nla_tracks.new();track.name=clip;track.strips.new(clip,1,action);track.mute=True
for pb in arm.pose.bones:pb.matrix_basis=Matrix.Identity(4)
scene.frame_set(1)
print('WRIST_ERRORS',max(errors),errors[:4],flush=True)
assert max(errors)<.0001
for ob in bpy.context.scene.objects:
 if ob.type=='MESH':assert all(abs(sum(g.weight for g in v.groups)-1)<.001 for v in ob.data.vertices)
bpy.ops.object.select_all(action='DESELECT')
for ob in bpy.context.scene.objects:
 if ob.type in ['MESH','ARMATURE']:ob.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(ROOT/'game/assets/rani.glb'),use_selection=True,export_format='GLB',export_animations=True,export_animation_mode='NLA_TRACKS',export_force_sampling=True,export_skins=True,export_vertex_color='NAME',export_vertex_color_name='SkinPaint')
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'blender/rani_reworked.blend'))
(ROOT/'builds/queen-rework/report.json').write_text(json.dumps({'wrist_error':max(errors),'clips':list(generated),'vertices':len(mesh.data.vertices)},indent=2))
print('QUEEN_REWORK_VERIFIED',len(mesh.data.vertices),max(errors))
