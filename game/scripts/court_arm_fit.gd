extends RefCounted
## Fit weapon and trunk pivots to the court sculpts, preserving rest geometry.
const Rig=preload("res://scripts/haathi_motion.gd")
const Grip=preload("res://scripts/grip_pose.gd")
const Repair=preload("res://scripts/court_rig_repair.gd")
static var cache:Dictionary={}
static func apply(root:Node3D,role:String)->void:
 var sk:Skeleton3D=Rig.find_skeleton(root);var player:AnimationPlayer=Rig.find_player(root)
 var mesh:MeshInstance3D
 for candidate in root.find_children("*","MeshInstance3D",true,false):
  if candidate.skin:mesh=candidate;break
 if not mesh:return
 var key=str(mesh.mesh.get_instance_id())+":"+role
 if cache.has(key):
  var stored:Dictionary=cache[key]
  mesh.skin=stored.skin
  for i in sk.get_bone_count():sk.set_bone_rest(i,stored.rest[i])
  player.remove_animation_library("");player.add_animation_library("",stored.library);sk.reset_bone_poses();root.set_meta("court_arm_fit",role);return
 var old=[];var baseline=[]
 for i in sk.get_bone_count():old.append(sk.get_bone_global_rest(i))
 player.play("idle",0);player.pause();player.seek(0,true)
 for i in sk.get_bone_count():baseline.append(sk.get_bone_pose(i))
 var skin:Skin=mesh.skin;var body=sk.find_bone("body")
 var conversion:Transform3D=old[body]*skin.get_bind_pose(Repair._binding(skin,"body"))
 var joints={}
 if role=="pyada":
  var spear:Dictionary=mesh.get_meta("court_repair_report",{})
  var tip:Vector3=spear.get("spear_tip",Vector3(-.40,1.76,.10))
  joints=pawn_joints(tip)
 elif role=="raja":
  joints={"weapon":Vector3(-.15,.85,-.11),"forearm_r":Vector3(-.225,.73,-.04),"hand_r":Vector3(-.245,.60,.030)}
 elif role=="oont":
  joints={"weapon":Vector3(.055,1.59,-.16),"forearm_r":Vector3(.265,1.51,-.205),"hand_r":Vector3(.265,1.51,-.205)}
 elif role=="ghoda":
  joints={"weapon":Vector3(-.18,1.52,.005),"forearm_r":Vector3(-.425,1.40,.32),"hand_r":Vector3(-.425,1.40,.32)}
 var fitted={}
 if role=="haathi":
  var points=[Vector3(-.03,1.06,.66),Vector3(-.03,.80,.68),Vector3(-.03,.52,.65),Vector3(-.03,.24,.59),Vector3(-.03,.18,.53)]
  for i in 4:fitted["trunk"+str(i)]=_frame(points[i],points[i+1])
 else:fitted["weapon"]=_frame(joints.weapon,joints.forearm_r)
 if role in ["pyada","raja"]:
  fitted["forearm_r"]=_frame(joints.forearm_r,joints.hand_r);fitted["hand_r"]=Transform3D(Basis.IDENTITY,joints.hand_r)
 if role=="pyada":
  var chain=Grip.rest(joints.weapon,joints.forearm_r,joints.hand_r)
  fitted={"weapon":chain.upper,"forearm_r":chain.lower,"hand_r":chain.hand}
 for i in sk.get_bone_count():
  var name=sk.get_bone_name(i)
  if fitted.has(name):sk.set_bone_rest(i,sk.get_bone_global_rest(sk.get_bone_parent(i)).affine_inverse()*conversion*fitted[name])
 var repaired:Skin=skin.duplicate()
 for i in repaired.get_bind_count():
  var bone=sk.find_bone(repaired.get_bind_name(i));repaired.set_bind_pose(i,sk.get_bone_global_rest(bone).affine_inverse()*old[bone]*skin.get_bind_pose(i))
 mesh.skin=repaired
 var library:AnimationLibrary=player.get_animation_library("").duplicate(true)
 for clip in library.get_animation_list():
  var anim:Animation=library.get_animation(clip)
  if role in ["pyada","raja"] and clip in ["attack","threat","victory"]:
   # The old torso lunge compensated for the donor's arm pose. With fitted
   # arms it twists the spear back upright and drags the hem into the strike.
   for track in anim.get_track_count():
    var path=anim.track_get_path(track)
    if path.get_subname_count()==0 or str(path.get_subname(0))!="body":continue
    for keyframe in anim.track_get_key_count(track):
     var time=anim.track_get_key_time(track,keyframe)
     var rest=sk.get_bone_rest(body)
     if anim.track_get_type(track)==Animation.TYPE_POSITION_3D:anim.track_set_key_value(track,keyframe,rest.origin)
     elif anim.track_get_type(track)==Animation.TYPE_ROTATION_3D:
      var axis=Vector3.RIGHT if role=="pyada" else Vector3.UP
      anim.track_set_key_value(track,keyframe,rest.basis.get_rotation_quaternion()*Quaternion(axis,.04*sin(PI*time/anim.length)))
  for i in range(anim.get_track_count()-1,-1,-1):
   var path=anim.track_get_path(i)
   if path.get_subname_count()>0 and str(path.get_subname(0)) in fitted:anim.remove_track(i)
  for name in fitted:
   var bone=sk.find_bone(name);var tracks=[]
   for type in [Animation.TYPE_POSITION_3D,Animation.TYPE_ROTATION_3D,Animation.TYPE_SCALE_3D]:
    var track=anim.add_track(type);anim.track_set_path(track,NodePath(str(player.get_node(player.root_node).get_path_to(sk))+":"+name));tracks.append(track)
   for frame in ceili(anim.length*30)+1:
    var time=minf(anim.length,frame/30.0)
    var local:Transform3D
    if role in ["ghoda","oont","haathi"]:
     player.play(clip,0);player.pause();player.seek(time,true)
     local=sk.get_bone_rest(bone)*baseline[bone].affine_inverse()*sk.get_bone_pose(bone)
    else:
     var posed=_pose(joints,role,time/anim.length,clip)
     var global:Transform3D=conversion*posed[name];var parent=sk.get_bone_parent(bone);var parent_name=sk.get_bone_name(parent)
     var pg:Transform3D=conversion*posed[parent_name] if posed.has(parent_name) else sk.get_bone_global_rest(parent)
     local=pg.affine_inverse()*global
    anim.position_track_insert_key(tracks[0],time,local.origin);anim.rotation_track_insert_key(tracks[1],time,local.basis.get_rotation_quaternion());anim.scale_track_insert_key(tracks[2],time,Vector3.ONE)
 player.remove_animation_library("");player.add_animation_library("",library);sk.reset_bone_poses()
 var rests=[]
 for i in sk.get_bone_count():rests.append(sk.get_bone_rest(i))
 cache[key]={"skin":repaired,"library":library,"rest":rests};root.set_meta("court_arm_fit",role)
static func pawn_joints(tip:Vector3)->Dictionary:
 # The two pawns are distinct sculpts: the emerald fist is lower and farther back.
 if tip.x<-.42:
  return {"weapon":Vector3(-.26,1.26,-.11),"forearm_r":Vector3(-.36,1.02,-.15),"hand_r":Vector3(-.425,1.135,.02)}
 return {"weapon":Vector3(-.25,1.28,-.07),"forearm_r":Vector3(-.31,1.10,-.06),"hand_r":Vector3(-.39,1.215,.14)}
static func _frame(a:Vector3,b:Vector3)->Transform3D:
 return Transform3D(Basis(Quaternion(Vector3.UP,(b-a).normalized())),a)
static func _pose(joints:Dictionary,role:String,time:float,clip:String)->Dictionary:
 var shoulder:Vector3=joints.weapon;var elbow:Vector3=joints.forearm_r;var wrist:Vector3=joints.hand_r;var angle=0.0
 if clip in ["attack","threat","victory"]:
  var contact_phase=.44 if role=="pyada" else .50
  var wind=Repair._smooth(time/.20);var strike=Repair._smooth((time-.20)/(contact_phase-.20));var settle=1.0-Repair._smooth((time-.54)/.44)
  if role=="pyada":
   var ready:Vector3=joints.hand_r+Vector3(0,.04,-.06);var contact:Vector3=joints.hand_r+Vector3(0,-.055,.15)
   wrist=wrist.lerp(ready,wind).lerp(contact,strike).lerp(joints.hand_r,1.0-settle)
   angle=lerpf(-.12,1.30,strike)*wind*settle
  else:
   var ready=Vector3(-.28,.97,.02);var contact=Vector3(-.17,.70,.15)
   wrist=wrist.lerp(ready,wind).lerp(contact,strike).lerp(joints.hand_r,1.0-settle)
   angle=lerpf(-1.8,-.60,strike)*wind*settle
 if role=="pyada":
  var pose=Grip.solve(shoulder,joints.forearm_r,joints.hand_r,wrist,Basis(Vector3.RIGHT,angle))
  return {"weapon":pose.upper,"forearm_r":pose.lower,"hand_r":pose.hand}
 var l1=shoulder.distance_to(joints.forearm_r);var l2=joints.forearm_r.distance_to(joints.hand_r)
 var axis=(wrist-shoulder).normalized();var distance=clampf(wrist.distance_to(shoulder),absf(l1-l2)+.001,l1+l2-.001);wrist=shoulder+axis*distance
 var along=(l1*l1-l2*l2+distance*distance)/(2*distance);var bend=sqrt(maxf(0,l1*l1-along*along))
 var pole=joints.forearm_r-shoulder;pole=(pole-axis*pole.dot(axis)).normalized();elbow=shoulder+axis*along+pole*bend
 return {"weapon":_frame(shoulder,elbow),"forearm_r":_frame(elbow,wrist),"hand_r":Transform3D(Basis(Vector3.RIGHT,angle),wrist)}
