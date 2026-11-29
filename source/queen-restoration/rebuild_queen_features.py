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
 if z<.34 and k.startswith(('Leather','LivingLeather')):remove.append(v.index)
 elif weight(v,['hand_l','hand_r'])>.99 and k.startswith(('LivingLeather','LivingWarsteel')):remove.append(v.index)
 elif weight(v,['hand_l'])>.99 and k.startswith(('Gold','Wood')):remove.append(v.index)
bm=bmesh.new();bm.from_mesh(mesh.data);bm.verts.ensure_lookup_table();bmesh.ops.delete(bm,geom=[bm.verts[i] for i in remove],context='VERTS');bm.to_mesh(mesh.data);bm.free()
s.parts=[];s.active_role='rani';s.materials={k:s.mat(n,c,m) for k,n,c,m in [('skin','LivingSkin',(.65,.48,.37),0),('sclera','LivingSclera',(.7,.68,.60),0),('iris','LivingIris',(.14,.08,.04),0),('eye','LivingEye',(.008,.006,.004),0),('hair','LivingHair',(.025,.017,.012),0),('leather','LivingLeather',(.15,.07,.03),0),('gold','AntiqueGold',(.65,.43,.14),.7),('wood','LivingWood',(.24,.10,.04),0)]}
def bell(x,c,w):return math.exp(-((x-c)/w)**2)
# Add cloth cross-sections so the existing bodice can curve instead of staying a box.
bodice={v.index for v in mesh.data.vertices if .685<v.co.z<1.0 and weight(v,['body'])>.95}
bm=bmesh.new();bm.from_mesh(mesh.data);bm.verts.ensure_lookup_table()
edges=[e for e in bm.edges if all(v.index in bodice for v in e.verts) and any(mesh.data.materials[f.material_index].name.startswith('LivingCloth') for f in e.link_faces)]
bmesh.ops.subdivide_edges(bm,edges=edges,cuts=3,use_grid_fill=True)
bm.to_mesh(mesh.data);bm.free()
names={i:mesh.data.materials[f.material_index].name for f in mesh.data.polygons for i in f.vertices}
# Preserve every vertex of the established sculpted head, eyes, hair and crown.
head_before=[tuple(v.co) for v in mesh.data.vertices if weight(v,['head'])>.9]
for v in mesh.data.vertices:
 x,y,z=v.co;kind=names.get(v.index,'')
 if weight(v,['head'])>.1:continue
 # Tailor the existing continuous coat together with its sash, belt and jewellery.
 torso=weight(v,['body','skirt_l','skirt_r'])
 if torso>.5 and .42<z<1.01 and abs(x)<.205:
  waist=bell(z,.73,.075);hips=bell(z,.60,.075)
  v.co.x*=1-.16*waist+.09*hips-.045*bell(z,.94,.055)
  v.co.y*=1-.10*waist+.035*hips
  front=max(0,min(1,(-y-.012)/.045))
  chest=(bell(x,-.062,.047)+bell(x,.062,.047))*bell(z,.875,.055)
  v.co.y-=.030*chest*front
 # Keep the diagonal sash and its stitched borders above the tailored bodice.
 if kind in ['LivingLinen.002','AntiqueGold.003'] and .68<z<.99 and abs(x)<.21:
  v.co.y-=.014*bell(z,.865,.105)
 # Reduce the broad soldier-like shoulder plates around their existing attachments.
 if .89<z<1.08 and abs(x)>.15 and weight(v,['body'])>.5 and weight(v,['arm','weapon'])>.15:
  name='arm' if x<0 else 'weapon';bone=arm.data.bones[name]
  centre=bone.head_local+(bone.tail_local-bone.head_local)*.12
  v.co=centre+(v.co-centre)*.76
 # Slim the sleeves without moving wrists, hands or equipment.
 for name in ['arm','weapon','forearm_l','forearm_r']:
  if weight(v,[name])<.8:continue
  bone=arm.data.bones[name];axis=bone.tail_local-bone.head_local
  t=max(0,min(1,(v.co-bone.head_local).dot(axis)/axis.length_squared))
  centre=bone.head_local+axis*t;v.co=centre+(v.co-centre)*.88
  break
assert head_before==[tuple(v.co) for v in mesh.data.vertices if weight(v,['head'])>.9]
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
(ROOT/'builds/queen-rework/report.json').write_text(json.dumps({'wrist_error':max(errors),'clips':list(generated),'vertices':len(mesh.data.vertices),'sculpted_head_preserved':True},indent=2))
print('QUEEN_REWORK_VERIFIED',len(mesh.data.vertices),max(errors))
