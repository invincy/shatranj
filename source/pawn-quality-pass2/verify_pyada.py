"""Evaluate actual exported-source infantry geometry, foot contact and weapon grip."""
import bpy,os,json,math
from mathutils import Vector
ROOT=os.path.abspath(os.path.join(os.path.dirname(__file__),'..'))
bpy.ops.wm.open_mainfile(filepath=os.path.join(ROOT,'blender','pyada_stone.blend'))
arm=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE')
mesh=next(o for o in bpy.context.scene.objects if o.type=='MESH')
assert len(arm.data.bones)==14
assert all(abs(sum(g.weight for g in v.groups)-1)<.001 for v in mesh.data.vertices)
assert len(mesh.data.vertices)<32000 # Added cloth seams and grip detail; bounded mobile mesh budget.
assert all(n in mesh.vertex_groups for n in ['foot_l','foot_r','hand_r'])
def action(name):
    strip=next(t for t in arm.animation_data.nla_tracks if t.name==name).strips[0]
    arm.animation_data.action=strip.action; arm.animation_data.action_slot=strip.action_slot
action('walk')
previous={}; drift=0.; height=0.; lift=0.; floor=1.; snapshots=[]
for frame in range(1,32):
    bpy.context.scene.frame_set(frame); bpy.context.view_layer.update(); phase=(frame-1)/30
    snap={}
    for suffix,offset in [('l',0),('r',.5)]:
        pb=arm.pose.bones['foot_'+suffix]; pos=arm.matrix_world @ pb.head
        world=pos+Vector((0,-phase*.60,0)); p=(phase+offset)%1
        if p<.62:
            height=max(height,abs(pos.z-.070))
            if suffix in previous and p>previous[suffix][0]: drift=max(drift,(world-previous[suffix][1]).length)
            previous[suffix]=(p,world)
        else: previous.pop(suffix,None); lift=max(lift,pos.z-.070)
        snap[suffix]=pos.copy()
    deps=bpy.context.evaluated_depsgraph_get(); obj=mesh.evaluated_get(deps)
    floor=min(floor,min((obj.matrix_world @ v.co).z for v in obj.data.vertices))
    if frame in [1,31]: snapshots.append(snap)
assert height<.002,('stance height',height)
assert drift<.002,('stance skating',drift)
assert lift>.055,('swing lift',lift)
assert floor>-.008,('ground penetration',floor)
assert all((snapshots[0][s]-snapshots[1][s]).length<.001 for s in ['l','r'])
action('attack')
rest=arm.data.bones['hand_r'].matrix_local
grip_local=rest.inverted() @ Vector((.331,-.188,1.12))
tip_local=rest.inverted() @ Vector((.331,-.188,2.18))
lengths=[]; tips=[]; hand_floor=1.
for frame in range(1,32):
    bpy.context.scene.frame_set(frame); bpy.context.view_layer.update()
    matrix=arm.matrix_world @ arm.pose.bones['hand_r'].matrix
    tip=matrix @ tip_local; grip=matrix @ grip_local
    lengths.append((tip-grip).length); tips.append(tuple(tip))
    for suffix in ['l','r']:
        assert abs((arm.matrix_world @ arm.pose.bones['foot_'+suffix].head).z-.070)<.002
assert max(lengths)-min(lengths)<.0001,('weapon stretches',lengths)
assert tips[13][1]<-.9,('spear fails to reach forward',tips[13])
assert .7<tips[13][2]<1.15,('spear misses torso height',tips[13])
assert (Vector(tips[0])-Vector(tips[-1])).length<.001,('weapon fails to recover',tips[0],tips[-1])
report={'vertices':len(mesh.data.vertices),'bones':len(arm.data.bones),'walk_stance_drift':drift,
        'walk_stance_height_error':height,'walk_swing_lift':lift,'mesh_floor_minimum':floor,
        'attack_tip_at_contact':tips[13],'weapon_length_variation':max(lengths)-min(lengths),
        'weights':'normalized','walk_loop':'continuous','attack_recovery':'pass'}
with open(os.path.join(ROOT,'builds','verification','pyada-rig-report.json'),'w') as f:json.dump(report,f,indent=2)
print('PYADA_RIG_VERIFIED',json.dumps(report),flush=True)
