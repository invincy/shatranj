extends RefCounted
## Fit the court sculpt to its own shoulders, elbows and wrists. The donor
## queen has straight, wider arms; its nearest-point weights are not usable here.
const Repair=preload("res://scripts/court_rig_repair.gd")
const Rig=preload("res://scripts/haathi_motion.gd")
const Grip=preload("res://scripts/grip_pose.gd")
const STRING_OFFSET=Vector3(-.061,.061,-.058)
const DRAW_DIRECTION=Vector3(-0.724702747327,0,-0.689061628606)
const DRAW_CONTACT=Vector3(-.008,-.024,.008)
const JOINTS={
 "arm":Vector3(.148,.753,.018),"forearm_l":Vector3(.148,.637,.035),"hand_l":Vector3(.211,.649,.070),
 "weapon":Vector3(-.148,.753,.018),"forearm_r":Vector3(-.185,.610,.053),"hand_r":Vector3(-.205,.484,.072)}
static var cache:Dictionary={}
static func apply(root:Node)->void:
 var sk:Skeleton3D=Rig.find_skeleton(root)
 if not sk:return
 var mesh:MeshInstance3D
 for candidate in root.find_children("*","MeshInstance3D",true,false):
  if candidate.skin and candidate.mesh is ArrayMesh and candidate.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()>10000:mesh=candidate;break
 if not mesh:return
 var player:AnimationPlayer=Rig.find_player(root)
 var key=mesh.mesh.get_instance_id()
 if cache.has(key):
  var saved:Dictionary=cache[key]
  mesh.mesh=saved.mesh;mesh.skin=saved.skin
  for i in sk.get_bone_count():sk.set_bone_rest(i,saved.rest[i])
  player.remove_animation_library("");player.add_animation_library("",saved.library)
  sk.reset_bone_poses();root.set_meta("queen_binding",saved.report);return
 var old_rest=[]
 for i in sk.get_bone_count():old_rest.append(sk.get_bone_global_rest(i))
 var original_skin:Skin=mesh.skin
 var body_bind=Repair._binding(original_skin,"body")
 var mesh_to_skeleton:Transform3D=old_rest[sk.find_bone("body")]*original_skin.get_bind_pose(body_bind)
 var desired={}
 for side in ["l","r"]:
  var upper="arm" if side=="l" else "weapon"
  var elbow="forearm_"+side;var hand="hand_"+side
  var chain=Grip.rest(JOINTS[upper],JOINTS[elbow],JOINTS[hand])
  desired[upper]=chain.upper;desired[elbow]=chain.lower;desired[hand]=chain.hand
 # Parents precede children in the imported Skeleton3D.
 for i in sk.get_bone_count():
  var name=sk.get_bone_name(i)
  if not desired.has(name):continue
  var parent=sk.get_bone_parent(i)
  sk.set_bone_rest(i,sk.get_bone_global_rest(parent).affine_inverse()*mesh_to_skeleton*desired[name])
 var skin:Skin=original_skin.duplicate()
 for i in skin.get_bind_count():
  var bone=sk.find_bone(skin.get_bind_name(i))
  skin.set_bind_pose(i,sk.get_bone_global_rest(bone).affine_inverse()*old_rest[bone]*original_skin.get_bind_pose(i))
 mesh.skin=skin
 var report=_weights(mesh)
 var library:AnimationLibrary=player.get_animation_library("").duplicate(true)
 var controlled=JOINTS.keys()+["bow_draw","bow_string_lower","bow_string_upper"]
 for clip in library.get_animation_list():
  var anim:Animation=library.get_animation(clip)
  for i in range(anim.get_track_count()-1,-1,-1):
   if anim.track_get_path(i).get_subname_count()>0 and str(anim.track_get_path(i).get_subname(0)) in controlled:anim.remove_track(i)
  var frames=maxi(2,ceili(anim.length*30)+1)
  for name in controlled:
   var bone=sk.find_bone(name)
   var tracks=[]
   for type in [Animation.TYPE_POSITION_3D,Animation.TYPE_ROTATION_3D,Animation.TYPE_SCALE_3D]:
    var track=anim.add_track(type);anim.track_set_path(track,NodePath(str(player.get_node(player.root_node).get_path_to(sk))+":"+name));tracks.append(track)
   for frame in frames:
    var time=minf(anim.length,float(frame)/30)
    var lift=0.0;var draw=0.0
    if clip in ["attack","threat"]:
     lift=Repair._smooth(time/.48)*(1.0-Repair._smooth((time-1.08)/.46))
     draw=Repair._smooth((time-.36)/.38)*(1.0-Repair._smooth((time-.80)/.10))
    var release=Repair._smooth((time-.80)/.13) if clip in ["attack","threat"] else 0.0
    var poses=_arms(lift,draw,release)
    var pose:Transform3D=sk.get_bone_rest(bone)
    if desired.has(name):
     var global:Transform3D=mesh_to_skeleton*poses[name]
     var parent=sk.get_bone_parent(bone);var parent_name=sk.get_bone_name(parent)
     var parent_global:Transform3D=mesh_to_skeleton*poses[parent_name] if poses.has(parent_name) else sk.get_bone_global_rest(parent)
     pose=parent_global.affine_inverse()*global
    elif name=="bow_draw":pose.origin+=DRAW_DIRECTION*.035*draw
    anim.position_track_insert_key(tracks[0],time,pose.origin)
    anim.rotation_track_insert_key(tracks[1],time,pose.basis.get_rotation_quaternion())
    anim.scale_track_insert_key(tracks[2],time,Vector3.ONE)
 player.remove_animation_library("");player.add_animation_library("",library)
 sk.reset_bone_poses()
 var rests=[]
 for i in sk.get_bone_count():rests.append(sk.get_bone_rest(i))
 cache[key]={"mesh":mesh.mesh,"skin":skin,"rest":rests,"library":library,"report":report}
 root.set_meta("queen_binding",report)
static func _frame(a:Vector3,b:Vector3)->Transform3D:
 return Transform3D(Basis(Quaternion(Vector3.UP,(b-a).normalized())),a)
static func _arms(lift:float,draw:float,release:float=0.0)->Dictionary:
 var start:Vector3=JOINTS.hand_l-JOINTS.arm
 var finish=Vector3(.10,.815,.15)-JOINTS.arm
 # Lift along an arc, keeping the elbow out of a deep shoulder fold.
 var wrist:Vector3=JOINTS.arm+start.normalized().slerp(finish.normalized(),lift)*lerpf(start.length(),finish.length(),lift)
 var yaw=-atan2(-STRING_OFFSET.x,-STRING_OFFSET.z)*lift
 var left=Grip.solve(JOINTS.arm,JOINTS.forearm_l,JOINTS.hand_l,wrist,Basis(Vector3.UP,yaw))
 var hand_pull=maxf(draw,release*1.2)
 var nock:Vector3=left.hand*(STRING_OFFSET+DRAW_DIRECTION*.035*hand_pull)
 var contact:Vector3=(JOINTS.hand_r+DRAW_CONTACT).lerp(nock,lift)
 var pole=(JOINTS.forearm_r-JOINTS.weapon).lerp(Vector3(-.06,.03,.10),lift)
 var right=Grip.socket(JOINTS.weapon,JOINTS.forearm_r,JOINTS.hand_r,contact,DRAW_CONTACT,pole)
 return {"arm":left.upper,"forearm_l":left.lower,"hand_l":left.hand,"weapon":right.upper,"forearm_r":right.lower,"hand_r":right.hand}
static func _weights(node:MeshInstance3D)->Dictionary:
 var src:ArrayMesh=node.mesh;var dst=ArrayMesh.new();var report={"bow_vertices":0,"string_vertices":0,"arm_vertices":0}
 var body=Repair._binding(node.skin,"body");var hand=Repair._binding(node.skin,"hand_l");var draw=Repair._binding(node.skin,"bow_draw")
 var arms=[]
 for name in JOINTS:arms.append(Repair._binding(node.skin,name))
 for surface in src.get_surface_count():
  var a=src.surface_get_arrays(surface);var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var b:PackedInt32Array=a[Mesh.ARRAY_BONES];var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS];var indices:PackedInt32Array=a[Mesh.ARRAY_INDEX];var stride=b.size()/v.size()
  var props={}
  var old_string={}
  for group in Repair._components(v,indices).values():
   var lo:Vector3=v[group[0]];var hi=lo
   for i in group:lo=lo.min(v[i]);hi=hi.max(v[i])
   var span=hi-lo
   var bow=lo.x>.13 and span.y>.75 and span.x<.11 and span.z>.05 and span.z<.12
   var string=lo.x>.13 and span.y>.65 and span.x<.04 and span.z<.025
   if bow or string:
    for i in group:
     props[i]=true
     if string:old_string[i]=true
     var blend=1.0-absf((v[i].y-lo.y)/span.y*2.0-1.0) if string else 0.0
     Repair._set_weights(b,w,i,stride,hand,draw,blend)
     report["string_vertices" if string else "bow_vertices"]+=1
  # Below the shoulders, the sculpt's arms are separate triangle islands.
  # Flood those islands across UV seams so fingers and sleeve edges cannot
  # retain torso weights just because they lie outside a narrow bone capsule.
  var cut=PackedInt32Array()
  for k in range(0,indices.size(),3):
   if v[indices[k]].y<.72 and v[indices[k+1]].y<.72 and v[indices[k+2]].y<.72:
    cut.append_array(indices.slice(k,k+3))
  var limbs={}
  for group in Repair._components(v,cut).values():
   if group.size()<200:continue
   var lo:Vector3=v[group[0]];var hi=lo
   for index in group:lo=lo.min(v[index]);hi=hi.max(v[index])
   if (lo.x<-.23 and lo.y>.44 and hi.x<-.12) or (lo.x>.08 and lo.y>.64 and hi.x>.22 and hi.y<.72):
    for index in group:limbs[index]=true
  for i in v.size():
   if props.has(i):continue
   # Remove borrowed arm influences from cloth before fitting the real limbs.
   var removed=Repair._weight(b,w,i,stride,arms)
   for k in stride:
    if b[i*stride+k] in arms:b[i*stride+k]=body
   if removed>.001:Repair._set_weights(b,w,i,stride,body)
   var p=v[i]
   if p.y<.44 or p.y>.80:continue
   var side="l" if p.x>0 else "r";var upper="arm" if side=="l" else "weapon";var elbow="forearm_"+side;var wrist="hand_"+side
   var s:Vector3=JOINTS[upper];var e:Vector3=JOINTS[elbow];var h:Vector3=JOINTS[wrist]
   var u=clampf((p-s).dot(e-s)/(e-s).length_squared(),0,1);var f=clampf((p-e).dot(h-e)/(h-e).length_squared(),0,1)
   var du=p.distance_to(s.lerp(e,u));var df=p.distance_to(e.lerp(h,f));var near=minf(du,df)
   var mask=1.0-Repair._smooth((near-.035)/.025)
   # Shoulder seam fades into the cuirass; keep rear mantle on the torso.
   mask*=Repair._smooth((absf(p.x)-.105)/.045)
   if limbs.has(i):mask=1.0-Repair._smooth((-.015-p.z)/.035)
   if mask<.001:continue
   var hand_weight:float
   var upper_weight:float
   if side=="r":
    hand_weight=1.0-Repair._smooth((p.y-.51)/.065)
    upper_weight=Repair._smooth((p.y-.60)/.12)
   else:
    # The bow hand is bent upward beside the upper arm. Euclidean nearest
    # bone assignment jumps across those neighboring surfaces; use continuous
    # weights along the sculpt's sleeve and palm instead.
    hand_weight=Repair._smooth((p.x-.17)/.045)*(1.0-Repair._smooth((p.y-.72)/.045))
    upper_weight=Repair._smooth((p.y-.665)/.09)*(1.0-hand_weight)
   upper_weight=minf(upper_weight,1.0-hand_weight)
   b[i*stride]=Repair._binding(node.skin,upper);w[i*stride]=upper_weight*mask
   b[i*stride+1]=Repair._binding(node.skin,elbow);w[i*stride+1]=(1.0-upper_weight-hand_weight)*mask
   b[i*stride+2]=Repair._binding(node.skin,wrist);w[i*stride+2]=hand_weight*mask
   b[i*stride+3]=body;w[i*stride+3]=1.0-mask
   report.arm_vertices+=1
  for i in v.size():
   if props.has(i):continue
   if v[i].distance_to(Vector3(.207,.673,.055))<.066:
    Repair._set_weights(b,w,i,stride,hand);props[i]=true
   elif v[i].distance_to(Vector3(-.207,.478,.076))<.048:
    Repair._set_weights(b,w,i,stride,Repair._binding(node.skin,"hand_r"));props[i]=true
  _smooth_arms(v,indices,b,w,stride,node.skin,props)
  for i in v.size():
   var total=0.0
   for k in stride:total+=w[i*stride+k]
   for k in stride:w[i*stride+k]/=total
  # The sculpt's string has no vertex at the nock. Replace only its faces
  # with a two-segment string whose middle point follows the drawing hand.
  var kept=PackedInt32Array()
  for k in range(0,indices.size(),3):
   if old_string.has(indices[k]) and old_string.has(indices[k+1]) and old_string.has(indices[k+2]):continue
   kept.append_array(indices.slice(k,k+3))
  report["string_indices_removed"]=indices.size()-kept.size()
  a[Mesh.ARRAY_INDEX]=kept
  a[Mesh.ARRAY_BONES]=b;a[Mesh.ARRAY_WEIGHTS]=w
  dst.add_surface_from_arrays(src.surface_get_primitive_type(surface),a)
  dst.surface_set_material(surface,src.surface_get_material(surface));dst.surface_set_name(surface,src.surface_get_name(surface))
 node.mesh=dst
 return report

static func _smooth_arms(v:PackedVector3Array,indices:PackedInt32Array,b:PackedInt32Array,w:PackedFloat32Array,stride:int,skin:Skin,props:Dictionary)->void:
 # Blend across triangle adjacency, welding UV seams. The transplanted weights
 # otherwise put opposite sides of a sleeve seam on unrelated rigid joints.
 var positions={};var representative=PackedInt32Array();representative.resize(v.size())
 for i in v.size():
  var p=Vector3i(roundi(v[i].x*100000),roundi(v[i].y*100000),roundi(v[i].z*100000))
  if not positions.has(p):positions[p]=i
  representative[i]=positions[p]
 var neighbors={};var values={};var bindings={};var movable={}
 for i in positions.values():
  var p=v[i]
  if p.y<.43 or p.y>.81 or absf(p.x)<.10:continue
  var side="l" if p.x>0 else "r"
  var ids=[Repair._binding(skin,"body"),Repair._binding(skin,"arm" if side=="l" else "weapon"),Repair._binding(skin,"forearm_"+side),Repair._binding(skin,"hand_"+side)]
  var weights=PackedFloat32Array([0,0,0,0])
  for k in stride:
   var slot=ids.find(b[i*stride+k])
   if slot>=0:weights[slot]+=w[i*stride+k]
  var total=weights[0]+weights[1]+weights[2]+weights[3]
  if total<.99:continue
  values[i]=weights;bindings[i]=ids;neighbors[i]={}
  var anchored=props.has(i) or absf(p.x)<.135 or p.z<-.07 or p.y>.795
  var palm=(p.x<-.185 and p.y<.53 and p.z>.02) or (p.x>.20 and p.y>.64 and p.y<.72 and p.z>.035)
  if palm:values[i]=PackedFloat32Array([0,0,0,1]);anchored=true
  movable[i]=not anchored
 for k in range(0,indices.size(),3):
  var triangle=[representative[indices[k]],representative[indices[k+1]],representative[indices[k+2]]]
  for a in triangle:
   if not values.has(a):continue
   for c in triangle:
    if a!=c and values.has(c):neighbors[a][c]=true
 for iteration in 18:
  var next={}
  for i in values:
   if not movable[i] or neighbors[i].is_empty():next[i]=values[i];continue
   var weights:PackedFloat32Array=values[i].duplicate()
   for channel in 4:
    var mean=0.0
    for neighbor in neighbors[i]:mean+=values[neighbor][channel]
    weights[channel]=lerpf(weights[channel],mean/neighbors[i].size(),.65)
   next[i]=weights
  values=next
 for i in v.size():
  var r=representative[i]
  if not values.has(r) or props.has(i):continue
  for k in 4:b[i*stride+k]=bindings[r][k];w[i*stride+k]=values[r][k]
