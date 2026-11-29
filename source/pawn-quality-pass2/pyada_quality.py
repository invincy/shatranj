"""Pawn quality pass: preserves the existing skeleton, grip and planted feet."""
import math, bpy
from mathutils import Vector

def build(g):
    import pyada_refinement as p
    bpy.context.view_layer.update()
    # A slightly broader, less elongated face; all facial features move together.
    for ob,bone in g['parts']:
        if bone!='head' or 'turban' in ob.name.lower() or 'neck' in ob.name.lower():continue
        matrix=ob.matrix_world.copy(); inverse=matrix.inverted()
        for vertex in ob.data.vertices:
            point=matrix @ vertex.co
            if point.z>1.46:
                point.x*=1.075
                point.z=1.60+(point.z-1.60)*.94
                vertex.co=inverse @ point
    tube,ell,ring=g['tube'],g['ell'],g['ring']
    # Sewn coat edges and restrained brass rivets read at close-up distance.
    for side in [-1,1]:
        points=[]
        for i in range(22):
            t=i/21;z=.75+t*.24
            points.append((side*(.17-.035*t),-.065-.024*t,z))
        tube('Coat reinforced side seam',points,[.0026]*22,'linen','body',sides=5)
    for row in range(5):
        z=1.095+row*.052
        for col in range(7):
            x=(col-3)*.044;y=-.124*math.sqrt(max(.1,1-(x/.205)**2))-.019
            verts=[(x+.0038,y,z+.018),(x-.0038,y,z+.018),(x,y+.0025,z+.018),(x,y-.0025,z+.018),(x,y,z+.0218),(x,y,z+.0142)]
            p.mesh_part(g,'Small hammered armour rivet',verts,[(0,2,4),(2,1,4),(1,3,4),(3,0,4),(2,0,5),(1,2,5),(3,1,5),(0,3,5)],'gold','body')
    # Soft waist wrap, a gathered knot, and a folded hanging end.
    p.loft(g,'Woven waist sash',[(.973,0,0,.158,.122),(.992,0,0,.159,.123),(1.009,0,0,.157,.121)],'cloth','body',.002,48)
    ell('Sash gathered knot',(.135,-.082,.992),(.025,.018,.024),'cloth','body',segments=16)
    p.ribbon(g,'Folded sash end',[(.135,-.092,.982),(.142,-.102,.93),(.13,-.107,.87),(.146,-.11,.81)],.045,'cloth','body')
    # Grip wrapping stays on the same rigid hand/weapon bone.
    points=[(.331+.0135*math.cos(i*math.tau/12),-.188+.0135*math.sin(i*math.tau/12),1.055+i*.0012) for i in range(97)]
    tube('Spear grip leather wrap',points,[.0018]*len(points),'leather','hand_r',sides=4)
    ring('Dhal inner engraved rim',(-.29,-.257,1.12),.157,.0018,'gold','forearm_l','y')

    # Break the cylindrical coat silhouette with hanging folds and a front vent.
    for ob,bone in list(g['parts']):
        name=ob.name.lower()
        if 'tailored overlapping battle coat' in name:
            for v in ob.data.vertices:
                z=v.co.z
                if z>=.99:continue
                fall=max(0,min(1,(.99-z)/.255))
                a=math.atan2(v.co.y-.005,v.co.x)
                fold=(.007*math.sin(a*7+.4)+.003*math.sin(a*11))*fall
                v.co.x+=math.cos(a)*fold
                v.co.y+=math.sin(a)*fold
                if v.co.y<-.07:
                    v.co.z+=.035*math.exp(-((v.co.x-.018)/.030)**2)*fall**4
        elif 'folded sash end' in name:
            # Cloth follows the right thigh gently instead of hanging rigidly.
            for i,v in enumerate(ob.data.vertices):
                weight=max(0,min(.35,(.98-v.co.z)*2))
                for joint,w in [('body',1-weight),('leg_r',weight)]:
                    group=ob.vertex_groups.get(joint) or ob.vertex_groups.new(name=joint)
                    group.add([i],w,'REPLACE')
            slot=g['parts'].index((ob,bone));g['parts'][slot]=(ob,None)
    # Slight asymmetry in the shield face avoids a perfectly manufactured disc.
    for ob,bone in g['parts']:
        if 'dhal forged face' not in ob.name.lower():continue
        for v in ob.data.vertices:
            x=v.co.x+.29;z=v.co.z-1.12;r=math.sqrt(x*x+z*z)
            if .065<r<.16:v.co.y+=.0018*math.sin(x*83+z*61)*math.sin(z*47)
