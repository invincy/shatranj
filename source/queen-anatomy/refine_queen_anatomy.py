"""Refine the existing queen, preserving bow, arrow and animation rig."""
import bpy,math,json
from pathlib import Path
from mathutils import Vector
ROOT=Path.cwd()
bpy.ops.wm.open_mainfile(filepath=str(ROOT/'blender/rani_polished.blend'))
arm=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE')
mesh=max((o for o in bpy.context.scene.objects if o.type=='MESH'),key=lambda o:len(o.data.vertices))
bones=[(b.name,tuple(b.head_local),tuple(b.tail_local)) for b in arm.data.bones]
clips=[t.name for t in arm.animation_data.nla_tracks]
data=mesh.data;original=[v.co.copy() for v in data.vertices]
materials={i:data.materials[p.material_index].name for p in data.polygons for i in p.vertices}
groups={g.index:g.name for g in mesh.vertex_groups}
def bell(x,c,w):return math.exp(-((x-c)/w)**2)
def weight(v,names):return sum(g.weight for g in v.groups if groups[g.group] in names)
for v in data.vertices:
 x,y,z=original[v.index];kind=materials.get(v.index,'')
 if weight(v,['head'])>.8:
  if kind.startswith('LivingSkin') and z>1.025:
   v.co.x*=1+.035*bell(z,1.135,.028)-.025*bell(z,1.075,.022)
   if y<-.04:
    v.co.y+=.005*bell(x,0,.023)*bell(z,1.145,.026)
    v.co.y-=.002*(bell(x,.049,.023)+bell(x,-.049,.023))*bell(z,1.135,.025)
  if kind.startswith(('LivingSclera','LivingIris','LivingEye')):v.co.y+=.003
 # Tailoring moves belt, jewellery and sash with the torso, rather than leaving
 # ornaments floating over a narrowed body.
 if weight(v,['body'])>.8 and .61<z<1.01:
  v.co.x*=1-.09*bell(z,.72,.105)
  v.co.y*=1-.055*bell(z,.72,.10)
 # A gentle gathered drape, strongest near the hem; no change to leg joints.
 if kind.startswith(('LivingCloth','LivingLinen','AntiqueGold','Gold')) and .41<z<.64 and abs(x)<.24 and weight(v,['hand_l','hand_r','forearm_l','forearm_r'])<.1:
  fall=max(0,min(1,(.64-z)/.23));angle=math.atan2(y,x)
  fold=.006*fall*math.sin(angle*7+.6)+.002*fall*math.sin(angle*11)
  v.co.x+=math.cos(angle)*fold;v.co.y+=math.sin(angle)*fold
 # Shoulder lames blend between the torso and upper-arm bones.
 if kind.startswith(('AntiqueGold','Gold','LivingWarsteel')) and .89<z<1.08 and abs(x)>.15 and weight(v,['body'])>.5 and weight(v,['arm','weapon'])>.15:
  name='arm' if x<0 else 'weapon';b=arm.data.bones[name]
  centre=b.head_local+(b.tail_local-b.head_local)*.12
  v.co=centre+(v.co-centre)*.82
 # Reduce stacked shoulder armour and sleeve bulk about the actual bone axis.
 if kind.startswith(('AntiqueGold','Gold','LivingWarsteel','LivingLinen')):
  for name in ['arm','weapon','forearm_l','forearm_r']:
   if weight(v,[name])<.8:continue
   b=arm.data.bones[name];a=b.head_local;axis=b.tail_local-a
   t=max(0,min(1,(v.co-a).dot(axis)/axis.length_squared))
   centre=a+axis*t
   v.co=centre+(v.co-centre)*(.85 if name in ['arm','weapon'] else .91)
   break
 # Refine the glove silhouette only; preserve bow and arrow mounting geometry.
 if kind.startswith(('LivingLeather','Leather','Dark')) and weight(v,['hand_l','hand_r'])>.8:
  name='hand_l' if weight(v,['hand_l'])>.5 else 'hand_r'
  if name in arm.data.bones:
   centre=arm.data.bones[name].head_local;v.co=centre+(v.co-centre)*.92
 # Reduce footwear depth without changing the sole plane.
 if kind.startswith(('Leather','LivingLeather')) and z<.34:
  if y<-.03:v.co.y=-.03+(y+.03)*.88
# Subtle anatomical colour rather than a single flat skin tint.
paint=data.color_attributes.get('SkinPaint')
assert paint
for poly in data.polygons:
 kind=data.materials[poly.material_index].name
 if not kind.startswith('LivingSkin'):continue
 poly.use_smooth=True
 for li in poly.loop_indices:
  v=data.vertices[data.loops[li].vertex_index];x,y,z=v.co
  front=max(0,min(1,(-y-.025)/.055));cheek=(bell(x,.045,.024)+bell(x,-.045,.024))*bell(z,1.132,.024)*front
  lips=bell(x,0,.027)*bell(z,1.101,.006)*front
  sockets=(bell(x,.04,.018)+bell(x,-.04,.018))*bell(z,1.17,.012)*front
  color=(1-.12*lips-.04*sockets,1-.075*cheek-.23*lips-.04*sockets,1-.065*cheek-.19*lips-.025*sockets,.52-.12*bell(x,0,.026)*bell(z,1.15,.035))
  paint.data[v.index if paint.domain=='POINT' else li].color=color
for poly in data.polygons:
 if data.materials[poly.material_index].name.startswith(('LivingCloth','LivingLinen','LivingSkin','Leather','LivingLeather')):poly.use_smooth=True
data.update()
assert bones==[(b.name,tuple(b.head_local),tuple(b.tail_local)) for b in arm.data.bones]
assert clips==[t.name for t in arm.animation_data.nla_tracks]
assert all(abs(sum(g.weight for g in v.groups)-1)<.001 for v in data.vertices)
# The bow itself, string and held arrow are untouched.
protected=[v for v in data.vertices if materials.get(v.index,'').startswith(('Wood','LivingWood'))]
assert all((v.co-original[v.index]).length<.000001 for v in protected)
bpy.ops.object.select_all(action='DESELECT')
for ob in bpy.context.scene.objects:
 if ob.type in ['MESH','ARMATURE']:ob.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(ROOT/'game/assets/rani.glb'),use_selection=True,export_format='GLB',export_tangents=True,export_animations=True,export_animation_mode='NLA_TRACKS',export_force_sampling=True,export_skins=True,export_vertex_color='NAME',export_vertex_color_name='SkinPaint')
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'blender/rani_anatomy.blend'))
(ROOT/'builds/queen-anatomy/report.json').write_text(json.dumps({'vertices':len(data.vertices),'bones_unchanged':True,'clips':clips,'weights_normalized':True},indent=2))
print('QUEEN_ANATOMY_VERIFIED',len(data.vertices),clips)
