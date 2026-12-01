extends RefCounted
## Presentation on the existing Pyada, with the refined Blender walk and foot rig.
const Rig=preload("res://scripts/haathi_motion.gd")
const STRIDE=.60*.78
const FEET=["l","r"]

static func feet(rig: Dictionary,rest: bool=false) -> Dictionary:
	var result={}
	for foot in FEET:
		var pose: Transform3D=rig.rest["foot_"+foot] if rest else rig.skeleton.get_bone_global_pose(rig.bones["foot_"+foot])
		result[foot]=rig.skeleton.global_transform*pose
	return result

static func sample(rig: Dictionary,seconds: float) -> void:
	var player: AnimationPlayer=rig.player
	for name in player.get_animation_list():
		if str(name).ends_with("walk"):
			if player.assigned_animation!=name: player.play(name,0)
			player.pause(); player.seek(fposmod(seconds,1.0),true)
			return

static func place_feet(rig: Dictionary,from: Dictionary,to: Dictionary,t: float) -> void:
	for i in range(2):
		var foot: String=FEET[i]
		var p=clampf(t*2-i,0,1)
		var pose: Transform3D=from[foot].interpolate_with(to[foot],Rig.smooth(p))
		pose.origin.y+=sin(p*PI)*.045
		Rig.place_foot(rig,foot,pose)

static func travel_state(node: Node3D,target: Vector3,duration: float) -> Dictionary:
	var rig=Rig.bind_rig(node); Rig.rest_pose(rig)
	var direction=target-node.position
	var angle=wrapf(atan2(direction.x,direction.z)-node.rotation.y,-PI,PI)
	var turn_time=.32 if absf(angle)>.035 else 0.0
	return {"rig":rig,"start":node.position,"target":target,"yaw":node.rotation.y,"angle":angle,
		"turn_time":turn_time,"walk_time":duration,"duration":turn_time+.28+duration+.30,
		"start_feet":feet(rig,true),"end_feet":{}}

static func travel_frame(elapsed: float,node: Node3D,state: Dictionary) -> void:
	if not is_instance_valid(node): return
	var rig: Dictionary=state.rig; var skeleton: Skeleton3D=rig.skeleton
	if elapsed<state.turn_time:
		var p=elapsed/state.turn_time
		node.rotation.y=state.yaw+state.angle
		var targets=feet(rig,true)
		node.rotation.y=state.yaw+state.angle*Rig.smooth(p)
		Rig.rest_pose(rig)
		var body: Transform3D=rig.rest.body; body.origin.y-=.025*sin(p*PI)
		skeleton.set_bone_global_pose(rig.bones.body,body)
		place_feet(rig,state.start_feet,targets,p)
		return
	node.rotation.y=state.yaw+state.angle
	var walking: float=elapsed-state.turn_time-.28
	if walking<0:
		var p=(walking+.28)/.28
		sample(rig,0)
		var targets=feet(rig)
		var body: Transform3D=skeleton.get_bone_global_pose(rig.bones.body)
		skeleton.set_bone_global_pose(rig.bones.body,rig.rest.body.interpolate_with(body,Rig.smooth(p)))
		place_feet(rig,feet(rig,true),targets,p)
	elif walking<=state.walk_time:
		var p=Rig.smooth(walking/state.walk_time)
		node.position=state.start.lerp(state.target,p)
		sample(rig,state.start.distance_to(state.target)*p/STRIDE)
	else:
		node.position=state.target
		if state.end_feet.is_empty():
			sample(rig,state.start.distance_to(state.target)/STRIDE)
			state.end_feet=feet(rig)
			state.end_body=skeleton.get_bone_global_pose(rig.bones.body)
		var p=clampf((walking-state.walk_time)/.30,0,1)
		Rig.rest_pose(rig)
		skeleton.set_bone_global_pose(rig.bones.body,state.end_body.interpolate_with(rig.rest.body,Rig.smooth(p)))
		place_feet(rig,state.end_feet,feet(rig,true),p)
