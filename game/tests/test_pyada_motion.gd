extends SceneTree
const Main=preload("res://scripts/main.gd")
const Motion=preload("res://scripts/pyada_motion.gd")
const Rig=preload("res://scripts/haathi_motion.gd")
var failures=0
var app

func check(ok: bool,label: String) -> void:
	if ok: print("PASS ",label)
	else: failures+=1; push_error("FAIL "+label)

func _initialize() -> void:
	call_deferred("run")

func skin_paint(node: Node,result: Dictionary) -> void:
	if node is MeshInstance3D:
		for surface in range(node.mesh.get_surface_count()):
			var material=node.mesh.surface_get_material(surface)
			if material and material.resource_name.begins_with("LivingSkin"):
				var colors=node.mesh.surface_get_arrays(surface)[Mesh.ARRAY_COLOR]
				if colors==null: continue
				for color in colors:
					result.count+=1
					result.warmth=maxf(result.warmth,color.r-color.g)
					result.rough_min=minf(result.rough_min,color.a)
					result.rough_max=maxf(result.rough_max,color.a)
	for child in node.get_children(): skin_paint(child,result)

func run() -> void:
	app=Main.new(); app.intro_enabled=false; root.add_child(app)
	await process_frame
	app._pyada_study()
	var pawn: Node3D=app.pieces[11]
	var paint={"count":0,"warmth":0.0,"rough_min":1.0,"rough_max":0.0}
	skin_paint(pawn,paint)
	print("SKIN_PAINT_IMPORT ",paint)
	check(paint.count>1000 and paint.warmth>.04,"Anatomical skin pigmentation survives GLB export and Godot import")
	check(paint.rough_max-paint.rough_min>.08,"Skin roughness mask survives import independently of pigment")
	check(is_equal_approx(app._living_material("infantry_skin",false).get_shader_parameter("skin_paint_amount"),1.0) and is_zero_approx(app._living_material("hide",false).get_shader_parameter("skin_paint_amount")),"Skin paint is enabled only on the refined infantry skin")
	var target: Vector3=app._square_pos(20)
	var state=Motion.travel_state(pawn,target,1.0)
	var rig: Dictionary=state.rig
	check(rig.bones.has("hand_r") and rig.bones.has("foot_l") and rig.bones.has("foot_r"),"Refined Pyada hand and articulated feet survive GLB import")
	var initial_fen=app.game.fen()
	Motion.travel_frame(0,pawn,state)
	check(is_equal_approx(pawn.rotation.y,app._opponent_king_yaw("P",11)),"Pyada begins facing the opposing king")
	Motion.travel_frame(.08,pawn,state)
	var planted: Dictionary=Motion.feet(rig)
	check(planted.r.origin.distance_to(state.start_feet.r.origin)<.003,"Pyada supporting foot stays planted during turn")
	check(planted.l.origin.y>state.start_feet.l.origin.y+.02,"Pyada turning foot lifts")
	Motion.travel_frame(state.duration,pawn,state)
	var final_feet=Motion.feet(rig); var resting_feet=Motion.feet(rig,true)
	check(pawn.position.is_equal_approx(target) and final_feet.l.origin.distance_to(resting_feet.l.origin)<.003 and final_feet.r.origin.distance_to(resting_feet.r.origin)<.003,"Pyada arrives with both feet settled")
	check(app.game.fen()==initial_fen,"Procedural infantry motion never edits chess rules")
	# Measure a support foot across two samples of the real imported Blender walk.
	pawn.position=Vector3.ZERO; pawn.rotation.y=0
	Motion.sample(rig,.10); var first=Motion.feet(rig).l.origin
	pawn.position.z=.05*Motion.STRIDE; Motion.sample(rig,.15)
	var second=Motion.feet(rig).l.origin
	check(first.distance_to(second)<.003,"Imported walk matches root distance without support-foot skating")
	app._pyada_study(); pawn=app.pieces[11]
	rig=Rig.bind_rig(pawn)
	var direction=(app._square_pos(20)-pawn.position).normalized()
	pawn.position=app._square_pos(20)-direction*1.12
	pawn.rotation.y=atan2(direction.x,direction.z)
	var tip_local: Vector3=rig.rest.hand_r.affine_inverse()*Vector3(.331,2.18,.188)
	for name in rig.player.get_animation_list():
		if str(name).ends_with("attack"):
			rig.player.play(name,0); rig.player.pause(); rig.player.seek(.44,true); break
	var tip: Vector3=rig.skeleton.global_transform*(rig.skeleton.get_bone_global_pose(rig.bones.hand_r)*tip_local)
	var delta: Vector3=tip-app._square_pos(20)
	var side=Vector3(-direction.z,0,direction.x)
	check(absf(delta.dot(direction))<.15 and absf(delta.dot(side))<.13 and delta.y>.60 and delta.y<.90,"Spear thrust reaches defender torso at the configured staging distance")
	app._pyada_study(); app.cinematic=true; app._make_move(11,20)
	await create_timer(.3).timeout
	app._skip(); await create_timer(.7).timeout
	check(not app.busy and app.game.history.size()==1 and app.pieces.has(20) and not app.pieces.has(11),"Skipping refined infantry capture commits exactly once")
	app._undo()
	check(app.game.board[11]=="P" and app.game.board[20]=="p" and app.pieces.size()==4,"Undo restores both refined infantry pieces")
	print("PYADA_MOTION_TESTS_COMPLETE failures=",failures)
	quit(failures)
