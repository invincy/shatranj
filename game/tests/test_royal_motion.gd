extends SceneTree
const Main=preload("res://scripts/main.gd")
const Motion=preload("res://scripts/royal_motion.gd")
const Rig=preload("res://scripts/haathi_motion.gd")
var failures:=0
var app
func check(ok: bool,label: String) -> void:
	if ok: print("PASS ",label)
	else: failures+=1;push_error("FAIL "+label)
func _initialize() -> void: call_deferred("run")
func clock_for_progress(p: float) -> float:
	var a=0.0;var b=1.0
	for i in range(30):
		var m=(a+b)*.5
		if Rig.smooth(m)<p: a=m
		else: b=m
	return (a+b)*.5
func local_lengths(rig: Dictionary) -> float:
	var error=0.0
	for side in ["l","r"]:
		for link in [["leg_","shin_"],["shin_","foot_"]]:
			var rest: float=rig.rest[link[0]+side].origin.distance_to(rig.rest[link[1]+side].origin)
			var actual: float=rig.skeleton.get_bone_global_pose(rig.bones[link[0]+side]).origin.distance_to(rig.skeleton.get_bone_global_pose(rig.bones[link[1]+side]).origin)
			error=maxf(error,absf(rest-actual))
	return error
func run() -> void:
	app=Main.new();app.intro_enabled=false;root.add_child(app);await process_frame
	var all_metrics=[]
	for role in ["k","q"]:
		for black in [false,true]:
			app._mount_portrait(role,black)
			var node: Node3D=app.pieces[11];var rig=Rig.bind_rig(node)
			var label=role+(" emerald" if black else " saffron")
			check(rig.bones.has("shin_l") and rig.bones.has("foot_r"),label+" imports knees and ankles")
			check(rig.bones.has("skirt_l") and rig.bones.has("skirt_r"),label+" retains articulated coat panels")
			var fen=app.game.fen()
			var original=node.position;var yaw=node.rotation.y
			var max_slide=0.0;var max_reach=0.0;var max_length=0.0;var min_clearance=1.0;var max_flat=0.0;var max_hem_shift=0.0
			for angle in [PI/4,PI/2,-PI/2,PI]:
				for pair in range(ceili(absf(angle)/(PI/4))):
					for half in range(2):
						var prior={}
						for t in [.2,.4,.6,.8]:
							var p=(pair+(half+t)*.5)/ceili(absf(angle)/(PI/4))
							Motion.turn_frame(p,node,yaw,angle)
							var foot=Motion.feet(rig);var support="r" if half==0 else "l"
							if not prior.is_empty(): max_slide=maxf(max_slide,foot[support].origin.distance_to(prior[support].origin))
							prior=foot;max_reach=maxf(max_reach,node.get_meta("reach_excess",0.0));max_length=maxf(max_length,local_lengths(rig))
				Motion.turn_frame(1,node,yaw,angle)
				var actual=Motion.feet(rig);var resting=Motion.feet(rig,true)
				check(actual.l.origin.distance_to(resting.l.origin)<.001 and actual.r.origin.distance_to(resting.r.origin)<.001,label+" finishes stepped turn "+str(angle)+" on both feet")
			check(max_slide<.001,label+" support foot stays planted through turns")
			for distance in [.08,1.0,2.8,7.0]:
				node.position=original;node.rotation.y=yaw
				var target=original+Vector3(.6,0,.8)*distance
				var state=Motion.travel_state(node,target,app._travel_time(node,target,.35))
				var base=Motion.turned_feet(node,rig,yaw+state.angle)
				for step in range(state.steps):
					var prior={}
					for t in [.05,.25,.50,.75,.95]:
						var progress=(step+t)/state.steps
						var elapsed=state.turn_time+Motion.ANTICIPATION+state.walk_time*clock_for_progress(progress)
						Motion.travel_frame(elapsed,node,state)
						var foot=Motion.feet(rig);var support=Motion.FEET[1-step%2]
						if not prior.is_empty():max_slide=maxf(max_slide,foot[support].origin.distance_to(prior[support].origin))
						prior=foot
						for side in Motion.FEET:
							min_clearance=minf(min_clearance,foot[side].origin.y-base[side].origin.y)
							max_flat=maxf(max_flat,foot[side].basis.get_rotation_quaternion().angle_to(base[side].basis.get_rotation_quaternion()))
						max_length=maxf(max_length,local_lengths(rig))
						for side in Motion.FEET:
							var hem: Transform3D=rig.skeleton.get_bone_global_pose(rig.bones["skirt_"+side])
							max_hem_shift=maxf(max_hem_shift,absf(hem.origin.z-rig.rest["skirt_"+side].origin.z))
				Motion.travel_frame(state.duration,node,state)
				var final=Motion.feet(rig);var rest=Motion.feet(rig,true)
				check(node.position.distance_to(target)<.001 and final.l.origin.distance_to(rest.l.origin)<.001 and final.r.origin.distance_to(rest.r.origin)<.001,label+" arrives and plants both feet over distance "+str(distance))
				check(state.footfalls==state.turn_steps+state.steps,label+" footfall count matches landed steps")
				max_reach=maxf(max_reach,state.max_reach_excess)
			check(max_slide<.001,label+" walking stance does not slide")
			check(min_clearance>-.001 and max_flat<.001,label+" shoes remain above the board and level")
			check(max_reach<.0005 and max_length<.0005,label+" legs retain their length without unreachable targets")
			check(app.game.fen()==fen,label+" footwork never changes chess state")
			check(max_hem_shift<.12,label+" baked and runtime hem offsets do not double")
			var body: Transform3D=rig.skeleton.get_bone_global_pose(rig.bones.body)
			check(body.origin.distance_to(rig.rest.body.origin)<.001,label+" settlement restores torso rest height")
			var metrics={"variant":label,"max_support_slide":max_slide,"max_reach_excess":max_reach,"max_limb_error":max_length,"min_ankle_clearance":min_clearance,"max_shoe_angle":max_flat,"max_hem_shift":max_hem_shift}
			print("ROYAL_GAIT_METRICS ",JSON.stringify(metrics));all_metrics.append(metrics)
	var file=FileAccess.open("user://royal-gait21.json",FileAccess.WRITE);file.store_string(JSON.stringify(all_metrics,"  "));file.close()
	print("ROYAL_MOTION_TESTS_COMPLETE failures=",failures);quit(failures)
