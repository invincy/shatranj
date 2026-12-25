extends SceneTree
const Rig=preload("res://scripts/haathi_motion.gd")
var failures:=0
func _initialize():call_deferred("run")
func check(ok:bool,message:String):
 if not ok:failures+=1;push_error(message)
func skin(mesh:MeshInstance3D,surface:int,sk:Skeleton3D)->PackedVector3Array:
 sk.force_update_all_bone_transforms()
 var transforms=[]
 for i in mesh.skin.get_bind_count():transforms.append(sk.get_bone_global_pose(sk.find_bone(mesh.skin.get_bind_name(i)))*mesh.skin.get_bind_pose(i))
 var a=mesh.mesh.surface_get_arrays(surface);var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var b:PackedInt32Array=a[Mesh.ARRAY_BONES];var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS];var stride=b.size()/v.size();var posed=PackedVector3Array();posed.resize(v.size())
 for i in v.size():
  var p=Vector3.ZERO
  for k in stride:p+=(transforms[b[i*stride+k]]*v[i])*w[i*stride+k]
  posed[i]=p
 return posed
func run():
 var app=load("res://scripts/main.gd").new();app.intro_enabled=false;root.add_child(app);await process_frame
 for role in ["P","p","R","r","B","b","N","n","K","k","Q","q"]:
  var piece=app._piece(role,27);var sk:Skeleton3D=Rig.find_skeleton(piece);var player:AnimationPlayer=Rig.find_player(piece);var datasets=[];var height=0.0
  for mesh in piece.find_children("*","MeshInstance3D",true,false):
   if not mesh.skin or not mesh.is_visible_in_tree():continue
   if role.to_lower()!="q":check(mesh.get_meta("binding_source","")=="baked",role+" must use precomputed verified bindings")
   var report:Dictionary=mesh.get_meta("articulation_report",{})
   for surface in mesh.mesh.get_surface_count():
    var a=mesh.mesh.surface_get_arrays(surface);var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var b:PackedInt32Array=a[Mesh.ARRAY_BONES];var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS];var idx:PackedInt32Array=a[Mesh.ARRAY_INDEX];var stride=b.size()/v.size()
    height=maxf(height,mesh.mesh.get_aabb().size.y)
    for i in v.size():
     var total=0.0
     for k in stride:check(w[i*stride+k]>=0.0,role+" negative weight");total+=w[i*stride+k]
     check(absf(total-1.0)<.001,role+" normalized skin weights")
    var edges=[];var seen={}
    for k in range(0,idx.size(),3):
     for pair in [Vector2i(idx[k],idx[k+1]),Vector2i(idx[k+1],idx[k+2]),Vector2i(idx[k+2],idx[k])]:
      var key=Vector2i(mini(pair.x,pair.y),maxi(pair.x,pair.y))
      if seen.has(key):continue
      seen[key]=true;edges.append([key,v[key.x].distance_to(v[key.y])])
    var parts=[]
    if not report.is_empty():
     for part in report.surfaces[surface].rigid_parts:
      var first=part.vertices[0];var furthest=first
      for i in part.vertices:
       if v[first].distance_to(v[i])>v[first].distance_to(v[furthest]):furthest=i
      parts.append({"a":first,"b":furthest,"length":v[first].distance_to(v[furthest]),"name":part.name,"rest":Vector3.ZERO,"travel":0.0})
    var grip_id=-1;var nearest=.075
    if role.to_lower()=="b":
     for i in v.size():
      var distance=v[i].distance_to(preload("res://scripts/mounted_motion.gd").GRIP)
      if distance<nearest:nearest=distance;grip_id=i
    datasets.append({"mesh":mesh,"surface":surface,"v":v,"edges":edges,"parts":parts,"grip_id":grip_id})
  for clip in player.get_animation_list():
   player.play(clip,0);player.pause();var worst=0.0
   for frame in 13:
    player.seek(player.get_animation(clip).length*frame/12.0,true)
    for data in datasets:
     var posed=skin(data.mesh,data.surface,sk)
     if data.grip_id>=0:
      piece.get_node("LanceAttachment").align()
      var grip=preload("res://scripts/mounted_motion.gd").GRIP
      check(sk.to_global(posed[data.grip_id]).distance_to(piece.find_child("CourtLance",true,false).to_global(grip))<.075,role+" lance follows the hand in "+str(clip))
     for edge in data.edges:worst=maxf(worst,posed[edge[0].x].distance_to(posed[edge[0].y])-edge[1])
     for part in data.parts:
      check(absf(posed[part.a].distance_to(posed[part.b])-part.length)<.001,role+" "+str(clip)+" rigid "+part.name)
      if frame==0:part.rest=posed[part.b]
      part.travel=maxf(part.travel,posed[part.b].distance_to(part.rest))
   check(worst<height*.12,role+" "+str(clip)+" tears or stretches the sculpt: "+str(worst))
   print("ARTICULATION ",role," ",clip," max edge extension=",worst)
  if role.to_lower()=="b":
   var has_hand=false
   for data in datasets:has_hand=has_hand or data.grip_id>=0
   check(has_hand,role+" grip probe reaches the actual hand, not the separate head surface")
  if role.to_lower() in ["p","k","n"]:
   var active=false
   for data in datasets:
    for part in data.parts:
     if part.name in ["spear","sword"]:active=active or part.travel>height*.12
   check(active,role+" weapon moves freely rather than remaining stuck to the cloth")
  if role==role.to_lower():
   for mesh in piece.find_children("*","MeshInstance3D",true,false):
    if mesh.skin and mesh.is_visible_in_tree():
     check(mesh.get_active_material(0) is ShaderMaterial,role+" receives emerald palette")
  if role.to_lower() in ["r","b"]:
   # Exercise the played pickup / lance choreography as well as stored clips.
   piece.rotation=Vector3.ZERO
   var defender=app._piece("P" if role==role.to_lower() else "p",28)
   defender.position=piece.position+Vector3.FORWARD*-1.0
   if role.to_lower()=="r":
    var capture=Rig.capture_state(piece,defender,true)
    var data:Dictionary=datasets[0];var tip_id=0;var nearest=INF
    for i in data.v.size():
     var distance=data.v[i].distance_to(Vector3(-.03,.18,.53))
     if distance<nearest:nearest=distance;tip_id=i
    for phase in [.30,.40,.55,.67]:
     Rig.capture_frame(phase,piece,defender,capture)
     var visible_tip=sk.to_global(skin(data.mesh,data.surface,sk)[tip_id])
     check(visible_tip.distance_to(Rig.trunk_tip(capture.rig))<.15,role+" visible trunk end follows its capture socket")
    check(capture.contact_error<.025,role+" fitted trunk reaches the actual capture")
   else:
    var Motion=preload("res://scripts/mounted_motion.gd")
    piece.position=Motion.staging(piece,defender,Vector3.BACK)
    check(piece.position.distance_to(defender.position)>.75,role+" mounted bases clear one another")
    var capture=Motion.capture_state(piece,defender,Vector3.BACK)
    var data:Dictionary=datasets[0];var grip_id=0;var nearest=INF
    for i in data.v.size():
     var distance=data.v[i].distance_to(Motion.GRIP)
     if distance<nearest:nearest=distance;grip_id=i
    for phase in [.0,.25,.44,.65,1.0]:
     Motion.capture_frame(phase,piece,defender,capture)
     var visible_hand=sk.to_global(skin(data.mesh,data.surface,sk)[grip_id])
     check(visible_hand.distance_to(capture.lance.to_global(capture.handle))<.075,role+" hand stays on the rigid lance")
    check(capture.contact_error<.025,role+" lance reaches the actual capture")
   defender.queue_free()
  var attacker=app._piece("R" if role==role.to_lower() else "r",28)
  var hit=preload("res://scripts/infantry_capture.gd").state(attacker,piece,Vector3.FORWARD);var worst_hit=0.0
  for frame in 9:
   preload("res://scripts/mounted_motion.gd").defender_reaction(piece,hit,frame/8.0)
   for data in datasets:
    var posed=skin(data.mesh,data.surface,sk)
    for edge in data.edges:worst_hit=maxf(worst_hit,posed[edge[0].x].distance_to(posed[edge[0].y])-edge[1])
  check(worst_hit<height*.15,role+" actual defender reaction must preserve the sculpt")
  print("ARTICULATION hit ",role," max edge extension=",worst_hit)
  app._freeze_piece(piece);check(not player.is_playing(),role+" settles to a paused idle")
  attacker.queue_free();piece.queue_free();await process_frame
 app.queue_free();await process_frame
 print("MODEL_ARTICULATION failures=",failures);quit(failures)
