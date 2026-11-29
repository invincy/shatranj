"""First playable stone-court asset study; original procedural sculpted geometry.
Generates two independent editable Blender sources, smooth-skinned GLBs and
repeatable stone-detail textures. Does not overwrite the earlier army sources.
"""
import bpy, math, os, sys
import numpy as np
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import pyada_refinement
from mathutils import Vector, Matrix

ROOT=os.path.abspath(os.path.join(os.path.dirname(__file__),'..'))
OUT=os.path.join(ROOT,'game','assets')
TEX=os.path.join(OUT,'stone')
os.makedirs(TEX,exist_ok=True)

def textures():
    n=512; rng=np.random.default_rng(31)
    freq=np.fft.fftfreq(n); xx,yy=np.meshgrid(freq,freq)
    radius=np.sqrt(xx*xx+yy*yy); radius[0,0]=1
    field=np.fft.ifft2(np.fft.fft2(rng.normal(size=(n,n)))/(radius**1.25)).real
    field=(field-field.mean())/(field.std()*7)
    fine=rng.normal(0,.035,(n,n)); height=np.clip(.5+field+fine,0,1)
    pores=np.maximum(0,rng.random((n,n))-.965)*4
    diffuse=np.clip(.67+field*.5+fine*.6-pores,.3,.92)
    dx=(np.roll(height,-1,axis=1)-np.roll(height,1,axis=1))*.7
    dy=(np.roll(height,-1,axis=0)-np.roll(height,1,axis=0))*.7
    normal=np.stack((-dx,-dy,np.ones_like(dx)),axis=-1)
    normal/=np.linalg.norm(normal,axis=-1,keepdims=True)
    channels={
        'stone_grain':np.stack((diffuse,diffuse,diffuse,np.ones_like(diffuse)),axis=-1),
        'stone_normal':np.concatenate((normal*.5+.5,np.ones((n,n,1))),axis=-1),
        'stone_roughness':np.stack((height*.13+.78,)*3+(np.ones_like(height),),axis=-1),
    }
    for name,pixels in channels.items():
        image=bpy.data.images.new(name,width=n,height=n)
        image.pixels.foreach_set(pixels.astype(np.float32).ravel())
        image.filepath_raw=os.path.join(TEX,name+'.png'); image.file_format='PNG'; image.save()

def mat(name,color,metal=0):
    m=bpy.data.materials.new(name); m.diffuse_color=(*color,1); m.use_nodes=True
    bs=m.node_tree.nodes.get('Principled BSDF')
    bs.inputs['Base Color'].default_value=(*color,1)
    bs.inputs['Roughness'].default_value=.82 if metal==0 else .5
    bs.inputs['Metallic'].default_value=metal
    return m

def reset():
    bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
    global materials,parts,bones
    materials={
        'stone':mat('StoneMain',(.66,.53,.36)),
        'recess':mat('StoneRecess',(.41,.31,.21)),
        'gold':mat('AntiqueGold',(.45,.27,.08),.6),
        'eye':mat('EnchantedEye',(.9,.49,.12),.1),
    }
    # Named material slots survive GLB export; Godot can distinguish a face
    # from a sleeve, or hide from armour, instead of recolouring all as stone.
    for key,name,color,metal,rough in [
        ('hide','LivingHide',(.28,.255,.22),0,.8),
        ('ear','LivingEar',(.34,.27,.23),0,.8),
        ('skin','LivingSkin',(.46,.25,.13),0,.57),
        ('cloth','LivingCloth',(.55,.13,.035),0,.92),
        ('linen','LivingLinen',(.78,.66,.44),0,.95),
        ('leather','LivingLeather',(.12,.055,.025),0,.78),
        ('steel','LivingSteel',(.34,.39,.42),1,.3),
        ('ivory','LivingIvory',(.82,.74,.53),0,.4),
        ('wood','LivingWood',(.18,.07,.025),0,.64),
        ('hair','LivingHair',(.025,.018,.012),0,.85),
        ('natural_eye','LivingEye',(.022,.014,.008),0,.16),
    ]:
        materials[key]=mat(name,color,metal)
        materials[key].node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value=rough
    parts=[]; bones={'root':((0,0,.05),(0,0,.30),None)}

def surface_for(name,requested):
    name=name.lower()
    if requested not in ['stone','recess','eye']: return requested
    if 'enchanted eye' in name: return 'natural_eye'
    if active_role=='haathi':
        if 'tusk' in name or 'toenail' in name: return 'ivory'
        if 'ear fan' in name: return 'ear'
        if 'saddle panel' in name or 'rounded dome' in name or 'tassel' in name: return 'cloth'
        if 'forehead plate' in name: return 'steel'
        if 'ankle carved band' in name or 'eye socket' in name: return 'leather'
        if 'howdah' in name: return 'wood'
        if 'capital' in name or 'cornice' in name: return 'gold'
        return 'hide'
    if any(s in name for s in ['turban wrap','trouser','sleeve','turban stone tail']): return 'linen'
    if 'coat' in name: return 'cloth'
    if any(s in name for s in ['lamellar','guard','knee plate','armour','spearhead']): return 'steel'
    if any(s in name for s in ['boot','girdle','shield','eye recess']): return 'leather'
    if 'spear shaft' in name: return 'wood'
    if any(s in name for s in ['brow','moustache']): return 'hair'
    return 'skin'

def finish(ob,material,bone):
    material=surface_for(ob.name,material)
    ob.data.materials.append(materials[material]); parts.append((ob,bone))
    return ob

def ell(name,loc,scale,material='stone',bone='root',segments=24):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments,ring_count=12,radius=1,location=loc)
    ob=bpy.context.object; ob.name=name; ob.scale=scale
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    for p in ob.data.polygons: p.use_smooth=True
    return finish(ob,material,bone)

def cylinder(name,a,b,radius,material='stone',bone='root',top=None,vertices=20):
    a,b=Vector(a),Vector(b); d=b-a
    bpy.ops.mesh.primitive_cone_add(vertices=vertices,radius1=radius,radius2=radius if top is None else top,depth=d.length,location=(a+b)*.5)
    ob=bpy.context.object; ob.name=name; ob.rotation_euler=d.to_track_quat('Z','Y').to_euler()
    for p in ob.data.polygons: p.use_smooth=True
    return finish(ob,material,bone)

def box(name,loc,size,material='stone',bone='root',bevel=.02):
    bpy.ops.mesh.primitive_cube_add(size=1,location=loc)
    ob=bpy.context.object; ob.name=name; ob.scale=size
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    mod=ob.modifiers.new('Carved bevel','BEVEL'); mod.width=bevel; mod.segments=2
    bpy.ops.object.modifier_apply(modifier=mod.name)
    return finish(ob,material,bone)

def tube(name,points,radii,material='stone',bone='root',sides=12,weighting=None):
    if name in ['Curved tusk','Tail']:
        smooth_points=[]; smooth_radii=[]
        for i in range(len(points)-1):
            a,b,c,d=[Vector(points[max(0,min(len(points)-1,j))]) for j in [i-1,i,i+1,i+2]]
            for k in range(6):
                t=k/6
                smooth_points.append(.5*(2*b+(-a+c)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t*t*t))
                smooth_radii.append(radii[i]*(1-t)+radii[i+1]*t)
        points=smooth_points+[Vector(points[-1])]; radii=smooth_radii+[radii[-1]]
    verts=[]; faces=[]
    for i,point in enumerate(points):
        point=Vector(point)
        delta=Vector(points[min(i+1,len(points)-1)])-Vector(points[max(i-1,0)])
        tangent=delta.normalized()
        u=tangent.cross(Vector((0,0,1)))
        if u.length<.01: u=tangent.cross(Vector((1,0,0)))
        u.normalize(); v=tangent.cross(u).normalized()
        for j in range(sides):
            angle=j*math.tau/sides
            radius=radii[i]
            if name=='Continuous bending trunk':
                # Wrinkles belong to the deforming skin, not floating rigid rings.
                fade=math.sin(math.pi*i/max(1,len(points)-1))**.5
                radius+=fade*(.0015*math.sin(i*2.05+.35*math.cos(angle*2))+.0006*math.sin(angle*7+i*.45))
            verts.append(point+radius*(math.cos(angle)*u+math.sin(angle)*v))
    for i in range(len(points)-1):
        for j in range(sides):
            a=i*sides+j; b=i*sides+(j+1)%sides
            faces.append((a,b,b+sides,a+sides))
    faces.append(tuple(range(sides-1,-1,-1)))
    faces.append(tuple((len(points)-1)*sides+j for j in range(sides)))
    mesh=bpy.data.meshes.new(name); mesh.from_pydata(verts,[],faces); mesh.update()
    ob=bpy.data.objects.new(name,mesh); bpy.context.collection.objects.link(ob)
    for p in mesh.polygons: p.use_smooth=True
    finish(ob,material,bone)
    if weighting:
        for i in range(len(points)):
            for group,weight in weighting(i).items():
                vg=ob.vertex_groups.get(group) or ob.vertex_groups.new(name=group)
                vg.add(list(range(i*sides,(i+1)*sides)),weight,'REPLACE')
    return ob

def fused(name,objects,bone='body',voxel=.025):
    global parts
    parts=[part for part in parts if part[0] not in objects]
    bpy.ops.object.select_all(action='DESELECT')
    for ob in objects: ob.select_set(True)
    bpy.context.view_layer.objects.active=objects[0]; bpy.ops.object.join()
    ob=bpy.context.object; ob.name=name
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    remesh=ob.modifiers.new('Connected stone anatomy','REMESH'); remesh.mode='VOXEL'; remesh.voxel_size=voxel
    bpy.ops.object.modifier_apply(modifier=remesh.name)
    smooth=ob.modifiers.new('Sculpt polish','SMOOTH'); smooth.factor=.7; smooth.iterations=4
    bpy.ops.object.modifier_apply(modifier=smooth.name)
    dec=ob.modifiers.new('Game topology','DECIMATE'); dec.ratio=.55
    bpy.ops.object.modifier_apply(modifier=dec.name)
    ob.data.materials.clear(); ob.data.materials.append(materials[surface_for(name,'stone')])
    for p in ob.data.polygons: p.material_index=0; p.use_smooth=True
    parts.append((ob,bone)); return ob

def ring(name,loc,radius,minor=.008,material='gold',bone='root',axis='z'):
    points=[]
    for i in range(33):
        a=i*math.tau/32
        points.append((loc[0]+radius*math.cos(a),loc[1]+radius*math.sin(a),loc[2]) if axis=='z' else
                      (loc[0]+radius*math.cos(a),loc[1],loc[2]+radius*math.sin(a)) if axis=='y' else
                      (loc[0],loc[1]+radius*math.cos(a),loc[2]+radius*math.sin(a)))
    return tube(name,points,[minor]*len(points),material,bone,sides=6)

def lotus(loc,radius,bone='root',axis='y'):
    ring('Lotus border',loc,radius,.007,'gold',bone,axis)
    for i in range(8):
        a=i*math.tau/8
        pts=[]
        for k in range(9):
            t=k*math.tau/8; r=radius*(.28+.45*math.sin(t/2))
            offset=.30*math.sin(t)
            u=math.cos(a+offset)*r; v=math.sin(a+offset)*r
            pts.append((loc[0]+u,loc[1],loc[2]+v) if axis=='y' else (loc[0],loc[1]+u,loc[2]+v))
        tube('Carved lotus petal',pts,[.005]*len(pts),'gold',bone,sides=5)
    ell('Lotus centre',loc,(.018,.012,.018) if axis=='y' else (.012,.018,.018),'gold',bone,segments=12)

def plinth():
    cylinder('Foundation',(0,0,.01),(0,0,.07),.40,'recess',vertices=32)
    cylinder('Brass foundation inlay',(0,0,.07),(0,0,.088),.397,'gold',vertices=32)
    cylinder('Carved drum',(0,0,.088),(0,0,.18),.37,'stone',vertices=32)
    cylinder('Upper lip',(0,0,.18),(0,0,.215),.39,'stone',vertices=32)
    for i in range(16):
        a=i*math.tau/16
        petal=ell('Plinth lotus carving',(.369*math.cos(a),.369*math.sin(a),.135),(.017,.017,.041),'stone',segments=12)
        petal.rotation_euler.z=a
    ring('Upper inlay',(0,0,.205),.38,.007)

def elephant():
    global active_role
    active_role='haathi'
    bones.update({'body':((0,.12,.40),(0,.1,1.1),'root'),
                  'head':((0,-.25,1.00),(0,-.43,1.35),'body')})
    import haathi_body
    global leg_specs
    skin,leg_specs=haathi_body.build(globals())
    groups={name:skin.vertex_groups.new(name=name) for name in ['body']+[n for spec in leg_specs for n in spec[:3]]}
    def smooth(a,b,t):
        v=max(0,min(1,(t-a)/(b-a))); return v*v*(3-2*v)
    for vertex in skin.data.vertices:
        p=vertex.co
        if p.z<.24: p.z=.21  # Broad flat soles, not rounded blocks balancing on their centres.
        spec=min(leg_specs,key=lambda s:(p.x-s[3].x)**2+(p.y-s[3].y)**2)
        leg,shin,foot,hip,knee,ankle=spec
        radial=math.hypot(p.x-hip.x,p.y-hip.y)
        body_w=max(smooth(.74,1.03,p.z),smooth(.11,.19,radial)*smooth(.50,.68,p.z))
        thigh_w=smooth(.49,.69,p.z)
        foot_w=1-smooth(.30,.41,p.z)
        weights={'body':body_w,leg:(1-body_w)*thigh_w,
                 shin:(1-body_w)*(1-thigh_w)*(1-foot_w),foot:(1-body_w)*(1-thigh_w)*foot_w}
        for name,w in weights.items():
            if w>0: groups[name].add([vertex.index],w,'REPLACE')
    import haathi_head
    haathi_head.anatomy(globals())
    trunk=[(0,-.62,1.36),(0,-.70,1.23),(0,-.75,1.06),(0,-.77,.89),(0,-.80,.71),(0,-.84,.55),(0,-.93,.49),(0,-1.00,.54)]
    radii=[.103,.094,.08,.068,.059,.051,.043,.025]
    for i in range(4):
        bones['trunk'+str(i)]=(trunk[i*2],trunk[min(i*2+2,7)],'head' if i==0 else 'trunk'+str(i-1))
    def trunk_weights(i):
        p=i/2; a=min(3,int(p)); b=min(3,a+1); f=p-int(p)
        return {f'trunk{a}':1-f,f'trunk{b}':f} if a!=b else {f'trunk{a}':1}
    # More cross sections where the trunk bends; weights vary continuously.
    dense=[]; dense_r=[]
    for i in range(len(trunk)-1):
        p0=Vector(trunk[max(0,i-1)]); p1=Vector(trunk[i]); p2=Vector(trunk[i+1]); p3=Vector(trunk[min(len(trunk)-1,i+2)])
        for k in range(12):
            t=k/12
            dense.append(.5*((2*p1)+(-p0+p2)*t+(2*p0-5*p1+4*p2-p3)*t*t+(-p0+3*p1-3*p2+p3)*t*t*t))
            dense_r.append(radii[i]*(1-t)+radii[i+1]*t)
    dense.append(Vector(trunk[-1])); dense_r.append(radii[-1])
    tube('Continuous bending trunk',dense,dense_r,'stone',None,sides=32,weighting=lambda i:trunk_weights(i/12))
    # The broad fitted war guard is authored by haathi_detail / war_barding.
    for sign in [-1,1]:
        x=sign*.335
        # Keep the original saddle panel's outline and embroidery, but let
        # the cloth bow away from the ribcage and fold at its lower hem.
        verts=[]; faces=[]
        for row in range(9):
            t=row/8
            for col in range(17):
                u=col/16
                verts.append((x+sign*(.012+.022*math.sin(t*math.pi)+.009*t*math.cos(u*math.pi*8)),
                              -.165+.53*u,1.30-.38*t+.008*t*t*math.cos(u*math.pi*8)))
        for row in range(8):
            for col in range(16):
                a=row*17+col; faces.append((a,a+1,a+18,a+17))
        mesh=bpy.data.meshes.new('Draped saddle cloth'); mesh.from_pydata(verts,[],faces); mesh.update()
        ob=bpy.data.objects.new('Royal saddle panel',mesh); bpy.context.collection.objects.link(ob)
        for p in mesh.polygons: p.use_smooth=True
        bpy.context.view_layer.objects.active=ob
        solid=ob.modifiers.new('Fabric thickness','SOLIDIFY'); solid.thickness=.008
        bpy.ops.object.modifier_apply(modifier=solid.name)
        finish(ob,'cloth','body')
        for y in [-.12,.31]:
            tube('Saddle border',[(x*1.065,y,.94),(x*1.065,y,1.26)],[.009,.009],'gold','body',sides=6)
        for z in [.94,1.26]:
            tube('Saddle border',[(x*1.065,-.12,z),(x*1.065,.31,z)],[.009,.009],'gold','body',sides=6)
        lotus((x*1.08,.095,1.10),.12,'body','x')
        for y in [-.08,.08,.25]:
            ell('Saddle stone tassel',(x,y,.89),(.025,.025,.045),'stone','body',segments=12)
    box('Howdah seat',(0,.1,1.38),(.42,.43,.12),'recess','body')
    for x in [-.21,.21]:
        for y in [-.12,.32]:
            cylinder('Howdah column',(x,y,1.41),(x,y,1.84),.026,'stone','body')
            ell('Column capital',(x,y,1.81),(.045,.045,.035),'stone','body',segments=12)
    box('Canopy cornice',(0,.10,1.86),(.53,.58,.06),'stone','body')
    # Retain the howdah, soften its conical roof into an Indian rounded canopy.
    dome=ell('Royal rounded dome',(0,.10,1.89),(.265,.29,.16),'stone','body',segments=40)
    ell('Dome finial',(0,.10,2.07),(.035,.035,.055),'gold','body',segments=16)
    bones['tail']=((0,.55,1.02),(0,.59,.54),'body')
    tube('Tail',[(0,.55,1.02),(0,.62,.78),(0,.59,.54)], [.027,.02,.008],'stone','tail')

def soldier():
    global active_role
    active_role='pyada'
    import pyada_refinement
    pyada_refinement.build(globals())


def elephant_gait(arm, phase):
    """Bake analytic two-bone IK. Feet stay flat through the 70% stance phase.

    Local stance travel is -0.42 along Godot forward per cycle segment;
    the game synchronizes clip time to root distance (0.42 / 0.70 per cycle).
    No runtime IK solver or extra mobile processing is needed.
    """
    pose=arm.pose.bones
    pose['body'].location.y=-.035+.006*math.sin(phase*math.tau*2)
    pose['body'].rotation_euler.z=.012*math.sin(phase*math.tau)
    bpy.context.view_layer.update()
    # Four separate footfalls, always two or three feet supporting the body.
    offsets={'hind_l':0.0,'front_l':.25,'hind_r':.5,'front_r':.75}
    for leg,shin,foot,hip,knee,ankle in leg_specs:
        p=(phase+offsets[leg[4:]])%1
        if p<.70:
            travel=-.21+.42*p/.70; lift=0
        else:
            t=(p-.70)/.30
            travel=.21-.42*(t*t*(3-2*t)); lift=.065*math.sin(math.pi*t)**2
        target=ankle+Vector((0,travel,lift))
        actual_hip=pose['body'].matrix @ pose['body'].bone.matrix_local.inverted() @ hip
        delta=target-actual_hip; d=min(delta.length,(hip-knee).length+(knee-ankle).length-.0001)
        direction=delta.normalized(); l1=(hip-knee).length; l2=(knee-ankle).length
        along=(l1*l1-l2*l2+d*d)/(2*d)
        bend=Vector((0,1 if 'front' in leg else -1,0)); bend=(bend-direction*bend.dot(direction)).normalized()
        joint=actual_hip+direction*along+bend*math.sqrt(max(0,l1*l1-along*along))
        for name,start,end in [(leg,actual_hip,joint),(shin,joint,target)]:
            rest=pose[name].bone
            rot=(rest.tail_local-rest.head_local).rotation_difference(end-start)
            matrix=rot.to_matrix().to_4x4() @ rest.matrix_local
            matrix.translation=start; pose[name].matrix=matrix
            bpy.context.view_layer.update()
        matrix=pose[foot].bone.matrix_local.copy(); matrix.translation=target
        pose[foot].matrix=matrix
        bpy.context.view_layer.update()
    pose['head'].rotation_euler.x=.018*math.sin(phase*math.tau-.4)
    pose['ear_l'].rotation_euler.y=.045*math.sin(phase*math.tau-.7)
    pose['ear_r'].rotation_euler.y=-.045*math.sin(phase*math.tau-.7)
    pose['tail'].rotation_euler.z=.12*math.sin(phase*math.tau-1)
    pose['trunk1'].rotation_euler.x=.035*math.sin(phase*math.tau-1.1)
    pose['trunk2'].rotation_euler.x=.045*math.sin(phase*math.tau-1.6)

def rig_export(role):
    print('ASSET_PHASE',role,'geometry ready',flush=True)
    if role=='haathi':
        import haathi_detail
        haathi_detail.build(globals())
    for ob,bone in parts:
        bpy.ops.object.select_all(action='DESELECT'); ob.select_set(True); bpy.context.view_layer.objects.active=ob
        bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
        if bone:
            vg=ob.vertex_groups.new(name=bone); vg.add(list(range(len(ob.data.vertices))),1,'REPLACE')
    if role=='pyada':
        import pyada_portrait
        pyada_portrait.paint(parts,materials)
    else:
        import war_barding
        war_barding.paint(parts,role)
    bpy.ops.object.select_all(action='DESELECT')
    for ob,_ in parts: ob.select_set(True)
    bpy.context.view_layer.objects.active=parts[0][0]; bpy.ops.object.join()
    mesh=bpy.context.object; mesh.name=role+'_stone_mesh'
    tri=mesh.modifiers.new('Stable game triangles','TRIANGULATE')
    bpy.ops.object.modifier_apply(modifier=tri.name)
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
    print('ASSET_PHASE',role,'packing equipment UVs',flush=True)
    bpy.ops.uv.smart_project(angle_limit=1.1519,island_margin=.02)
    bpy.ops.object.mode_set(mode='OBJECT')
    print('ASSET_PHASE',role,'UVs ready',flush=True)
    if role=='haathi':
        import haathi_body
        haathi_body.skin_uv(mesh)
    bpy.ops.object.select_all(action='DESELECT')
    data=bpy.data.armatures.new(role+'_stone_skeleton')
    arm=bpy.data.objects.new(role+'_stone_rig',data); bpy.context.collection.objects.link(arm)
    arm.select_set(True); bpy.context.view_layer.objects.active=arm; bpy.ops.object.mode_set(mode='EDIT')
    for name,(head,tail,parent) in bones.items():
        b=data.edit_bones.new(name); b.head=head; b.tail=tail
        if parent: b.parent=data.edit_bones[parent]
    bpy.ops.object.mode_set(mode='OBJECT')
    mod=mesh.modifiers.new('Stone articulation','ARMATURE'); mod.object=arm; mesh.parent=arm
    # Shift the entire rig and mesh together: rest joints, weights and all
    # animations share the same coordinate frame. Feet are at model height 0.
    arm.location.z=-.21 if role=='haathi' else -.205
    arm['pedestal_free']=True
    if role=='haathi': arm['walk_cycle_distance']=.42/.7; arm['walk_cycle_seconds']=1.5
    else: arm['walk_cycle_distance']=pyada_refinement.STRIDE; arm['walk_cycle_seconds']=1.0
    scene=bpy.context.scene; scene.render.fps=30
    for clip in ['idle','walk','attack','threat','defeat','victory']:
        arm.animation_data_create(); action=bpy.data.actions.new(clip); arm.animation_data.action=action
        end=46 if role=='haathi' and clip=='walk' else (31 if role=='pyada' else 30)
        frames=range(1,end+1) if role=='pyada' or clip=='walk' else [1,5,10,15,20,25,30]
        for frame in frames:
            phase=(frame-1)/(end-1); wave=math.sin(phase*math.tau)
            anticipation=frame in [5,10]; strike=frame in [15,20]
            for pb in arm.pose.bones: pb.rotation_mode='XYZ'; pb.rotation_euler=(0,0,0); pb.location=(0,0,0)
            pose=arm.pose.bones
            if role=='pyada' and pyada_refinement.pose(arm,clip,phase):
                pass
            elif clip=='idle':
                pose['body'].rotation_euler.x=.008*wave
                if role=='haathi': pose['trunk2'].rotation_euler.x=.045*wave
            elif clip=='walk':
                if role=='haathi':
                    elephant_gait(arm,phase)
                else:
                    pose['body'].location.y=.012*abs(wave)
                    for i,name in enumerate(n for n in bones if n.startswith('leg_')):
                        pose[name].rotation_euler.x=.22*wave*(1 if i%2 else -1)
                    pose['shin_l'].rotation_euler.x=max(0,-wave)*.22
                    pose['shin_r'].rotation_euler.x=max(0,wave)*.22
            elif clip in ['attack','threat'] and (anticipation or strike):
                amount=.6 if clip=='threat' else 1
                if role=='haathi':
                    pose['body'].rotation_euler.x=(-.035 if anticipation else .055)*amount
                    pose['head'].rotation_euler.x=(.12 if anticipation else -.16)*amount
                    for i,value in enumerate([-.55,-.65,-.45,-.25]):
                        pose['trunk'+str(i)].rotation_euler.x=(.13 if anticipation else value)*amount
                    pose['ear_l'].rotation_euler.y=-.14*amount; pose['ear_r'].rotation_euler.y=.14*amount
                else:
                    pose['body'].rotation_euler.x=(-.07 if anticipation else .17)*amount
                    pose['weapon'].rotation_euler.x=(-.5 if anticipation else -1.35)*amount
                    pose['forearm_r'].rotation_euler.x=(.35 if anticipation else -.18)*amount
                    pose['arm'].rotation_euler.x=-.30*amount
                    pose['leg_l'].rotation_euler.x=.18*amount if strike else -.08*amount
            elif clip=='defeat' and frame>=15:
                pose['body'].rotation_euler.x=.5 if frame==15 else 1.1
                if role=='pyada': pose['head'].rotation_euler.x=.2
            elif clip=='victory' and frame in [10,15,20,25]:
                if role=='haathi':
                    for i in range(4): pose['trunk'+str(i)].rotation_euler.x=-.45
                else: pose['weapon'].rotation_euler.x=-.5; pose['head'].rotation_euler.x=-.12
            for pb in pose:
                pb.keyframe_insert('rotation_euler',frame=frame); pb.keyframe_insert('location',frame=frame)
        arm.animation_data.action=None
        track=arm.animation_data.nla_tracks.new(); track.name=clip
        strip=track.strips.new(clip,1,action); strip.action_frame_start=1; strip.action_frame_end=end; track.mute=True
    for pb in arm.pose.bones: pb.rotation_euler=(0,0,0); pb.location=(0,0,0)
    scene.frame_set(1); scene.frame_start=1; scene.frame_end=30
    bpy.ops.object.select_all(action='DESELECT'); mesh.select_set(True); arm.select_set(True)
    color_options={'export_vertex_color':'NAME','export_vertex_color_name':'SkinPaint' if role=='pyada' else 'AnimalPaint'}
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,role+'_stone.glb'),use_selection=True,export_format='GLB',export_tangents=True,export_animations=True,export_animation_mode='NLA_TRACKS',export_force_sampling=True,export_skins=True,**color_options)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(os.path.dirname(__file__),role+'_stone.blend'))
    print('STONE_ASSET',role,len(mesh.data.vertices),'vertices',len(bones),'bones',flush=True)

if __name__=='__main__':
    if '--pyada-only' not in sys.argv and '--haathi-only' not in sys.argv: textures()
    for role,builder in [('haathi',elephant),('pyada',soldier)]:
        if '--pyada-only' in sys.argv and role!='pyada': continue
        if '--haathi-only' in sys.argv and role!='haathi': continue
        reset(); builder(); rig_export(role)
    print('STONE_STUDY_COMPLETE',flush=True)
