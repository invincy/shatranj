extends SceneTree
const Rig=preload("res://scripts/haathi_motion.gd")
func _initialize():call_deferred("run")
func figure(piece:Node)->MeshInstance3D:
 for mesh in piece.find_children("*","MeshInstance3D",true,false):
  if mesh.skin and mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()>10000:return mesh
 return null
func sample(mesh:MeshInstance3D,sk:Skeleton3D)->PackedVector3Array:
 sk.force_update_all_bone_transforms()
 var transforms=[]
 for i in mesh.skin.get_bind_count():
  transforms.append(sk.get_bone_global_pose(sk.find_bone(mesh.skin.get_bind_name(i)))*mesh.skin.get_bind_pose(i))
 var a=mesh.mesh.surface_get_arrays(0);var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var b:PackedInt32Array=a[Mesh.ARRAY_BONES];var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
 var result=PackedVector3Array();result.resize(v.size());var stride=b.size()/v.size()
 for i in v.size():
  var p=Vector3.ZERO
  for k in stride:p+=(transforms[b[i*stride+k]]*v[i])*w[i*stride+k]
  result[i]=p
 return result
func run():
 var app=load("res://scripts/main.gd").new();app.intro_enabled=false;root.add_child(app);await process_frame
 for role in ["Q","q"]:
  var piece=app._piece(role,27);var mesh=figure(piece);var sk:Skeleton3D=Rig.find_skeleton(piece);var player:AnimationPlayer=Rig.find_player(piece)
  assert(piece.has_meta("queen_binding"),"queen uses fitted court rig")
  var report:Dictionary=piece.get_meta("queen_binding")
  assert(report.bow_vertices>1000 and report.string_vertices>40 and report.arm_vertices>500)
  var original=app.assets[("orange" if role=="Q" else "green")+"_rani"].instantiate();root.add_child(original)
  var source=figure(original);var a=mesh.mesh.surface_get_arrays(0);var old=source.mesh.surface_get_arrays(0)
  assert(a[Mesh.ARRAY_VERTEX]==old[Mesh.ARRAY_VERTEX],"keep original sculpt")
  assert(a[Mesh.ARRAY_TEX_UV]==old[Mesh.ARRAY_TEX_UV],"keep painted texture UVs")
  assert(old[Mesh.ARRAY_INDEX].size()-a[Mesh.ARRAY_INDEX].size()==report.string_indices_removed and report.string_indices_removed>0,"replace only the old string faces")
  var kept_triangles={};var current:PackedInt32Array=a[Mesh.ARRAY_INDEX];var previous:PackedInt32Array=old[Mesh.ARRAY_INDEX];var original_vertices:PackedVector3Array=old[Mesh.ARRAY_VERTEX]
  for k in range(0,current.size(),3):kept_triangles[Vector3i(current[k],current[k+1],current[k+2])]=true
  var removed_vertices={}
  for k in range(0,previous.size(),3):
   if kept_triangles.has(Vector3i(previous[k],previous[k+1],previous[k+2])):continue
   for j in 3:
    var id=previous[k+j];var point:Vector3=original_vertices[id]
    assert(point.x>.13 and point.x<.18 and point.z>0 and point.z<.025 and point.y>.29 and point.y<1.0,"body and solid bow faces must remain intact")
    removed_vertices[id]=true
  assert(removed_vertices.size()==report.string_vertices,"only the original thread is replaced")
  var weights:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS];var vertices:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var indices:PackedInt32Array=a[Mesh.ARRAY_INDEX];var stride=weights.size()/vertices.size()
  for i in vertices.size():
   var total=0.0
   for k in stride:assert(weights[i*stride+k]>=0.0);total+=weights[i*stride+k]
   assert(absf(total-1.0)<.001,"normalized repaired weights")
  # Compare actual CPU-skinned triangle edges throughout the clip. The donor
  # bindings stretched a 2.6 cm edge by over 40 cm at full draw.
  var edges=[];var seen={}
  for k in range(0,indices.size(),3):
   for pair in [Vector2i(indices[k],indices[k+1]),Vector2i(indices[k+1],indices[k+2]),Vector2i(indices[k+2],indices[k])]:
    var key=Vector2i(mini(pair.x,pair.y),maxi(pair.x,pair.y))
    if seen.has(key):continue
    seen[key]=true;edges.append([key,vertices[key.x].distance_to(vertices[key.y])])
  var tip=0;var heel=0;var nearest=INF
  for i in vertices.size():
   if vertices[i].x>.14 and vertices[i].y>vertices[tip].y:tip=i
   var distance=vertices[i].distance_to(Vector3(.15,.247,.02))
   if distance<nearest:nearest=distance;heel=i
  var bow_length=vertices[tip].distance_to(vertices[heel])
  for clip in player.get_animation_list():
   player.play(clip,0);player.pause()
   var worst=0.0
   for frame in 13:
    player.seek(player.get_animation(clip).length*frame/12.0,true)
    var posed=sample(mesh,sk)
    assert(absf(posed[tip].distance_to(posed[heel])-bow_length)<.001,"solid bow cannot stretch or fold")
    for edge in edges:
     worst=maxf(worst,posed[edge[0].x].distance_to(posed[edge[0].y])-edge[1])
    for side in ["l","r"]:
     var upper="arm" if side=="l" else "weapon";var elbow="forearm_"+side;var hand="hand_"+side
     var s=sk.get_bone_global_pose(sk.find_bone(upper)).origin;var e=sk.get_bone_global_pose(sk.find_bone(elbow)).origin;var h=sk.get_bone_global_pose(sk.find_bone(hand)).origin
     assert(absf(s.distance_to(e)-sk.get_bone_rest(sk.find_bone(elbow)).origin.length())<.001,"upper arm cannot stretch")
     assert(absf(e.distance_to(h)-sk.get_bone_rest(sk.find_bone(hand)).origin.length())<.001,"forearm cannot stretch")
   print("QUEEN deformation ",role," ",clip," max edge extension=",worst)
   assert(worst<.10,"queen mesh spike in "+str(clip))
  # Captured queens must use their own defeat pose rather than the pawn's
  # knee IK and spear-arm recoil, which stretched the gown by over 22 cm.
  var attacker=app._piece("r" if role=="Q" else "R",28)
  var reaction=preload("res://scripts/infantry_capture.gd").state(attacker,piece,Vector3.FORWARD)
  var hit_stretch=0.0
  for frame in 13:
   preload("res://scripts/mounted_motion.gd").defender_reaction(piece,reaction,frame/12.0)
   var posed=sample(mesh,sk)
   for edge in edges:hit_stretch=maxf(hit_stretch,posed[edge[0].x].distance_to(posed[edge[0].y])-edge[1])
  assert(hit_stretch<.10,"queen hit reaction cannot tear the gown")
  print("QUEEN hit ",role," max edge extension=",hit_stretch)
  attacker.queue_free()
  app._animate(piece,"attack");player.advance(.75);app._freeze_piece(piece)
  var idle=sample(mesh,sk)
  for i in vertices.size():assert(idle[i].distance_to(vertices[i]+Vector3(0,.22,0))<.015,"idle restores intact sculpt")
  var copy=app._piece(role,28);assert(figure(copy).mesh==mesh.mesh,"cache shared repaired mesh")
  assert(Rig.find_player(copy).get_animation("attack")==player.get_animation("attack"),"cache immutable animation data")
  copy.queue_free();original.queue_free();piece.queue_free();await process_frame
 assert("cull_disabled" in load("res://scripts/team_palette.gdshader").code,"preserve double-sided cloth")
 app.queue_free();await process_frame
 print("PASS both queens: intact sculpt, fitted limbs, bounded skinned deformation, normalized weights, idle reset and cached assets")
 quit()
