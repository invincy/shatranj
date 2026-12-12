extends RefCounted
## Semantic weapon bindings plus seam-continuous skinning for the court sculpts.
## Repair once, cache per source mesh, and keep the original sculpt/UVs intact.
const Repair=preload("res://scripts/court_rig_repair.gd")
static var cache:Dictionary={}
static var bake_mode:=false
static var generated:Dictionary={}
static var baked:Dictionary={}
static var loaded:=false
const BINDINGS="res://assets/court/skin_bindings.res"
static func _signature(src:ArrayMesh,skin:Skin,role:String)->String:
 var hash=HashingContext.new();hash.start(HashingContext.HASH_SHA256);hash.update(role.to_utf8_buffer())
 for i in skin.get_bind_count():hash.update(str(skin.get_bind_name(i)).to_utf8_buffer())
 for surface in src.get_surface_count():
  var a=src.surface_get_arrays(surface)
  for slot in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_INDEX,Mesh.ARRAY_BONES,Mesh.ARRAY_WEIGHTS]:hash.update(a[slot].to_byte_array())
 return role+":"+hash.finish().hex_encode()
static func _database()->Dictionary:
 if not loaded:
  loaded=true
  if ResourceLoader.exists(BINDINGS):
   var resource=load(BINDINGS)
   if resource.get_meta("format",0)==1:
    baked=bytes_to_var(resource.get_meta("data").decompress(resource.get_meta("raw_size"),FileAccess.COMPRESSION_ZSTD))
 return baked
static func _restore(src:ArrayMesh,data:Dictionary)->ArrayMesh:
 var mesh=ArrayMesh.new()
 for surface in src.get_surface_count():
  var a=src.surface_get_arrays(surface);a[Mesh.ARRAY_BONES]=data.arrays[surface].bones;a[Mesh.ARRAY_WEIGHTS]=data.arrays[surface].weights
  var stride=a[Mesh.ARRAY_BONES].size()/a[Mesh.ARRAY_VERTEX].size();var flags=Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if stride==8 else 0
  mesh.add_surface_from_arrays(src.surface_get_primitive_type(surface),a,[],{},flags)
  mesh.surface_set_material(surface,src.surface_get_material(surface));mesh.surface_set_name(surface,src.surface_get_name(surface))
 return mesh
static func apply(root:Node,role:String)->void:
 if root is MeshInstance3D and root.skin and root.mesh is ArrayMesh:_repair(root,role)
 for child in root.get_children():apply(child,role)
static func _repair(node:MeshInstance3D,role:String)->void:
 if node.has_meta("articulation_report"):return
 var key=str(node.mesh.get_instance_id())+":"+role
 if cache.has(key):
  node.mesh=cache[key].mesh;node.set_meta("articulation_report",cache[key].report);node.set_meta("binding_source",cache[key].source);return
 var src:ArrayMesh=node.mesh
 var signature=_signature(src,node.skin,role)
 if not bake_mode and _database().has(signature):
  var data:Dictionary=baked[signature];node.mesh=_restore(src,data)
  node.set_meta("articulation_report",data.report);node.set_meta("binding_source","baked")
  cache[key]={"mesh":node.mesh,"report":data.report,"source":"baked"};return
 var dst=ArrayMesh.new();var report={"role":role,"rigid_parts":[],"cloth_vertices":0,"surfaces":[]}
 var body=Repair._binding(node.skin,"body")
 if body<0:return
 for surface in src.get_surface_count():
  var a=src.surface_get_arrays(surface);var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var b:PackedInt32Array=a[Mesh.ARRAY_BONES];var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS];var idx:PackedInt32Array=a[Mesh.ARRAY_INDEX]
  if v.is_empty() or b.is_empty():return
  var stride=b.size()/v.size();var fixed={};var rigid=[]
  var hand=Repair._binding(node.skin,"hand_r");var weapon=Repair._binding(node.skin,"weapon")
  var arm=Repair._binding(node.skin,"arm");var forearm=Repair._binding(node.skin,"forearm_r")
  var groups=Repair._components(v,idx)
  if role=="pyada":
   for group in groups.values():
    var bounds=_bounds(v,group);var span:Vector3=bounds[1]-bounds[0]
    if span.y>1.45 and span.x<.20 and span.z<.32:
     _lock(b,w,stride,group,hand,fixed);rigid.append({"name":"spear","bone":"hand_r","vertices":group})
   var tip:Vector3=node.get_meta("court_repair_report",{}).get("spear_tip",Vector3(-.40,1.76,.10))
   var joints=preload("res://scripts/court_arm_fit.gd").pawn_joints(tip)
   var shoulder:Vector3=joints.weapon;var elbow:Vector3=joints.forearm_r;var wrist:Vector3=joints.hand_r
   for i in v.size():
    if fixed.has(i):continue
    var p=v[i]
    # Remove the donor's arm chain from the coat, then skin the actual bent
    # sleeve around its shoulder/elbow/wrist. A height cutoff cannot separate
    # a hanging rear sleeve from the spear hand on both team sculpts.
    for k in stride:
     if b[i*stride+k] in [weapon,forearm,hand]:b[i*stride+k]=body;report.cloth_vertices+=1
    var u=clampf((p-shoulder).dot(elbow-shoulder)/(elbow-shoulder).length_squared(),0,1)
    var f=clampf((p-elbow).dot(wrist-elbow)/(wrist-elbow).length_squared(),0,1)
    var du=p.distance_to(shoulder.lerp(elbow,u));var df=p.distance_to(elbow.lerp(wrist,f))
    var mask=1.0-Repair._smooth((minf(du,df)-.075)/.065)
    if mask<.001:continue
    var lower=Repair._smooth((du-df+.025)/.05)
    var hw=lower*Repair._smooth((f-.30)/.70)
    if p.y>1.10:hw=maxf(hw,1.0-Repair._smooth((p.distance_to(wrist)-.055)/.045))
    hw*=Repair._smooth((p.y-1.08)/.06)
    var uw=(1.0-lower)*(1.0-Repair._smooth((u-.20)/.80));uw=minf(uw,1.0-hw)
    b[i*stride]=body;w[i*stride]=1.0-mask
    b[i*stride+1]=weapon;w[i*stride+1]=uw*mask
    b[i*stride+2]=forearm;w[i*stride+2]=(1.0-uw-hw)*mask
    b[i*stride+3]=hand;w[i*stride+3]=hw*mask
   var palm=[]
   for i in v.size():
    var p=v[i]
    var fist=(p.x<-.32 and p.y>1.075 and p.y<1.225 and p.z>.018) if tip.x<-.42 else (p.x<-.30 and p.y>1.165 and p.y<1.31 and p.z>.13)
    if not fixed.has(i) and fist:
     Repair._set_weights(b,w,i,stride,hand);fixed[i]=true;palm.append(i)
   rigid.append({"name":"palm","bone":"hand_r","vertices":palm})
  elif role=="raja":
   var cut=PackedInt32Array()
   for k in range(0,idx.size(),3):
    if v[idx[k]].y<.62 and v[idx[k+1]].y<.62 and v[idx[k+2]].y<.62:cut.append_array(idx.slice(k,k+3))
   for group in Repair._components(v,cut).values():
    if group.size()<500:continue
    var bounds=_bounds(v,group)
    if bounds[0].y<.25 and bounds[1].z>.30 and bounds[1].x<0:
     _lock(b,w,stride,group,hand,fixed);rigid.append({"name":"sword","bone":"hand_r","vertices":group})
   for group in groups.values():
    var bounds=_bounds(v,group);var span:Vector3=bounds[1]-bounds[0]
    if bounds[0].x>.15 and span.y>.28 and span.y<.40 and span.z>.20:
     _lock(b,w,stride,group,Repair._binding(node.skin,"hand_l"),fixed);rigid.append({"name":"shield","bone":"hand_l","vertices":group})
   var arm_cut=PackedInt32Array()
   for k in range(0,idx.size(),3):
    if v[idx[k]].y<.80 and v[idx[k+1]].y<.80 and v[idx[k+2]].y<.80:arm_cut.append_array(idx.slice(k,k+3))
   var sword_arm={}
   for group in Repair._components(v,arm_cut).values():
    if group.size()<800:continue
    var bounds=_bounds(v,group)
    if bounds[1].x<0 and bounds[0].y<.25 and bounds[1].z>.30:
     for i in group:sword_arm[i]=true
   for i in v.size():
    if fixed.has(i):continue
    var p=v[i]
    if sword_arm.has(i):
     var hw=1.0-Repair._smooth((p.y-.60)/.10);var uw=Repair._smooth((p.y-.72)/.08)
     b[i*stride]=hand;w[i*stride]=hw
     b[i*stride+1]=weapon;w[i*stride+1]=uw*(1.0-hw)
     b[i*stride+2]=forearm;w[i*stride+2]=(1.0-uw)*(1.0-hw)
     b[i*stride+3]=body;w[i*stride+3]=0.0
    if p.y<.57 or (p.z<-.09 and p.y<.78):
     for k in stride:
      if b[i*stride+k] in [weapon,forearm,hand,arm,Repair._binding(node.skin,"forearm_l"),Repair._binding(node.skin,"hand_l")]:b[i*stride+k]=body;report.cloth_vertices+=1
  elif role in ["ghoda","oont"]:
   var shoulder=Vector3(-.18,1.52,.005) if role=="ghoda" else Vector3(.055,1.59,-.16)
   var palm=Vector3(-.425,1.40,.32) if role=="ghoda" else Vector3(.265,1.51,-.205)
   var axis=palm-shoulder;var blade=[]
   for i in v.size():
    var p=v[i];var along=(p-shoulder).dot(axis)/axis.length_squared();var distance=(p-shoulder-axis*clampf(along,0,1)).length()
    var held=(role=="ghoda" and p.y>1.25 and p.x<-.27 and p.z>.20 and (along>1.05 or p.distance_to(palm)<.08)) or (role=="oont" and p.x>.19 and p.distance_to(palm)<.065)
    if held:
     Repair._set_weights(b,w,i,stride,weapon);fixed[i]=true;blade.append(i)
    else:
     var sleeve=(1.0-Repair._smooth((distance-.05)/.15))*Repair._smooth(along/.45)
     # Rider cloth, horse/camel neck and tack never follow the weapon bone.
     for k in stride:
      if b[i*stride+k] in [weapon,arm]:b[i*stride+k]=body
     if sleeve>.001:
      var dominant=b[i*stride];Repair._set_weights(b,w,i,stride,dominant,weapon,sleeve)
   if not blade.is_empty():rigid.append({"name":"sword" if role=="ghoda" else "grip","bone":"weapon","vertices":blade})
  elif role=="haathi":
   var joints=[Repair._binding(node.skin,"head"),Repair._binding(node.skin,"trunk0"),Repair._binding(node.skin,"trunk1"),Repair._binding(node.skin,"trunk2"),Repair._binding(node.skin,"trunk3")]
   for i in v.size():
    var p=v[i]
    if p.z<.47 or p.y>1.10:continue
    var level=clampf((1.10-p.y)/.26,0,3.999)
    var first=mini(3,int(level));Repair._set_weights(b,w,i,stride,joints[first],joints[first+1],level-first)
  _smooth(v,idx,b,w,stride,node.skin.get_bind_count(),fixed)
  a[Mesh.ARRAY_BONES]=b;a[Mesh.ARRAY_WEIGHTS]=w
  var flags=Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if stride==8 else 0
  dst.add_surface_from_arrays(src.surface_get_primitive_type(surface),a,[],{},flags)
  dst.surface_set_material(surface,src.surface_get_material(surface));dst.surface_set_name(surface,src.surface_get_name(surface))
  report.rigid_parts.append_array(rigid);report.surfaces.append({"surface":surface,"rigid_parts":rigid})
 var arrays=[]
 for surface in dst.get_surface_count():
  var a=dst.surface_get_arrays(surface);arrays.append({"bones":a[Mesh.ARRAY_BONES],"weights":a[Mesh.ARRAY_WEIGHTS]})
 generated[signature]={"arrays":arrays,"report":report}
 node.mesh=dst;node.set_meta("articulation_report",report);node.set_meta("binding_source","generated");cache[key]={"mesh":dst,"report":report,"source":"generated"}
static func _bounds(v:PackedVector3Array,group:Array)->Array:
 var lo=v[group[0]];var hi=lo
 for i in group:lo=lo.min(v[i]);hi=hi.max(v[i])
 return [lo,hi]
static func _lock(b:PackedInt32Array,w:PackedFloat32Array,stride:int,group:Array,bone:int,fixed:Dictionary)->void:
 for i in group:Repair._set_weights(b,w,i,stride,bone);fixed[i]=true
static func _smooth(v:PackedVector3Array,idx:PackedInt32Array,b:PackedInt32Array,w:PackedFloat32Array,stride:int,count:int,fixed:Dictionary)->void:
 var positions={};var representative=PackedInt32Array();representative.resize(v.size())
 for i in v.size():
  var key=Vector3i(roundi(v[i].x*100000),roundi(v[i].y*100000),roundi(v[i].z*100000))
  if not positions.has(key):positions[key]=i
  representative[i]=positions[key]
 var neighbors={};var original={};var values={};var pinned={}
 for i in positions.values():
  var weights=PackedFloat32Array();weights.resize(count)
  for k in stride:weights[b[i*stride+k]]+=w[i*stride+k]
  original[i]=weights;values[i]=weights;neighbors[i]={}
 for i in fixed:pinned[representative[i]]=true
 for k in range(0,idx.size(),3):
  var triangle=[representative[idx[k]],representative[idx[k+1]],representative[idx[k+2]]]
  for a in triangle:
   for c in triangle:
    if a!=c:neighbors[a][c]=true
 # Keep the interior of rigidly weighted anatomy (face, torso, feet) fixed.
 for i in positions.values():
  var bone=_largest(values[i]);var rigid=values[i][bone]>.999
  for neighbor in neighbors[i]:rigid=rigid and values[neighbor][bone]>.999
  if rigid:pinned[i]=true
 for iteration in 14:
  var next={}
  for i in positions.values():
   if pinned.has(i) or neighbors[i].is_empty():next[i]=values[i];continue
   var weights=PackedFloat32Array();weights.resize(count)
   var total=0.0
   for neighbor in neighbors[i]:
    var factor=1.0/maxf(.005,v[i].distance_to(v[neighbor]));total+=factor
    for channel in count:weights[channel]+=values[neighbor][channel]*factor
   for channel in count:weights[channel]=weights[channel]/total*.92+original[i][channel]*.08
   next[i]=weights
  values=next
 for i in v.size():
  if fixed.has(i):continue
  var weights:PackedFloat32Array=values[representative[i]].duplicate();var total=0.0
  for k in stride:
   var bone=_largest(weights);b[i*stride+k]=bone;w[i*stride+k]=weights[bone];total+=weights[bone];weights[bone]=-1.0
  for k in stride:w[i*stride+k]/=total

static func _largest(values:PackedFloat32Array)->int:
 var best=0
 for i in range(1,values.size()):
  if values[i]>values[best]:best=i
 return best
