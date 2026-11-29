"""Bounded appearance refinement; existing armatures/actions and names stay intact."""
import bpy,bmesh,math,json
from pathlib import Path
from mathutils import Vector
ROOT=Path.cwd();report={}
for role,source in [('pyada_stone','pyada_stone'),('haathi_stone','haathi_refined'),('ghoda','ghoda'),('oont','oont'),('rani','rani'),('raja','raja'),('raja_mughal','raja_mughal')]:
 bpy.ops.wm.open_mainfile(filepath=str(ROOT/'blender'/(source+'.blend')))
 arm=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE')
 tracks=[t.name for t in arm.animation_data.nla_tracks]
 before=sum(len(o.data.vertices) for o in bpy.context.scene.objects if o.type=='MESH')
 for ob in [o for o in bpy.context.scene.objects if o.type=='MESH']:
  data=ob.data;mat_by_vertex={}
  for poly in data.polygons:
   name=data.materials[poly.material_index].name
   for i in poly.vertices:mat_by_vertex[i]=name
   if name.startswith(('LivingSkin','LivingHair','LivingHide','LivingHorse','LivingCamel','LivingCloth','LivingLinen','LivingLeather','Leather','LivingIvory','LivingEar')):poly.use_smooth=True
  if role=='rani':
   # Keep eye centres and gaze; reduce protruding doll-like whites and iris scale.
   for kind,sx,sz in [('LivingSclera',.79,.70),('LivingIris',.87,.85),('LivingEye',.87,.85)]:
    for sign in [-1,1]:
     vs=[v for v in data.vertices if mat_by_vertex.get(v.index,'').startswith(kind) and v.co.x*sign>0]
     if not vs:continue
     c=Vector([(min(v.co[a] for v in vs)+max(v.co[a] for v in vs))/2 for a in range(3)])
     for v in vs:v.co.x=c.x+(v.co.x-c.x)*sx;v.co.z=c.z+(v.co.z-c.z)*sz
   for v in data.vertices:
    kind=mat_by_vertex.get(v.index,'')
    if kind.startswith('LivingSkin') and 1.025<v.co.z<1.165:
     # Shorter lower face, keeping the mouth and nose attached to the same skin.
     v.co.z=1.165+(v.co.z-1.165)*.94
  if role=='rani' and ob.name!='RoyalHeldArrow':
   bm=bmesh.new();bm.from_mesh(data)
   skin_slots={i for i,m in enumerate(data.materials) if m.name.startswith('LivingSkin')}
   edges=[e for e in bm.edges if len(e.link_faces)==2 and all(f.material_index in skin_slots for f in e.link_faces) and all(v.co.z>1.025 for v in e.verts)]
   bmesh.ops.subdivide_edges(bm,edges=edges,cuts=1,smooth=.35,use_grid_fill=True)
   bm.to_mesh(data);bm.free();data.update()
   mat_by_vertex={i:data.materials[p.material_index].name for p in data.polygons for i in p.vertices}
  # Soft bevel on royal footwear only, before the armature; no joint relocation.
  if role in ['rani','raja','raja_mughal'] and ob.name!='RoyalHeldArrow':
   indices=[v.index for v in data.vertices if mat_by_vertex.get(v.index,'').startswith(('LivingLeather','Leather')) and v.co.z<.34]
   if indices:
    for sign in [-1,1]:
     vs=[data.vertices[i] for i in indices if data.vertices[i].co.x*sign>0]
     if vs:
      cx=(min(v.co.x for v in vs)+max(v.co.x for v in vs))/2
      for v in vs:v.co.x=cx+(v.co.x-cx)*.88
    group=ob.vertex_groups.new(name='BootSoftening');group.add(indices,1,'REPLACE')
    mod=ob.modifiers.new('Rounded stitched boot edges','BEVEL');mod.limit_method='VGROUP';mod.vertex_group=group.name;mod.width=.018;mod.segments=3
    bpy.context.view_layer.objects.active=ob
    while ob.modifiers.find(mod.name)>0:bpy.ops.object.modifier_move_up(modifier=mod.name)
    bpy.ops.object.modifier_apply(modifier=mod.name)
    group=ob.vertex_groups.get("BootSoftening")
    if group:ob.vertex_groups.remove(group)
    data=ob.data
  data.update()
 after=sum(len(o.data.vertices) for o in bpy.context.scene.objects if o.type=='MESH')
 assert after<before*1.15,(role,before,after)
 assert tracks==[t.name for t in arm.animation_data.nla_tracks]
 bpy.ops.object.select_all(action='DESELECT')
 for ob in bpy.context.scene.objects:
  if ob.type in ['MESH','ARMATURE']:ob.select_set(True)
 color='AnimalPaint' if role in ['haathi_stone','ghoda','oont'] else 'SkinPaint'
 bpy.ops.export_scene.gltf(filepath=str(ROOT/'game/assets'/(role+'.glb')),use_selection=True,export_format='GLB',export_tangents=True,export_animations=True,export_animation_mode='NLA_TRACKS',export_force_sampling=True,export_skins=True,export_vertex_color='NAME',export_vertex_color_name=color)
 bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'blender'/(role+'_polished.blend')))
 report[role]={'vertices_before':before,'vertices_after':after,'clips':tracks}
 print('POLISHED',role,before,after,flush=True)
(ROOT/'builds/piece-polish-baseline/appearance-report.json').write_text(json.dumps(report,indent=2))
