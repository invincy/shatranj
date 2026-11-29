"""Anatomical silhouette refinement of the existing pawn; no rig rebuild."""
import bpy,math,json
from pathlib import Path
ROOT=Path.cwd()
bpy.ops.wm.open_mainfile(filepath=str(ROOT/'blender/pyada_stone_polished.blend'))
mesh=next(o for o in bpy.context.scene.objects if o.type=='MESH')
arm=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE')
data=mesh.data
before_bones=[(b.name,tuple(b.head_local),tuple(b.tail_local)) for b in arm.data.bones]
before_tracks=[t.name for t in arm.animation_data.nla_tracks]
before_vertices=len(data.vertices)
material={i:data.materials[p.material_index].name for p in data.polygons for i in p.vertices}
original=[v.co.copy() for v in data.vertices]
group_names={g.index:g.name for g in mesh.vertex_groups}
def bell(z,c,w):return math.exp(-((z-c)/w)**2)
for v in data.vertices:
 x,y,z=original[v.index];kind=material.get(v.index,'');side=-1 if x<0 else 1
 leg_weight=sum(g.weight for g in v.groups if group_names[g.group].startswith(('leg_','shin_')))
 foot_weight=sum(g.weight for g in v.groups if group_names[g.group].startswith('foot_'))
 # Continuous cloth-wrapped anatomy: full upper thigh, narrower knee, calf belly,
 # tapered ankle. Treat greaves and their straps with the same profile.
 if .34<z<.965 and kind.startswith(('LivingLinen','LivingSteel','LivingLeather','LivingGold','AntiqueGold')) and abs(x)>.025 and leg_weight>.5:
  t=max(0,min(1,(z-.345)/.62));cx=side*(.11-.02*t)
  sx=1+.14*bell(z,.82,.12)-.17*bell(z,.595,.065)+.07*bell(z,.445,.065)-.13*bell(z,.35,.045)
  sy=1+.08*bell(z,.80,.12)-.12*bell(z,.595,.065)+.12*bell(z,.435,.07)-.12*bell(z,.35,.045)
  v.co.x=cx+(x-cx)*sx
  v.co.y=-.008+(y+.008)*sy
  # Patella is a subtle front plane under cotton, not a separate ball.
  if kind.startswith('LivingLinen') and y<-.01:
   v.co.y-=.008*bell(z,.595,.032)*max(0,1-abs(x-cx)/.07)
 if z<.365 and kind.startswith('LivingLeather') and foot_weight>.5:
  cx=side*.11
  v.co.x=cx+(x-cx)*.83
  # Reduce toe-box bulk while preserving the flat sole and heel anchor.
  if y<-.025:v.co.y=-.025+(y+.025)*.88
  if z>.22:v.co.z=.22+(z-.22)*.94
 # Break the straight trouser channels into compressed folds near the knee.
 if kind.startswith('LivingLinen') and .52<z<.68 and leg_weight>.5:
  amount=.0022*bell(z,.59,.065)*math.sin((z-.52)*110+x*24)
  v.co.y+=amount
 # Open the lower front of the tunic enough to read the leg shape.
 if kind.startswith('LivingCloth') and .73<z<.83 and y<-.045:
  v.co.z+=.035*bell(x,0,.12)*max(0,1-(z-.73)/.10)
 # Keep face details together. Gentle cheek volume and jaw taper replace a tube.
 if kind.startswith(('LivingSkin','LivingHair','LivingSclera','LivingIris','LivingEye')) and z>1.46:
  v.co.x*=1+.05*bell(z,1.58,.035)-.065*bell(z,1.515,.03)
  if kind.startswith('LivingSkin') and y<-.025:
   cheek=(bell(x,.048,.026)+bell(x,-.048,.026))*bell(z,1.575,.035)
   sockets=(bell(x,.032,.016)+bell(x,-.032,.016))*bell(z,1.604,.011)
   v.co.y+=.002*sockets-.0025*cheek
 # Softer sewn cloth, retaining armour edges.
for p in data.polygons:
 if data.materials[p.material_index].name.startswith(('LivingLinen','LivingCloth','LivingLeather','LivingSkin')):p.use_smooth=True
data.update()
assert before_bones==[(b.name,tuple(b.head_local),tuple(b.tail_local)) for b in arm.data.bones]
assert before_tracks==[t.name for t in arm.animation_data.nla_tracks]
assert before_vertices==len(data.vertices)
protected=[v for v in data.vertices if sum(g.weight for g in v.groups if group_names[g.group] in ['forearm_l','forearm_r','hand_r'])>.99]
assert all((v.co-original[v.index]).length<.000001 for v in protected)
sole_ids=[v.index for v in data.vertices if material.get(v.index,'').startswith('LivingLeather') and sum(g.weight for g in v.groups if group_names[g.group].startswith('foot_'))>.99]
assert abs(min(original[i].z for i in sole_ids)-min(data.vertices[i].co.z for i in sole_ids))<.000001
assert all(abs(sum(g.weight for g in v.groups)-1)<.001 for v in data.vertices)
bpy.ops.object.select_all(action='DESELECT');mesh.select_set(True);arm.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(ROOT/'game/assets/pyada_stone.glb'),use_selection=True,export_format='GLB',export_tangents=True,export_animations=True,export_animation_mode='NLA_TRACKS',export_force_sampling=True,export_skins=True,export_vertex_color='NAME',export_vertex_color_name='SkinPaint')
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'blender/pyada_anatomy.blend'))
(ROOT/'builds/pawn-anatomy/report.json').write_text(json.dumps({'vertices':before_vertices,'bones_unchanged':True,'weights_normalized':True,'sole_height_unchanged':True,'hand_and_forearm_vertices_unchanged':len(protected),'boot_width_reduction_percent':17,'clips':before_tracks},indent=2))
print('PAWN_ANATOMY_VERIFIED',before_vertices,before_tracks)
