"""Study 09: refinement of the existing turban, coat, dhal and spear soldier.

Uses the original author's modelling helpers and material/rig export pipeline.
All dimensions are in the original Blender coordinate system (forward is -Y).
"""
import bpy, math
from mathutils import Vector

TAU=math.tau
HIP_Z=.94
ANKLE_Z=.275
STRIDE=.60

def mesh_part(g,name,verts,faces,material,bone,weights=None):
    mesh=bpy.data.meshes.new(name); mesh.from_pydata(verts,[],faces); mesh.update()
    ob=bpy.data.objects.new(name,mesh); bpy.context.collection.objects.link(ob)
    for p in mesh.polygons: p.use_smooth=True
    g['finish'](ob,material,None if weights else bone)
    if weights:
        for i,co in enumerate(verts):
            values=weights(Vector(co)); total=sum(values.values())
            for joint,w in values.items():
                if w<=0: continue
                vg=ob.vertex_groups.get(joint) or ob.vertex_groups.new(name=joint)
                vg.add([i],w/total,'REPLACE')
    return ob

def loft(g,name,rows,material,bone,fold=0,sides=40,weights=None,open_ends=False):
    # z, x centre, y centre, half width, half depth. Uneven folds avoid a lathed toy finish.
    verts=[]; faces=[]
    for j,(z,cx,cy,rx,ry) in enumerate(rows):
        for i in range(sides):
            a=i*TAU/sides
            wrinkle=fold*(.58*math.sin(9*a+z*7)+.26*math.sin(15*a-z*11)+.16*math.sin(5*a+z*18))
            verts.append((cx+(rx+wrinkle)*math.cos(a),cy+(ry+wrinkle*.65)*math.sin(a),z))
    for j in range(len(rows)-1):
        for i in range(sides):
            a=j*sides+i; b=j*sides+(i+1)%sides
            faces.append((a,b,b+sides,a+sides))
    if not open_ends:
        faces.extend([tuple(range(sides-1,-1,-1)),tuple((len(rows)-1)*sides+i for i in range(sides))])
    return mesh_part(g,name,verts,faces,material,bone,weights)

def ribbon(g,name,points,width,material,bone):
    verts=[]; faces=[]
    for p in points:
        verts.extend([(p[0]-width/2,p[1],p[2]),(p[0]+width/2,p[1],p[2])])
    for i in range(len(points)-1): faces.append((i*2,i*2+1,i*2+3,i*2+2))
    ob=mesh_part(g,name,verts,faces,material,bone)
    mod=ob.modifiers.new('Leather or cloth thickness','SOLIDIFY'); mod.thickness=.004
    bpy.context.view_layer.objects.active=ob; bpy.ops.object.modifier_apply(modifier=mod.name)
    return ob

def blend_joint(co,upper,lower,joint,width=.07):
    t=max(0,min(1,(joint+width-co.z)/(2*width)))
    t=t*t*(3-2*t)
    return {upper:1-t,lower:t}

def build(g):
    ell,tube,box,cylinder,ring=[g[x] for x in ['ell','tube','box','cylinder','ring']]
    bones=g['bones']; bones.update({
        'body':((0,0,HIP_Z),(0,0,1.37),'root'),
        'head':((0,0,1.43),(0,0,1.73),'body'),
        'arm':((-.20,0,1.37),(-.285,.015,1.145),'body'),
        'forearm_l':((-.285,.015,1.145),(-.29,-.19,1.12),'arm'),
        'weapon':((.20,0,1.37),(.285,.015,1.145),'body'),
        'forearm_r':((.285,.015,1.145),(.30,-.16,1.12),'weapon'),
        'hand_r':((.30,-.16,1.12),(.30,-.24,1.12),'forearm_r'),
    })
    for sign,suffix in [(-1,'l'),(1,'r')]:
        hip=(sign*.09,0,HIP_Z); knee=(sign*.105,-.025,.595); ankle=(sign*.11,.005,ANKLE_Z)
        bones['leg_'+suffix]=(hip,knee,'body'); bones['shin_'+suffix]=(knee,ankle,'leg_'+suffix)
        bones['foot_'+suffix]=(ankle,(ankle[0],-.115,ANKLE_Z),'shin_'+suffix)
        # Continuous trousers, with a soft knee rather than a separate sphere joint.
        rows=[]
        for i in range(25):
            z=.345+i*(.965-.345)/24
            t=(z-.345)/(.965-.345)
            rx=.048+.033*t+.006*math.sin(t*math.pi)
            ry=.046+.030*t
            rows.append((z,sign*(.11-.02*t),-.008,rx,ry))
        loft(g,'Folded cotton trouser '+suffix,rows,'linen','leg_'+suffix,.006,
             weights=lambda co,s=suffix:blend_joint(co,'leg_'+s,'shin_'+s,.595,.10))
        # Flat sole, shaped toe box, ankle shaft; separate foot bone keeps the sole grounded.
        footrows=[(.205,sign*.11,-.042,.055,.118),(.219,sign*.11,-.043,.059,.121),
                  (.24,sign*.11,-.04,.058,.115),(.26,sign*.11,-.033,.054,.102),
                  (.29,sign*.11,-.012,.047,.074),(.325,sign*.11,.004,.044,.050),
                  (.36,sign*.11,.004,.045,.048)]
        loft(g,'Turned leather shoe '+suffix,footrows,'leather','foot_'+suffix,.001,sides=32)
        loft(g,'Boot sole welt '+suffix,footrows[:2],'leather','foot_'+suffix,0,sides=32)
        # Fitted greave fronts, open around the calf. No inflated knee or shoulder caps.
        verts=[]; faces=[]
        for row in range(7):
            z=.35+row*.028; r=.062+row*.002
            for j in range(13):
                a=math.pi+math.pi*j/12
                verts.append((sign*.11+r*math.cos(a),.002+r*math.sin(a),z))
        for row in range(6):
            for j in range(12): a=row*13+j; faces.append((a,a+1,a+14,a+13))
        mesh_part(g,'Fitted steel greave '+suffix,verts,faces,'steel','shin_'+suffix)
        for z in [.38,.49]:
            pts=[(sign*.11+.070*math.cos(a),.002+.070*math.sin(a),z) for a in [TAU*i/24 for i in range(25)]]
            tube('Greave leather fastening',pts,[.006]*25,'leather','shin_'+suffix,sides=5)

    # The same long coat, now tailored at the waist and creased below the belt.
    rows=[]
    profile=[(.735,.195,.113),(.79,.184,.114),(.88,.168,.113),(.98,.145,.106),
             (1.04,.142,.105),(1.16,.169,.114),(1.28,.187,.121),(1.35,.194,.114),(1.42,.09,.065)]
    for k in range(len(profile)-1):
        a,b=profile[k:k+2]
        for j in range(4):
            t=j/4; z=a[0]*(1-t)+b[0]*t
            rows.append((z,0,.005,a[1]*(1-t)+b[1]*t,a[2]*(1-t)+b[2]*t))
    rows.append((1.42,0,.005,.09,.065))
    def coat_weights(co):
        t=max(0,min(.65,(.96-co.z)/.24))
        side='l' if co.x<0 else 'r'
        return {'body':1-t,'leg_'+side:t}
    coat=loft(g,'Tailored overlapping battle coat',rows,'cloth','body',.0055,48,coat_weights,True)
    solid=coat.modifiers.new('Turned hem fabric thickness','SOLIDIFY'); solid.thickness=.005
    bpy.context.view_layer.objects.active=coat; bpy.ops.object.modifier_apply(modifier=solid.name)
    loft(g,'Standing cloth collar',[(1.411,0,.005,.089,.065),(1.426,0,.005,.071,.059),
         (1.444,0,.005,.059,.052),(1.447,0,.005,.058,.051)],'cloth','body',.001,32,open_ends=True)
    # Visible overlap and hem, narrower than the old gold piping.
    ribbon(g,'Overlapping coat closure',[(.035,-.122,.755),(.025,-.12,.89),(.012,-.116,1.03),(-.025,-.126,1.27)],.023,'cloth','body')
    for z in [1.07,1.14,1.21,1.28]: ell('Coat fastening',(.025,-.132,z),(.006,.003,.006),'gold','body',segments=8)
    # Close-fitting lamellar panels follow the chest, rather than a flat array of cubes.
    for row in range(5):
        z=1.095+row*.052
        for col in range(7):
            x=(col-3)*.044; y=-.124*math.sqrt(max(.1,1-(x/.205)**2))-.008
            plate=box('Overlapping lamellar steel',(x,y,z),(.040,.012,.048),'steel','body',.002)
            plate.rotation_euler.z=-x*1.8
            for dx in [-.012,.012]: ell('Lamellar lacing',(x+dx,y-.009,z+.018),(.0028,.003,.0035),'leather','body',segments=8)
    loft(g,'Broad leather waist belt',[(.977,0,0,.154,.118),(1.019,0,0,.153,.118)],'leather','body',0,48)
    box('Belt buckle',(0,-.124,.997),(.036,.014,.030),'gold','body',.004)
    ribbon(g,'Diagonal leather baldric',[(-.13,-.102,1.39),(-.08,-.139,1.28),(.005,-.144,1.15),(.115,-.119,1.01)],.033,'leather','body')
    for sign in [-1,1]:
        # Draped shoulder seam instead of a ball-shaped cap.
        upper='arm' if sign<0 else 'weapon'; lower='forearm_l' if sign<0 else 'forearm_r'
        shoulder=Vector(bones[upper][0]); elbow=Vector(bones[upper][1]); wrist=Vector(bones[lower][1])
        pts=[]; radii=[]
        for i in range(17):
            t=i/16
            if t<.58: p=shoulder.lerp(elbow,t/.58); r=.063-(t/.58)*.016
            else: p=elbow.lerp(wrist,(t-.58)/.42); r=.047-((t-.58)/.42)*.012
            pts.append(p); radii.append(r+.0035*math.sin(t*TAU*5))
        pts[0]=shoulder+Vector((-sign*.045,0,-.015))
        radii[0]=.012; radii[1]=.046; radii[2]=.059
        def sleeve_weights(i,u=upper,l=lower):
            t=max(0,min(1,(i/16-.43)/.30)); t=t*t*(3-2*t)
            return {u:1-t,l:t}
        tube('Gathered cotton sleeve',pts,radii,'linen',None,sides=20,weighting=sleeve_weights)
        # A narrow sewn cuff and an open vambrace mounted along the forearm.
        axis=(wrist-elbow).normalized()
        cylinder('Leather wrist cuff',wrist-axis*.035,wrist+axis*.006,.039,'leather',lower,vertices=20)
        # Curved shoulder lames overlap the sleeve and follow the upper arm.
        shoulder_axis=(elbow-shoulder).normalized()
        outer=Vector((sign,0,0)); outer=(outer-shoulder_axis*outer.dot(shoulder_axis)).normalized()
        around=shoulder_axis.cross(outer).normalized()
        for row in range(3):
            vs=[]; fs=[]
            for edge in [0,.93,1]:
                t=.06+row*.16+edge*.19
                centre=shoulder.lerp(elbow,t); radius=.067-.014*t+.002*(3-row)
                for j in range(15):
                    a=-math.pi*.66+j/14*math.pi*1.32
                    vs.append(centre+radius*(outer*math.cos(a)+around*math.sin(a)))
            for band in range(2):
                for j in range(14):
                    a=band*15+j; fs.append((a,a+1,a+16,a+15))
            lame=mesh_part(g,'Layered shoulder lame',vs,fs,'steel',upper)
            lame.data.materials.append(g['materials']['gold'])
            for poly in list(lame.data.polygons)[14:]: poly.material_index=1

    # Neck and a smaller head: approximately seven head lengths in the whole figure.
    loft(g,'Neck anatomy',[(1.39,0,.008,.057,.052),(1.46,0,.006,.047,.045),(1.50,0,.004,.049,.044)],'skin','head',0,32)
    import pyada_portrait
    pyada_portrait.build(g,mesh_part,tube,ell)

    # Preserve the recognisable wrapped turban; overlapping cloth bands instead of stacked balls.
    loft(g,'Turban cloth foundation',[(1.65,0,.009,.084,.080),(1.69,0,.008,.095,.086),
         (1.74,0,.009,.081,.076),(1.77,0,.01,.052,.052),(1.78,0,.01,.012,.016)],'linen','head',.002,48)
    for band in range(4):
        vs=[]; fs=[]
        for i in range(65):
            a=i*TAU/64; z=1.676+band*.022+.019*math.cos(a+.6*(band%2))
            rx=.096-band*.005; ry=.087-band*.004
            for edge in [-1,1]:
                vs.append(((rx+.001*edge)*math.cos(a),.008+(ry+.001*edge)*math.sin(a),z+edge*.013))
        for i in range(64): fs.append((i*2+2,i*2+3,i*2+1,i*2))
        mesh_part(g,'Overlapping turban cloth band',vs,fs,'linen','head')
        pts=[(rx*math.cos(i*TAU/64),.008+ry*math.sin(i*TAU/64),1.676+band*.022+.019*math.cos(i*TAU/64+.6*(band%2))-.012) for i in range(65)]
        tube('Turban fold edge',pts,[.0018]*65,'linen','head',sides=5)
    ell('Turban clasp',(0,-.082,1.71),(.012,.006,.022),'gold','head',segments=16)
    ribbon(g,'Hanging turban cloth tail',[(.045,.083,1.72),(.045,.099,1.62),(.052,.092,1.51),(.044,.106,1.44)],.045,'linen','head')

    # Curled fingers physically encircle the spear; the hand bone carries both.
    palm=(.30,-.16,1.12)
    loft(g,'Right hand palm',[(1.078,.30,-.165,.029,.024),(1.10,.30,-.165,.033,.028),
         (1.14,.30,-.162,.031,.027),(1.16,.30,-.158,.023,.021)],'skin','hand_r',0,24)
    sx,sy=.331,-.188
    for i in range(4):
        z=1.086+i*.016
        pts=[(.308,-.174,z),(.324,-.213,z),(.350,-.211,z),(.352,-.184,z),(.339,-.174,z)]
        tube('Curled spear finger',pts,[.008,.008,.007,.006,.005],'skin','hand_r',sides=8)
    tube('Spear gripping thumb',[(.275,-.177,1.148),(.292,-.204,1.146),(.322,-.209,1.135),(.337,-.200,1.13)], [.012,.011,.009,.007],'skin','hand_r',sides=10)
    ell('Left shield hand',(-.29,-.19,1.12),(.027,.038,.042),'skin','forearm_l',segments=20)
    # Convex dhal with a rolled rim and four bosses, retaining the original lotus motif.
    cx,cy,cz=-.29,-.245,1.12; vs=[(cx,cy-.037,cz)]; fs=[]
    for row in range(1,9):
        r=.184*row/8
        for j in range(48):
            a=j*TAU/48; vs.append((cx+r*math.cos(a),cy-.037*(1-(r/.184)**2),cz+r*math.sin(a)))
    for j in range(48): fs.append((0,1+j,1+(j+1)%48))
    for row in range(7):
        for j in range(48): a=1+row*48+j; b=1+row*48+(j+1)%48; fs.append((a,b,b+48,a+48))
    shield=mesh_part(g,'Dhal forged face',vs,[tuple(reversed(f)) for f in fs],'steel','forearm_l')
    mod=shield.modifiers.new('Forged shield thickness','SOLIDIFY'); mod.thickness=.004
    bpy.context.view_layer.objects.active=shield; bpy.ops.object.modifier_apply(modifier=mod.name)
    ring('Dhal rolled brass rim',(cx,cy,cz),.184,.005,'gold','forearm_l','y')
    for x,z in [(-.055,-.055),(-.055,.055),(.055,-.055),(.055,.055)]:
        ell('Dhal boss',(cx+x,cy-.037,cz+z),(.016,.008,.016),'gold','forearm_l',segments=16)
    g['lotus']((cx,cy-.039,cz),.045,'forearm_l')
    for z in [-.065,.065]:
        ribbon(g,'Shield rear leather grip',[(cx-.035,cy+.018,cz+z),(cx,cy+.055,cz+z),(cx+.035,cy+.018,cz+z)],.018,'leather','forearm_l')
    cylinder('Spear hardwood shaft',(sx,sy,.28),(sx,sy,1.96),.012,'wood','hand_r',vertices=16)
    cylinder('Spear steel socket',(sx,sy,1.87),(sx,sy,1.97),.018,'steel','hand_r',vertices=16)
    # Leaf-shaped spearhead, with a central ridge rather than a four-sided cone.
    verts=[(sx,sy,1.95),(sx-.034,sy,2.00),(sx-.030,sy,2.07),(sx,sy,2.18),
           (sx+.030,sy,2.07),(sx+.034,sy,2.00),(sx,sy-.009,2.04),(sx,sy+.009,2.04)]
    faces=[]
    for i in range(6): faces.extend([(i,(i+1)%6,6),((i+1)%6,i,7)])
    blade=mesh_part(g,'Leaf spear blade',verts,faces,'steel','hand_r')
    for p in blade.data.polygons: p.use_smooth=False
    for z in [1.88,1.90,1.92]: ring('Spear binding',(sx,sy,z),.019,.002,'leather','hand_r')

    import pyada_quality
    pyada_quality.build(g)

def set_segment(arm,name,start,end):
    pb=arm.pose.bones[name]; rest=pb.bone
    rot=(rest.tail_local-rest.head_local).rotation_difference(end-start)
    matrix=rot.to_matrix().to_4x4() @ rest.matrix_local; matrix.translation=start
    pb.matrix=matrix; bpy.context.view_layer.update()

def limb(arm,upper,lower,target,bend):
    up=arm.pose.bones[upper]; lo=arm.pose.bones[lower]
    parent=up.parent
    start=parent.matrix @ parent.bone.matrix_local.inverted() @ up.bone.head_local
    l1=up.bone.length; l2=lo.bone.length; delta=Vector(target)-start
    d=max(.0001,min(delta.length,l1+l2-.00001)); direction=delta.normalized()
    along=(l1*l1-l2*l2+d*d)/(2*d)
    bend=Vector(bend); bend=(bend-direction*bend.dot(direction)).normalized()
    joint=start+direction*along+bend*math.sqrt(max(0,l1*l1-along*along))
    set_segment(arm,upper,start,joint); set_segment(arm,lower,joint,start+direction*d)

def feet(arm,phase=None):
    for suffix,offset in [('l',0),('r',.5)]:
        name='foot_'+suffix; rest=arm.pose.bones[name].bone
        target=rest.head_local.copy()
        if phase is not None:
            p=(phase+offset)%1
            if p<.62: travel=-STRIDE*.31+STRIDE*p; lift=0
            else:
                t=(p-.62)/.38; travel=STRIDE*.31-STRIDE*.62*(t*t*(3-2*t)); lift=.072*math.sin(math.pi*t)**2
            target+=Vector((0,travel,lift))
        limb(arm,'leg_'+suffix,'shin_'+suffix,target,(0,-1,0))
        matrix=rest.matrix_local.copy(); matrix.translation=target
        arm.pose.bones[name].matrix=matrix; bpy.context.view_layer.update()

def pose(arm,clip,phase):
    p=arm.pose.bones; wave=math.sin(TAU*phase)
    if clip=='idle':
        p['body'].rotation_euler.x=.005*wave
        p['head'].rotation_euler.y=.009*math.sin(TAU*phase+.5)
        p['arm'].rotation_euler.x=.008*wave
        p['weapon'].rotation_euler.x=-.006*wave
    elif clip=='walk':
        p['body'].location.y=-.052+.008*math.cos(TAU*phase*2)
        p['body'].rotation_euler.y=.018*wave
        p['body'].rotation_euler.z=.022*wave
        bpy.context.view_layer.update(); feet(arm,phase)
        p['arm'].rotation_euler.x=-.055*wave
        p['weapon'].rotation_euler.x=.045*wave
        p['forearm_r'].rotation_euler.x=-.025*wave
        p['forearm_l'].rotation_euler.y=.025*wave
        p['head'].rotation_euler.y=-.012*wave
    elif clip in ['attack','threat']:
        # Guard -> lower spear -> draw back -> drive with hips -> recover.
        keys=[(0,0,0,0),(.18,.90,.04,-.025),(.30,1.0,.065,-.035),
              (.44,1.0,-.30,.055),(.53,1.0,-.30,.055),(.72,.95,-.06,0),(1,0,0,0)]
        for a,b in zip(keys,keys[1:]):
            if a[0]<=phase<=b[0]:
                t=(phase-a[0])/(b[0]-a[0]); t=t*t*(3-2*t)
                lower,push,lean=[a[i]*(1-t)+b[i]*t for i in range(1,4)]; break
        if clip=='threat': push*=.25; lean*=.25
        p['body'].location.y=-.025*lower
        p['body'].rotation_euler.x=lean
        p['body'].rotation_euler.y=-.09*lower
        bpy.context.view_layer.update(); feet(arm)
        wrist=Vector((.30-.24*lower,-.16+push,1.12+.045*lower))
        limb(arm,'weapon','forearm_r',wrist,(1,0,-.25))
        hand=p['hand_r']; matrix=hand.bone.matrix_local.copy()
        from mathutils import Matrix
        matrix=Matrix.Rotation(math.pi*.5*lower,4,'X') @ matrix
        matrix.translation=p['forearm_r'].tail; hand.matrix=matrix
        p['arm'].rotation_euler.x=-.18*lower
        p['forearm_l'].rotation_euler.z=-.10*lower
        p['head'].rotation_euler.x=-lean*.5
        bpy.context.view_layer.update()
    else: return False
    return True
