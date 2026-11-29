import bpy,json
from pathlib import Path

def head(path):
 bpy.ops.wm.open_mainfile(filepath=path)
 m=max((o for o in bpy.context.scene.objects if o.type=='MESH'),key=lambda o:len(o.data.vertices))
 return sorted(tuple(round(c,7) for c in v.co) for v in m.data.vertices if sum(g.weight for g in v.groups if m.vertex_groups[g.group].name=='head')>.9)
a=head('blender/rani_anatomy.blend');b=head('blender/rani_reworked.blend')
assert a==b,(len(a),len(b))
print('PASS original sculpted head preserved exactly:',len(a),'vertices')
Path('builds/queen-restoration/head-verification.json').write_text(json.dumps({'original_head_vertices':len(a),'restored_head_vertices':len(b),'coordinates_identical':a==b}),encoding='utf-8')
