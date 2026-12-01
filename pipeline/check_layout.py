import bpy, sys, math
from pathlib import Path
from mathutils import Matrix,Vector
from mathutils.bvhtree import BVHTree
import json,struct,numpy as np
court=Path(r'E:\workspace\shatranj\playtest\game\assets\court')
roles=['haathi','ghoda','oont','rani','raja','oont','ghoda','haathi']
scales=dict(pyada=1.2/1.76,haathi=1.599/1.41,oont=1.82/2.02,ghoda=1.74/1.88,rani=1.52/1.09,raja=1.57/1.22)
raw={}
for side in ['orange','green']:
    for role in scales:
        data=(court/(side+'_'+role+'.glb')).read_bytes();n=struct.unpack_from('<I',data,12)[0];j=json.loads(data[20:20+n]);b=data[28+n:]
        def acc(idx):
            a=j['accessors'][idx];v=j['bufferViews'][a['bufferView']];return np.frombuffer(b,{5126:'<f4',5123:'<u2',5125:'<u4'}[a['componentType']],a['count']*(3 if a['type']=='VEC3' else 1),v['byteOffset'])
        verts=[];tris=[]
        for p in j['meshes'][0]['primitives']:
            t=acc(p['indices']).reshape(-1,3).astype('int32')+len(verts);tris.extend(t.tolist());verts.extend(acc(p['attributes']['POSITION']).reshape(-1,3).tolist())
        raw[side,role]=(np.array(verts)*scales[role],tris)
for shift in [-.17]:
    trees={}; hits=[]
    for rank in [0,1,6,7]:
        side='orange' if rank<2 else 'green';sy=7 if rank<2 else 0
        for f,role in enumerate(roles if rank in (0,7) else ['pyada']*8):
            pos,tris=raw[side,role];p=pos.copy()
            if role=='haathi':p[:,2]+=shift
            if role=='ghoda':p[:,2]-=.08
            angle=math.atan2(4-f,rank-sy);co,si=math.cos(angle),math.sin(angle)
            x=p[:,0]*co+p[:,2]*si+f-3.5;z=-p[:,0]*si+p[:,2]*co+3.5-rank
            trees[(f,rank)]=BVHTree.FromPolygons(np.column_stack((x,p[:,1],z)).tolist(),tris,all_triangles=True)
    items=list(trees.items())
    for i,(a,v) in enumerate(items):
        for c,w in items[i+1:]:
            if max(abs(a[0]-c[0]),abs(a[1]-c[1]))<=1 and v.overlap(w):hits.append((a,c))
    print('CLEARANCE',shift,hits,flush=True)
    if not hits:break

