"""Study 10: continuous facial planes and anatomy-aware vertex-painted skin.

The face remains part of the existing Pyada's head bone, turban and silhouette.
Paint is stored on the mesh so it follows animation without extra texture reads.
"""
import math
import bpy

def gauss(value,centre,width):
    return math.exp(-((value-centre)/width)**2)

PROFILE=[(1.465,.032,.038,-.006),(1.49,.050,.054,-.004),
         (1.525,.068,.063,.002),(1.563,.078,.068,.005),
         (1.605,.076,.072,.008),(1.65,.075,.074,.010),
         (1.69,.064,.064,.012),(1.717,.035,.043,.012),(1.73,.003,.008,.012)]

def profile(z):
    for i in range(len(PROFILE)-1):
        b,c=PROFILE[i:i+2]
        if b[0]<=z<=c[0]:
            a=PROFILE[max(0,i-1)]; d=PROFILE[min(len(PROFILE)-1,i+2)]
            t=(z-b[0])/(c[0]-b[0])
            # Hermite tangents use the actual distance between the control rows.
            vals=[]
            for k in range(1,4):
                m0=(c[k]-a[k])/(c[0]-a[0])*(c[0]-b[0])
                m1=(d[k]-b[k])/(d[0]-b[0])*(c[0]-b[0])
                vals.append((2*t**3-3*t*t+1)*b[k]+(t**3-2*t*t+t)*m0+(-2*t**3+3*t*t)*c[k]+(t**3-t*t)*m1)
            return vals
    return PROFILE[-1][1:]

def front_relief(x,z):
    # Positive values move skin forward (-Y). Paired features stay subtle;
    # the nasal bridge is continuous with the forehead and mouth surface.
    relief=.014*gauss(x,0,.010)*gauss(z,1.596,.035)
    relief+=.027*gauss(x,0,.013)*gauss(z,1.565,.012)
    relief+=.004*gauss(x,0,.026)*gauss(z,1.535,.019)
    relief+=.004*gauss(x,0,.021)*gauss(z,1.515,.004)
    relief-=.0018*gauss(x,0,.024)*gauss(z,1.521,.0018)
    relief+=.004*gauss(x,0,.025)*gauss(z,1.492,.012)
    for sign in [-1,1]:
        relief-=.003*gauss(x,sign*.032,.015)*gauss(z,1.605,.010)
        relief+=.005*gauss(x,sign*.031,.020)*gauss(z,1.623,.008)
        relief+=.004*gauss(x,sign*.051,.019)*gauss(z,1.576,.019)
        relief+=.006*gauss(x,sign*.012,.005)*gauss(z,1.556,.005)
        relief-=.002*gauss(x,sign*.025,.005)*gauss(z,1.541,.012)
    return relief

def skin_y(x,z):
    rx,ry,cy=profile(z)
    front=math.sqrt(max(0,1-(x/rx)**2))
    return cy-ry*front-front**6*front_relief(x,z)

def build(g,mesh_part,tube,ell):
    materials=g['materials']
    for key,name,col,rough in [('sclera','LivingSclera',(.58,.55,.48),.36),
                               ('iris','LivingIris',(.07,.042,.020),.3)]:
        materials[key]=g['mat'](name,col)
        materials[key].node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value=rough
    # More samples around eyes, nose and lips; fewer under the turban.
    zs=[1.465+i*.0034 for i in range(57)]+[1.67,1.682,1.694,1.706,1.718,1.73]
    verts=[]; faces=[]; sides=76
    for z in zs:
        rx,ry,cy=profile(z)
        for i in range(sides):
            t=(i/sides*2-1)*math.pi
            a=math.copysign((abs(t)/math.pi)**1.32*math.pi,t)-math.pi/2
            x=rx*math.cos(a)
            y=cy+ry*math.sin(a)
            front=max(0,-math.sin(a))**6
            y-=front*front_relief(x,z)
            # Slight jaw asymmetry prevents a manufactured, perfectly mirrored face.
            x+=.0008*gauss(z,1.53,.032)*front
            verts.append((x,y,z))
    for row in range(len(zs)-1):
        for i in range(sides):
            a=row*sides+i; b=row*sides+(i+1)%sides
            faces.append((a,b,b+sides,a+sides))
    faces.extend([tuple(range(sides-1,-1,-1)),tuple((len(zs)-1)*sides+i for i in range(sides))])
    mesh_part(g,'Continuous soldier facial anatomy',verts,faces,'skin','head')
    for sign in [-1,1]:
        ell('Shaped ear',(sign*.078,.005,1.585),(.011,.019,.030),'skin','head',segments=20)
        # A folded helix and an inset concha replace the earlier raised inner-ear bump.
        pts=[]
        for i in range(17):
            a=-.45+i*math.pi*1.55/16
            pts.append((sign*(.081+.005*math.cos(a)),.001-.012*math.cos(a),1.585+.023*math.sin(a)))
        tube('Ear helix fold',pts,[.0022]*17,'skin','head',sides=6)
        ell('Ear concha',(sign*.085,-.007,1.581),(.0025,.005,.011),'skin','head',segments=12)
        # Smaller, warmer eyes with visible lids and brown irises.
        ell('Eye sclera',(sign*.031,-.058,1.604),(.012,.006,.0048),'sclera','head',segments=20)
        ell('Brown iris',(sign*.031,-.064,1.604),(.0038,.0008,.0038),'iris','head',segments=20)
        ell('Eye pupil',(sign*.031,-.0648,1.604),(.0019,.0005,.0025),'natural_eye','head',segments=16)
        for upper in [True,False]:
            pts=[]
            for i in range(13):
                t=i/12; x=sign*(.020+.023*t)
                z=1.604+(.0038 if upper else -.0030)*math.sin(t*math.pi)
                pts.append((x,skin_y(x,z)-.0020,z))
            tube('Sculpted eyelid',pts,[.0014 if upper else .0010]*13,'skin','head',sides=6)
        # Short individual strands soften the brows and moustache at close range.
        for i in range(11):
            t=i/10; x=sign*(.019+.027*t); z=1.621+.003*math.sin(t*math.pi)
            endx=x+sign*.003; endz=z+.0025
            tube('Brow hair',[(x,skin_y(x,z)-.0006,z),(endx,skin_y(endx,endz)-.0006,endz)], [.00075,.00025],'hair','head',sides=4)
        for i in range(18):
            t=i/17; x=sign*(.003+.024*t); z=1.540-.006*t
            endx=x+sign*.002; endz=z-.0035
            tube('Moustache hair',[(x,skin_y(x,z)-.0006,z),(endx,skin_y(endx,endz)-.0006,endz)], [.00065,.0002],'hair','head',sides=4)
        # Small nostril rims; most of their definition comes from the painted recess.
        tube('Nostril rim',[(sign*.008,-.085,1.555),(sign*.012,-.081,1.553),(sign*.016,-.075,1.555)], [.0011,.0013,.0008],'skin','head',sides=6)

def skin_color(co,name,clean_shaven=False):
    x,y,z=co; rgb=[1.,1.,1.]; rough=.52
    def blend(target,weight):
        nonlocal rgb
        weight=max(0,min(1,weight))
        rgb=[a*(1-weight)+b*weight for a,b in zip(rgb,target)]
    if z>1.43 and abs(x)<.11:
        front=max(0,min(1,(-y-.015)/.04))
        cheek=sum(gauss(x,s*.047,.027) for s in [-1,1])*gauss(z,1.566,.025)*front
        nose=gauss(x,0,.021)*gauss(z,1.572,.034)*front
        lips=gauss(x,0,.023)*gauss(z,1.518,.006)*front
        beard=gauss(x,0,.068)*gauss(z,1.501,.028)*front
        eyes=sum(gauss(x,s*.032,.018) for s in [-1,1])*gauss(z,1.597,.012)*front
        blend((1.03,.91,.88),cheek*.65)
        blend((1.02,.90,.85),nose*.6)
        blend((.78,.66,.65),lips*.80)
        if not clean_shaven: blend((.82,.85,.86),beard*.58)
        moustache=gauss(x,0,.026)*gauss(z,1.536,.0045)*front
        if not clean_shaven: blend((.56,.53,.49),moustache*.7)
        blend((.88,.88,.90),eyes*.58)
        # Tiny nostril recesses and mouth line, painted on the actual anatomy.
        nostril=sum(gauss(x,s*.010,.0035) for s in [-1,1])*gauss(z,1.553,.0025)*front
        blend((.45,.42,.40),nostril*.7)
        blend((.62,.56,.54),gauss(x,0,.022)*gauss(z,1.521,.0016)*front*.60)
        forehead=gauss(z,1.64,.022)*front
        rough=.52+beard*.15+cheek*.04-forehead*.18-nose*.12
        if 'ear' in name.lower(): blend((1.04,.87,.82),.65); rough=.57
    elif z<1.2:
        blend((1.03,.93,.88),.35)
        rough=.62
    # Low-amplitude pigmentation, never large stone-like patches.
    grain=.009*math.sin(x*1741+y*1293+z*853)+.005*math.sin(x*317+z*631)
    rgb=[min(1.0,max(.35,v+grain)) for v in rgb]
    return (*rgb,max(.15,min(.85,rough)))

def paint(parts,materials):
    for ob,bone in parts:
        attr=ob.data.color_attributes.new(name='SkinPaint',type='FLOAT_COLOR',domain='POINT')
        ob.data.color_attributes.active_color=attr
        ob.data.color_attributes.render_color_index=0
        skin=any(m.name.startswith('LivingSkin') for m in ob.data.materials)
        for i,v in enumerate(ob.data.vertices):
            sample=v.co.copy()
            # The Pawn face was reshaped; pigment must follow the same anatomy.
            if skin and bone=='head' and 'neck' not in ob.name.lower() and sample.z>1.468:
                sample.x/=1.075;sample.z=1.60+(sample.z-1.60)/.94
            attr.data[i].color=skin_color(sample,ob.name) if skin else (1,1,1,1)
    # Declare the vertex colour in the source material so glTF exports COLOR_0.
    mat=materials['skin']; nodes=mat.node_tree.nodes; links=mat.node_tree.links
    color=nodes.new('ShaderNodeVertexColor'); color.layer_name='SkinPaint'
    mix=nodes.new('ShaderNodeMixRGB'); mix.blend_type='MULTIPLY'; mix.inputs[0].default_value=1
    mix.inputs[1].default_value=mat.diffuse_color
    links.new(color.outputs['Color'],mix.inputs[2])
    links.new(mix.outputs[0],nodes.get('Principled BSDF').inputs['Base Color'])
