import sys, struct, json, io, copy
from pathlib import Path
import numpy as np
from scipy.spatial import cKDTree
from PIL import Image
project=Path(r'E:\Codex\2026-11-17\referenced-chatgpt-conversation-this-is-an\shatranj')
stage=Path(r'E:\workspace\shatranj')
royal=stage/'design/models/royal-study'
base=project/'design/models/orange/approved-set'
riders=stage/'design/models/orange/approved-set/corrections/rider-study'
game=stage/'playtest/game'
out=game/'assets/court'
out.mkdir(exist_ok=True)
roles=[
 ('pyada','pyada_stone',base.parent/'pawn/orange-pawn-original.glb',project/'design/models/green/pawn/green-pawn-fitted-study.glb',1.20,1.76),
 ('haathi','haathi_stone',base/'corrections/elephant.glb',royal/'Green-elephant.glb',1.599,1.41),
 ('oont','oont',riders/'camel.glb',royal/'Green-camel.glb',1.82,2.02),
 ('ghoda','ghoda',riders/'knight.glb',royal/'Green-horse.glb',1.74,1.88),
 ('rani','rani',base/'queen.glb',royal/'Green-queen-study.glb',1.52,1.09),
 ('raja','raja',royal/'Orange-king.glb',royal/'Green-king.glb',1.57,1.22)]
def load(f):
    data=f.read_bytes();n=struct.unpack_from('<I',data,12)[0]
    return json.loads(data[20:20+n]),data[28+n:]
def write(j,b,f):
    b+=bytes(-len(b)%4);j['buffers']=[{'byteLength':len(b)}]
    a=json.dumps(j,separators=(',',':')).encode();a+=b' '*(-len(a)%4)
    f.write_bytes(struct.pack('<4sII',b'glTF',2,28+len(a)+len(b))+struct.pack('<I4s',len(a),b'JSON')+a+struct.pack('<I4s',len(b),b'BIN\0')+b)
types={5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'}
widths={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
def arr(j,b,i):
    a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];dt=types[a['componentType']];w=widths[a['type']]
    return np.ndarray((a['count'],w),dt,b,v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',w*np.dtype(dt).itemsize),np.dtype(dt).itemsize))
def bind(role,template,source,side,height,rig_height):
    old,buf=load(project/'game/assets'/(template+'.glb'));art,tex=load(source)
    mirror=role in ('ghoda','pyada','raja','rani')
    if mirror:
        # Reflect the legacy skeleton to match the study's weapon hand. Reflect
        # rotation curves and inverse binds in the same coordinate system.
        buf=bytearray(buf)
        for node in old['nodes']:
            if 'translation' in node:node['translation'][0]*=-1
            if 'rotation' in node:
                for c in (1,2):node['rotation'][c]*=-1
        fixed=set()
        for anim in old['animations']:
            for channel in anim['channels']:
                key=anim['samplers'][channel['sampler']]['output'];path=channel['target']['path']
                if key in fixed or path not in ('translation','rotation'):continue
                values=arr(old,buf,key)
                if path=='rotation':values[:,1:3]*=-1
                else:values[:,0]*=-1
                fixed.add(key)
        mats=arr(old,buf,old['skins'][0]['inverseBindMatrices']).reshape(-1,4,4)
        mats[:,0,1:]*=-1;mats[:,1:,0]*=-1
    j={k:copy.deepcopy(old[k]) for k in ('asset','nodes','scenes','scene','skins','animations')}
    j.update(accessors=[],bufferViews=[],meshes=[],materials=[],images=[],textures=[])
    b=bytearray()
    def view(data):
        b.extend(bytes(-len(b)%4));ix=len(j['bufferViews'])
        j['bufferViews'].append(dict(buffer=0,byteOffset=len(b),byteLength=len(data)));b.extend(data);return ix
    def accessor(data,typ,shape):
        v=np.ascontiguousarray(data,dtype=types[typ]);a=dict(bufferView=view(v.tobytes()),componentType=typ,count=len(v),type=shape)
        if shape in ('VEC3','SCALAR'):a.update(min=v.min(0).reshape(-1).tolist(),max=v.max(0).reshape(-1).tolist())
        j['accessors'].append(a);return len(j['accessors'])-1
    cache={}
    def copyacc(i):
        if i not in cache:
            a=old['accessors'][i];cache[i]=accessor(arr(old,buf,i),a['componentType'],a['type'])
        return cache[i]
    for anim in j['animations']:
        for sp in anim['samplers']:
            for k in ('input','output'):sp[k]=copyacc(sp[k])
    # Add delayed upper-body motion over the existing foot-contact tracks.
    # Use the original quaternion curve as the baseline at every resampled key.
    from scipy.spatial.transform import Rotation, Slerp
    accents={
        'oont':{'head':('x',4.2,.16),'body':('z',3.6,.0),'neck':('x',3.0,.22)},
        'ghoda':{'head':('x',3.0,.17),'body':('x',3.8,.0),'neck':('x',3.4,.09)},
        'haathi':{'ear_l':('y',6.0,.15),'ear_r':('y',-6.0,.20),'head':('z',2.6,0),'trunk2':('x',4.2,.22)},
        'pyada':{'head':('z',1.7,.07),'body':('y',2.5,0)},
        'rani':{'mantle_tip':('x',4.0,.16),'head':('y',1.5,.08)},
        'raja':{'mantle_tip':('x',4.5,.18),'body':('y',2.0,0)}}
    for original,anim in zip(old['animations'],j['animations']):
        if anim['name']!='walk':continue
        for ch in original['channels']:
            target=ch['target'];name=old['nodes'][target['node']]['name']
            if target['path']!='rotation' or name not in accents[role]:continue
            axis,amp,lag=accents[role][name];sp=original['samplers'][ch['sampler']]
            t=arr(old,buf,sp['input']).ravel();q=arr(old,buf,sp['output'])
            ts=np.linspace(t[0],t[-1],max(31,len(t)));phase=(ts-ts[0])/(ts[-1]-ts[0])
            keys=Slerp(t,Rotation.from_quat(q))(ts)
            angle=amp*np.sin(phase*2*np.pi)*np.cos((phase-lag)*2*np.pi)
            result=(keys*Rotation.from_euler(axis,angle[:,None],degrees=True)).as_quat()
            anim['samplers'][ch['sampler']]={'input':accessor(ts[:,None],5126,'SCALAR'),'output':accessor(result,5126,'VEC4'),'interpolation':'LINEAR'}
    skin=j['skins'][0];skin['inverseBindMatrices']=copyacc(skin['inverseBindMatrices'])
    names=[old['nodes'][i]['name'] for i in skin['joints']]
    positions=[];weights=[]
    for p in old['meshes'][0]['primitives']:
        a=p['attributes'];pos=arr(old,buf,a['POSITION']);weight=np.zeros((len(pos),len(names)),np.float32)
        np.add.at(weight,(np.arange(len(pos))[:,None],arr(old,buf,a['JOINTS_0'])),arr(old,buf,a['WEIGHTS_0']))
        positions.append(pos);weights.append(weight)
    cloud=np.vstack(positions);donor=np.vstack(weights);cloud[:,0]*=(-1 if mirror else 1);tree=cKDTree(cloud)
    prims=[p for m in art['meshes'] if 'Shared' not in m.get('name','') for p in m['primitives'] if 'baseColorTexture' in art['materials'][p.get('material',0)].get('pbrMetallicRoughness',{})]
    allpos=np.vstack([arr(art,tex,p['attributes']['POSITION']) for p in prims])
    lo,hi=allpos.min(0),allpos.max(0);center=(lo+hi)*.5;center[1]=lo[1]
    if role in ('ghoda','oont','haathi'):
        feet=allpos[allpos[:,1]<lo[1]+.06];center[[0,2]]=np.median(feet[:,[0,2]],axis=0)
    newprims=[];colours={};lance=None
    for p in prims:
        a=p['attributes'];pos=(arr(art,tex,a['POSITION'])-center)*rig_height/(hi[1]-lo[1])
        d,nearest=tree.query(pos,k=12);mix=1/(d+.012)**3;mix/=mix.sum(1,keepdims=True);wt=(donor[nearest]*mix[:,:,None]).sum(1)
        # The transplanted head is a separate rigid mesh. Keep each eye, jaw and turban on one joint.
        if role in ['oont','ghoda'] and p is prims[-1] and len(prims)>1:
            wt[:]=0;wt[:,names.index('head')]=1
        if role in ['pyada','raja','rani']:
            top=pos[:,1]/rig_height;radius=np.abs(pos[:,0])/rig_height
            face=(top>(.78 if role=='pyada' else .80))&(radius<.14)
            wt[face]=0;wt[face,names.index('head')]=1
        # Keep projecting blades and shafts stiff through the strike.
        x,y,z=pos.T
        if role=='pyada':weapon=(x < -rig_height*.173)&(y>rig_height*.24) if side=='orange' else (x < -rig_height*.168)&(y>rig_height*.25)
        elif role=='oont':weapon=(x>rig_height*.145)&(y>rig_height*.52)
        elif role=='ghoda':weapon=(x< -rig_height*.115)&(z>rig_height*.12)&(y>rig_height*.76)
        else:weapon=np.zeros(len(x),bool)
        if role in ('oont','ghoda','pyada') and 'weapon' in names:
            from scipy.sparse import coo_matrix
            from scipy.sparse.csgraph import connected_components
            _,inv=np.unique(pos.round(5),axis=0,return_inverse=True)
            face=inv[arr(art,tex,p['indices']).reshape(-1,3)]
            e=np.vstack([face[:,[0,1]],face[:,[1,2]]])
            _,islands=connected_components(coo_matrix((np.ones(len(e)),e.T),shape=(inv.max()+1,inv.max()+1)),directed=False)
            labels=islands[inv]
            # Lock complete shafts/blades, including the lower half of the lance.
            if p is prims[0]:
                seed=np.argmax(np.where(weapon,y,-1e4))
                if weapon[seed]:
                    island=labels==labels[seed]
                    if island.sum()<len(pos)*.18:weapon|=island
            if role=='ghoda':
                wrist=np.array([-.445,1.40,.30]);blend=np.clip(1-np.linalg.norm((pos-wrist)/[.25,.24,.40],axis=1),0,1)
                wt*=1-blend[:,None];wt[:,names.index('weapon')]+=blend
        if role in ('ghoda','oont') and p is prims[0]:
            # Limit weapon rotation to the wielding arm and its actual weapon.
            # Reassign all borrowed arm weights on the cloak and horse trappings.
            joint=names.index('weapon')
            torso=names.index('body')
            arm=names.index('arm')
            wt[:,torso]+=wt[:,joint]+wt[:,arm]
            wt[:,[joint,arm]]=0
            tip=np.array([-.498744,1.88,.888348]) if role=='ghoda' else np.array([.303995,2.02,-.241552])
            shaft=labels==labels[np.linalg.norm(pos-tip,axis=1).argmin()]
            assert shaft.sum()<.2*len(pos)
            if role=='oont':
                # Slide the lance through its grip. This shortens the butt and gives
                # the forearm reach without asking the rider to swing backwards.
                top=pos[shaft][pos[shaft,1].argmax()]
                bottom=pos[shaft][pos[shaft,1].argmin()]
                advance=(top-bottom)/np.linalg.norm(top-bottom)*.42
                pos[shaft]+=advance
                print('LANCE_TIP',pos[shaft][pos[shaft,1].argmax()].tolist(),flush=True)
            shoulder=np.array([-.18,1.52,.005]) if role=='ghoda' else np.array([.055,1.59,-.16])
            palm=np.array([-.425,1.40,.32]) if role=='ghoda' else np.array([.26,1.25,-.11])
            axis=palm-shoulder
            along=np.clip(((pos-shoulder)@axis)/(axis@axis),0,1)
            distance=np.linalg.norm(pos-shoulder-along[:,None]*axis,axis=1)
            sleeve=np.clip((.135-distance)/.055,0,1)*np.clip(along/.4,0,1)
            sleeve[shaft]=1
            wt*=1-sleeve[:,None];wt[:,joint]+=sleeve
            weapon=shaft
            if role=='ghoda':
                cloth=(z<-.03)&(y>.55)&(y<1.54)&(~shaft)&(sleeve==0)
                wt[cloth]=0;wt[cloth,torso]=1
                assert not wt[cloth,joint].any()
        if weapon.any() and 'weapon' in names:
            wt[weapon]=0;wt[weapon,names.index('weapon')]=1
        order=np.argsort(wt,axis=1)[:,-4:][:,::-1];values=np.take_along_axis(wt,order,axis=1);values/=values.sum(1)[:,None]
        attrs={'POSITION':accessor(pos,5126,'VEC3'),'JOINTS_0':accessor(order,5121,'VEC4'),'WEIGHTS_0':accessor(values,5126,'VEC4')}
        for k in ['NORMAL','TEXCOORD_0']:
            aa=art['accessors'][a[k]];attrs[k]=accessor(arr(art,tex,a[k]),aa['componentType'],aa['type'])
        mi=p['material']
        if mi not in colours:
            mat=art['materials'][mi]['pbrMetallicRoughness'];ti=art['textures'][mat['baseColorTexture']['index']]['source'];v=art['bufferViews'][art['images'][ti]['bufferView']];offset=v.get('byteOffset',0)
            im=Image.open(io.BytesIO(tex[offset:offset+v['byteLength']])).convert('RGB');im.thumbnail((2048,2048),Image.Resampling.LANCZOS)
            stream=io.BytesIO();im.save(stream,'JPEG',quality=91,optimize=True)
            n=len(j['images']);j['images'].append({'bufferView':view(stream.getvalue()),'mimeType':'image/jpeg'});j['textures'].append({'source':n});colours[mi]=len(j['materials'])
            j['materials'].append({'name':'Court fabric and armour','emissiveTexture':{'index':n},'emissiveFactor':[.18,.18,.18],'doubleSided':True,'pbrMetallicRoughness':{'baseColorTexture':{'index':n},'metallicFactor':0,'roughnessFactor':.82}})
        ai=art['accessors'][p['indices']]
        newprims.append(dict(attributes=attrs,indices=accessor(arr(art,tex,p['indices']),ai['componentType'],'SCALAR'),material=colours[mi]))
        if role=='oont' and p is prims[0]:
            triangles=arr(art,tex,p['indices']).reshape(-1,3)
            take=shaft[triangles[:,0]]
            assert np.all(shaft[triangles]==take[:,None])
            newprims[-1]['indices']=accessor(triangles[~take].reshape(-1,1),ai['componentType'],'SCALAR')
            ids,compact=np.unique(triangles[take],return_inverse=True)
            lance=dict(attributes={'POSITION':accessor(pos[ids],5126,'VEC3'),'NORMAL':accessor(arr(art,tex,a['NORMAL'])[ids],5126,'VEC3'),'TEXCOORD_0':accessor(arr(art,tex,a['TEXCOORD_0'])[ids],5126,'VEC2')},indices=accessor(compact.reshape(-1,1),5123,'SCALAR'),material=colours[mi])
    j['meshes'].append(dict(name='Court figure',primitives=newprims))
    for n in j['nodes']:
        if n.get('mesh')==1: # retain the queen's rigged held-arrow prop
            pp=[]
            for pr in old['meshes'][1]['primitives']:
                m=copy.deepcopy(old['materials'][pr['material']]);idx=len(j['materials']);j['materials'].append(m)
                pp.append(dict(attributes={k:copyacc(v) for k,v in pr['attributes'].items()},indices=copyacc(pr['indices']),material=idx))
            j['meshes'].append(dict(name='RoyalHeldArrow',primitives=pp))
    # Put the feet at the top of the display base; roots carry authored offsets in some legacy rigs.
    root=j['nodes'][j['scenes'][j['scene']]['nodes'][0]];pass  # Preserve the armature-to-mesh bind transform.
    if lance is not None:
        root.setdefault('children',[]).append(len(j['nodes']))
        j['nodes'].append({'name':'CourtLance','mesh':len(j['meshes'])})
        j['meshes'].append({'name':'CourtLance','primitives':[lance]})
    write(j,b,out/(side+'_'+role+'.glb'))
for role,template,orange,green,height,righeight in roles:
    for side,src in [('orange',orange),('green',green)]:bind(role,template,src,side,height,righeight)
print('Twelve skinned variants exported.')

