extends SceneTree
const Rig=preload("res://scripts/haathi_motion.gd")
const Queen=preload("res://scripts/queen_rig_repair.gd")
const Grip=preload("res://scripts/grip_pose.gd")
const Infantry=preload("res://scripts/infantry_capture.gd")
var failures:=0
func _initialize():call_deferred("run")
func check(ok:bool,message:String):
 if not ok:failures+=1;push_error(message)
func angle(a:Basis,b:Basis)->float:
 var q=(a.inverse()*b).orthonormalized().get_rotation_quaternion()
 return minf(q.get_angle(),TAU-q.get_angle())
func run():
 var app=load("res://scripts/main.gd").new();app.intro_enabled=false;root.add_child(app);await process_frame
 for role in ["P","p","Q","q"]:
  var piece=app._piece(role,27);var sk=Rig.find_skeleton(piece);var player=Rig.find_player(piece);var previous={};var worst_wrist=0.0;var worst_step=0.0
  player.play("attack",0);player.pause()
  for frame in 181:
   player.seek(player.current_animation_length*frame/180.0,true);sk.force_update_all_bone_transforms()
   for side in (["l","r"] if role.to_lower()=="q" else ["r"]):
    var f=sk.find_bone("forearm_"+side);var h=sk.find_bone("hand_"+side)
    var neutral=sk.get_bone_global_pose(f).basis*sk.get_bone_global_rest(f).basis.inverse()*sk.get_bone_global_rest(h).basis
    worst_wrist=maxf(worst_wrist,angle(neutral,sk.get_bone_global_pose(h).basis))
    for bone in [f,h]:
     var pose=sk.get_bone_global_pose(bone).basis
     if previous.has(bone):worst_step=maxf(worst_step,angle(previous[bone],pose))
     previous[bone]=pose
  check(worst_wrist<=Grip.MAX_WRIST+.001,role+" bounded wrist bend throughout attack")
  check(worst_step<deg_to_rad(12),role+" continuous arm rotations without an elbow/palm flip")
  if role.to_lower()=="p":
   var mesh:MeshInstance3D
   for candidate in piece.find_children("*","MeshInstance3D",true,false):
    if candidate.skin:mesh=candidate;break
   var arrays=mesh.mesh.surface_get_arrays(0);var v=arrays[Mesh.ARRAY_VERTEX];var bones=arrays[Mesh.ARRAY_BONES];var weights=arrays[Mesh.ARRAY_WEIGHTS];var stride=bones.size()/v.size();var hand_bind=-1
   for i in mesh.skin.get_bind_count():
    if str(mesh.skin.get_bind_name(i))=="hand_r":hand_bind=i
   var fingers=[];var shaft=[]
   for part in mesh.get_meta("articulation_report").surfaces[0].rigid_parts:
    if part.name=="palm":fingers=part.vertices
    if part.name=="spear":shaft=part.vertices
   check(fingers.size()>250 and shaft.size()>300,role+" probes include the actual closed fist and spear")
   for i in fingers:
    var influence=0.0
    for k in stride:
     if bones[i*stride+k]==hand_bind:influence+=weights[i*stride+k]
    check(influence>.999,role+" fingertips follow the spear hand rather than the sleeve")
   var low=shaft[0];var high=shaft[0]
   for i in shaft:
    if v[i].y<v[low].y:low=i
    if v[i].y>v[high].y:high=i
   var victim=app._piece("p" if role=="P" else "P",28);piece.rotation=Vector3.ZERO;piece.position=Infantry.staging(piece,victim,Vector3.BACK);var state=Infantry.state(piece,victim,Vector3.BACK)
   Infantry.frame(Infantry.CONTACT,piece,victim,state);sk.force_update_all_bone_transforms()
   var posed=sk.get_bone_global_pose(sk.find_bone("hand_r"))*mesh.skin.get_bind_pose(hand_bind)
   var direction=(posed*v[high]-posed*v[low]).normalized()
   var tip=sk.to_global(posed*v[high]);var separation=tip-victim.position;separation.y=0
   check(separation.length()<.005,role+" actual spear tip reaches the enemy at played contact")
   check(absf(direction.y)<.40 and direction.z>.8,role+" spear reaches its forward thrust at the played impact")
   # Finger / shaft separation is invariant on the actual skinned surface.
   for i in fingers:
    check(absf((posed*v[i]).distance_to(posed*v[high])-v[i].distance_to(v[high]))<.001,role+" closed grip stays attached at contact")
   victim.queue_free()
  else:
   var string=piece.get_node("BowString");var arrow=piece.get_node("QueenArrow")
   for time in [.5,.65,.75,.80]:
    player.play("attack",0);player.pause();player.seek(time,true);string.align();arrow.align_arrow()
    var left=sk.get_bone_global_pose(sk.find_bone("hand_l"));var right=sk.get_bone_global_pose(sk.find_bone("hand_r"))
    var finger=sk.to_global(right*Queen.DRAW_CONTACT)
    check(finger.distance_to(string.points[1])<.001,role+" drawing fingers meet the visible nock")
    check(arrow.global_position.distance_to(string.points[1])<.001,role+" arrow tail sits on the string")
    check(left.basis.y.dot(Vector3.UP)>.97,role+" bow stays upright during draw")
   player.seek(.95,true);string.align()
   var released=sk.to_global(sk.get_bone_global_pose(sk.find_bone("hand_r"))*Queen.DRAW_CONTACT)
   check(released.distance_to(string.points[1])>.03,role+" release hand stays back as the string snaps forward")
   player.seek(.80,true);arrow.align_arrow()
   var projectile=Node3D.new();app.world.add_child(projectile)
   var start=arrow.nock_position;var target=start+Vector3(3,-.4,2)
   piece.set_meta("arrow_target",target);arrow.align_arrow();app._arrow_frame(0,projectile,start,target)
   check(projectile.global_position.distance_to(arrow.global_position)<.001 and angle(projectile.global_basis,arrow.global_basis)<.001,role+" released projectile starts at the held arrow pose")
   app._arrow_frame(1,projectile,start,target)
   check(projectile.to_global(Vector3.UP*.53).distance_to(target)<.001,role+" arrow tip reaches the target, rather than its center")
   projectile.queue_free()
  print("GRIP ",role," max wrist=",rad_to_deg(worst_wrist)," max rotation step=",rad_to_deg(worst_step))
  app._freeze_piece(piece);check(not player.is_playing(),role+" returns to paused idle");piece.queue_free();await process_frame
 # Exercise the actual travel -> facing -> strike path, not just a stored clip.
 app.cinematic=false
 for case in [["w",28,35,"P"],["b",35,28,"p"]]:
  app.game=load("res://scripts/chess_rules.gd").new("4k3/8/8/3p4/4P3/8/8/4K3 "+case[0]+" - - 0 1");app._sync_pieces();app._update_ui()
  var attacker=app.pieces[case[1]];var victim=app.pieces[case[2]];var observed=false;var start=Time.get_ticks_msec()
  app._make_move(case[1],case[2])
  while app.busy and Time.get_ticks_msec()-start<20000:
   if is_instance_valid(victim) and attacker.get_meta("capture_phase","")=="contact":
    var tip:Vector3=preload("res://scripts/court_rig_repair.gd").spear_tip(attacker);var difference=tip-victim.position;difference.y=0
    check(difference.length()<.025,case[3]+" played capture turns to put the spear on the enemy");observed=true
   await process_frame
  check(observed and not app.busy,case[3]+" actual contact completes")
  check(app.game.board[case[2]]==case[3],case[3]+" capture preserves the legal chess result")
 # A portrait capture camera must not sit inside the foreground royal tent.
 var tent:Node3D
 for candidate in app.battlefield.get_children():
  if candidate.has_meta("camera_bounds") and candidate.position.distance_to(Vector3(0,-.44,11))<.1:tent=candidate
 check(is_instance_valid(tent),"foreground royal pavilion exists")
 app.camera.position=Vector3(0,2,11);app.camera.look_at(Vector3(1,.9,2.5));app._update_court_visibility()
 check(not tent.visible,"foreground tent is cut away when it blocks the capture camera")
 app.camera.position=app.board_camera;app.camera.look_at(app.board_look);app._update_court_visibility()
 check(tent.visible,"overview restores the camp pavilion")
 app.queue_free();await process_frame
 print("GRIP_CONSTRAINTS failures=",failures);quit(failures)
