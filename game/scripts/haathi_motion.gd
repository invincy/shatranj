extends RefCounted
## Presentation only. Operates on the existing 22-bone rig; never edits chess state.
const FEET=["hind_l","front_l","hind_r","front_r"]
const STRIDE=.60*.87
const TIP_LENGTH=.08602325

static func find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D: return node
	for child in node.get_children():
		var result=find_skeleton(child)
		if result: return result
	return null

static func find_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer: return node
	for child in node.get_children():
		var result=find_player(child)
		if result: return result
	return null

static func bind_rig(node: Node3D) -> Dictionary:
	if node.has_meta("motion_rig"): return node.get_meta("motion_rig")
	var skeleton=find_skeleton(node)
	var data={"skeleton":skeleton,"player":find_player(node),"rest":{},"bones":{}}
	for i in range(skeleton.get_bone_count()):
		var name=skeleton.get_bone_name(i)
		data.bones[name]=i; data.rest[name]=skeleton.get_bone_global_rest(i)
	node.set_meta("motion_rig",data)
	return data

static func smooth(t: float) -> float:
	t=clampf(t,0,1)
	return t*t*(3-2*t)

static func rest_pose(rig: Dictionary) -> void:
	rig.player.stop(true)
	rig.skeleton.reset_bone_poses()

static func sample_walk(rig: Dictionary, seconds: float, blend: float=1.0) -> void:
	var player: AnimationPlayer=rig.player
	for name in player.get_animation_list():
		if str(name).ends_with("walk"):
			if player.assigned_animation!=name: player.play(name,0)
			player.pause(); player.seek(fposmod(seconds,1.5),true)
			break
	if blend<.999:
		var skeleton: Skeleton3D=rig.skeleton
		for i in range(skeleton.get_bone_count()):
			var pose=skeleton.get_bone_pose(i)
			skeleton.set_bone_pose(i,skeleton.get_bone_rest(i).interpolate_with(pose,blend))

static func feet_world(rig: Dictionary) -> Dictionary:
	var result={}; var skeleton: Skeleton3D=rig.skeleton
	for foot in FEET:
		result[foot]=skeleton.global_transform*skeleton.get_bone_global_pose(rig.bones["foot_"+foot])
	return result

static func rest_feet(rig: Dictionary) -> Dictionary:
	var result={}
	for foot in FEET: result[foot]=rig.skeleton.global_transform*rig.rest["foot_"+foot]
	return result

static func set_segment(rig: Dictionary,name: String,start: Vector3,end: Vector3) -> void:
	var rest: Transform3D=rig.rest[name]
	var direction=(end-start).normalized()
	var rotation=Quaternion(rest.basis.y.normalized(),direction)
	rig.skeleton.set_bone_global_pose(rig.bones[name],Transform3D(Basis(rotation)*rest.basis,start))

static func place_foot(rig: Dictionary,suffix: String,world_pose: Transform3D) -> void:
	var skeleton: Skeleton3D=rig.skeleton
	var leg="leg_"+suffix; var shin="shin_"+suffix; var foot="foot_"+suffix
	var foot_pose=skeleton.global_transform.affine_inverse()*world_pose
	var hip: Vector3=skeleton.get_bone_global_pose(rig.bones[leg]).origin
	var knee: Vector3=rig.rest[shin].origin; var ankle: Vector3=rig.rest[foot].origin
	var l1: float=rig.rest[leg].origin.distance_to(knee); var l2=knee.distance_to(ankle)
	var delta=foot_pose.origin-hip; var direction=delta.normalized()
	var distance=clampf(delta.length(),.001,l1+l2-.0001)
	var along=(l1*l1-l2*l2+distance*distance)/(2*distance)
	var bend=Vector3(0,0,-1 if suffix.begins_with("front") else 1)
	bend=(bend-direction*bend.dot(direction)).normalized()
	var joint=hip+direction*along+bend*sqrt(maxf(0,l1*l1-along*along))
	set_segment(rig,leg,hip,joint); set_segment(rig,shin,joint,foot_pose.origin)
	skeleton.set_bone_global_pose(rig.bones[foot],foot_pose)

static func move_feet(rig: Dictionary,from: Dictionary,to: Dictionary,t: float) -> void:
	for i in range(FEET.size()):
		var foot: String=FEET[i]
		var p=clampf(t*4-i,0,1)
		var pose: Transform3D=from[foot].interpolate_with(to[foot],smooth(p))
		pose.origin.y+=sin(p*PI)*.065
		place_foot(rig,foot,pose)

static func travel_state(node: Node3D,target: Vector3,duration: float) -> Dictionary:
	var rig=bind_rig(node); rest_pose(rig)
	var heading=target-node.position
	var delta=wrapf(atan2(heading.x,heading.z)-node.rotation.y,-PI,PI)
	var turns=ceili((absf(delta)-.0001)/(PI/2)) if absf(delta)>.035 else 0
	return {"rig":rig,"start":node.position,"target":target,"yaw":node.rotation.y,"angle":delta,
		"turns":turns,"turn_time":turns*.62,"walk_time":duration,"start_time":.18,"settle_time":.48,
		"duration":turns*.62+.18+duration+.48,"turn_index":-1,"turn_feet":{},"end_feet":{}}

# Integral of smooth velocity ramps: 16% acceleration, 62% cruise, 22% braking.
# Distance-based clip sampling keeps the planted gait coupled to this root motion.
static func charge_progress(t: float) -> float:
	t=clampf(t,0.0,1.0)
	if t<.16:
		var u=t/.16
		return .16*(u*u*u-.5*u*u*u*u)/.81
	if t<.78:return (.08+t-.16)/.81
	var u=(t-.78)/.22
	return (.70+.22*(u-u*u*u+.5*u*u*u*u))/.81

static func travel_frame(elapsed: float,node: Node3D,state: Dictionary) -> void:
	if not is_instance_valid(node): return
	var rig: Dictionary=state.rig; var skeleton: Skeleton3D=rig.skeleton
	if elapsed<state.turn_time:
		var index=mini(int(elapsed/.62),state.turns-1)
		var p=fposmod(elapsed,.62)/.62
		var step_angle: float=state.angle/state.turns
		var start_yaw: float=state.yaw+index*step_angle
		if index!=state.turn_index:
			node.rotation.y=start_yaw; rest_pose(rig)
			state.turn_feet=rest_feet(rig); state.turn_index=index
		node.rotation.y=start_yaw+step_angle
		var targets=rest_feet(rig)
		node.rotation.y=start_yaw+step_angle*smooth(p)
		rest_pose(rig)
		var body: Transform3D=rig.rest.body
		body.origin.y-=sin(p*PI)*.07
		skeleton.set_bone_global_pose(rig.bones.body,body)
		move_feet(rig,state.turn_feet,targets,p)
		node.set_meta("motion_phase","turn")
		return
	node.rotation.y=state.yaw+state.angle
	var walking: float=elapsed-state.turn_time-state.start_time
	if walking<0:
		sample_walk(rig,0,smooth(1+walking/state.start_time))
		node.set_meta("motion_phase","start")
	elif walking<=state.walk_time:
		var p=charge_progress(walking/state.walk_time) if state.start.distance_to(state.target)>2.0 else smooth(walking/state.walk_time)
		node.position=state.start.lerp(state.target,p)
		var distance: float=state.start.distance_to(state.target)*p
		sample_walk(rig,distance/STRIDE*1.5)
		node.set_meta("motion_phase","walk")
	else:
		node.position=state.target
		if state.end_feet.is_empty():
			sample_walk(rig,state.start.distance_to(state.target)/STRIDE*1.5)
			state.end_feet=feet_world(rig)
			state.end_body=skeleton.get_bone_global_pose(rig.bones.body)
		var p=clampf((walking-state.walk_time)/state.settle_time,0,1)
		rest_pose(rig)
		skeleton.set_bone_global_pose(rig.bones.body,state.end_body.interpolate_with(rig.rest.body,smooth(p)))
		move_feet(rig,state.end_feet,rest_feet(rig),p)
		node.set_meta("motion_phase","settle" if p<.9999 else "standing")

static func trunk_tip(rig: Dictionary) -> Vector3:
	var skeleton: Skeleton3D=rig.skeleton
	return skeleton.global_transform*(skeleton.get_bone_global_pose(rig.bones.trunk3)*Vector3(0,TIP_LENGTH,0))

static func reach(rig: Dictionary,target_world: Vector3,curl: float) -> Vector3:
	var skeleton: Skeleton3D=rig.skeleton
	var target=skeleton.global_transform.affine_inverse()*target_world
	var points: Array[Vector3]=[]; var lengths: Array[float]=[]
	for i in range(4): points.append(rig.rest["trunk"+str(i)].origin)
	points.append(rig.rest.trunk3*Vector3(0,TIP_LENGTH,0))
	for i in range(4): lengths.append(points[i].distance_to(points[i+1]))
	var base=points[0]; var total=0.0
	for length in lengths: total+=length
	if target.distance_to(base)>total-.001: target=base+(target-base).normalized()*(total-.001)
	# A stable side bend gives the last segment a visible hook at the waist.
	for i in range(1,4): points[i].x+=curl*sin(float(i)/4*PI)*.17
	for iteration in range(24):
		points[4]=target
		for i in range(3,-1,-1): points[i]=points[i+1]+(points[i]-points[i+1]).normalized()*lengths[i]
		points[0]=base
		for i in range(4): points[i+1]=points[i]+(points[i+1]-points[i]).normalized()*lengths[i]
	for i in range(4): set_segment(rig,"trunk"+str(i),points[i],points[i+1])
	return trunk_tip(rig)

static func capture_state(attacker: Node3D,victim: Node3D,infantry: bool) -> Dictionary:
	var rig=bind_rig(attacker); rest_pose(rig)
	var direction=(victim.position-attacker.position).normalized()
	var offset=Vector3(-direction.z,0,direction.x)*.09+Vector3(0,.57,0)
	if str(victim.get_meta("piece","")).to_lower()=="q": offset.y=.54
	return {"rig":rig,"infantry":infantry,"direction":direction,"victim_start":victim.position,"victim_rotation":victim.quaternion,
		"grip_offset":offset,"grip":victim.position+offset,"rest_tip":trunk_tip(rig),
		"released":false,"release_position":Vector3.ZERO,"contact_error":0.0,"impact":false}

static func held_reaction(victim: Node3D,strength: float) -> void:
	var skeleton=find_skeleton(victim)
	if not skeleton: return
	# The waist stays at the grip point while knees, arms and head react.
	# Reuse each defender's actual rig; optional joints are skipped on older models.
	var angles={"leg_l":.26,"leg_r":-.15,"shin_l":.52,"shin_r":.40,
		"arm":-.20,"forearm_l":-.25,"weapon":.18,"forearm_r":-.22,"head":.12}
	for name in angles:
		var i=skeleton.find_bone(name)
		if i<0: continue
		var rest=skeleton.get_bone_rest(i)
		skeleton.set_bone_pose_rotation(i,rest.basis.get_rotation_quaternion()*Quaternion(Vector3.RIGHT,angles[name]*strength))

static func capture_frame(t: float,attacker: Node3D,victim: Node3D,state: Dictionary) -> void:
	if not is_instance_valid(attacker) or not is_instance_valid(victim): return
	var rig: Dictionary=state.rig; rest_pose(rig)
	# Bracket the throw/stamp with an ear flare and a trailing tail flick.
	# Stay off the head and trunk chain so the grip remains locked in space.
	var beat:=.68 if state.infantry else .45
	var brace:=smooth(t/beat)*(1.0-smooth((t-beat)/(1.0-beat)))
	for ear in ["ear_l","ear_r"]:
		if not rig.bones.has(ear):continue
		var index:int=rig.bones[ear]
		var rest:Transform3D=rig.skeleton.get_bone_rest(index)
		var flare:=(.20*brace+.06*sin(TAU*t))*(1.0 if ear=="ear_l" else -1.0)
		rig.skeleton.set_bone_pose_rotation(index,rest.basis.get_rotation_quaternion()*Quaternion(Vector3.UP,flare))
	if rig.bones.has("tail"):
		var rest:Transform3D=rig.skeleton.get_bone_rest(rig.bones.tail)
		rig.skeleton.set_bone_pose_rotation(rig.bones.tail,rest.basis.get_rotation_quaternion()*Quaternion(Vector3.FORWARD,.29*sin(TAU*t)*sin(PI*t)))
	if not state.infantry:
		# A grounded front-foot stamp/shove for mounted or elephant defenders.
		var feet=rest_feet(rig); var lift=sin(clampf(t/.45,0,1)*PI)*.13
		var raised: Transform3D=feet.front_r; raised.origin.y+=lift
		place_foot(rig,"front_r",raised)
		var p=smooth((t-.40)/.50)
		victim.position=state.victim_start+state.direction*p*.65
		victim.position.y+=sin(p*PI)*.06
		victim.rotation.z=sin(p*PI)*.17
		attacker.set_meta("capture_phase","shove")
		state.impact=t>=.45
		return
	var grip: Vector3=state.grip
	var target: Vector3
	if t<.30:
		target=state.rest_tip.lerp(grip,smooth(t/.30))
		reach(rig,target,smooth(t/.30))
		attacker.set_meta("capture_phase","reach")
	elif t<.68:
		var p=smooth((t-.30)/.38)
		target=grip+Vector3(0,p*.95,0)+state.direction*p*.12
		var tip=reach(rig,target,1)
		state.contact_error=tip.distance_to(target)
		victim.position=tip-state.grip_offset
		held_reaction(victim,smooth((t-.30)/.12))
		victim.set_meta("held_by_trunk",true)
		attacker.set_meta("capture_phase","hold")
		attacker.set_meta("grip_error",(victim.position+state.grip_offset).distance_to(tip))
	else:
		if not state.released:
			var tip=reach(rig,grip+Vector3(0,.95,0)+state.direction*.12,1)
			state.release_position=tip-state.grip_offset
			state.released=true; victim.set_meta("held_by_trunk",false)
		var p=clampf((t-.68)/.32,0,1)
		var flight=minf(1.0,p/.82)
		var landing: Vector3=state.victim_start+state.direction*.65
		landing.y+=.025
		# Ballistic arc with constant downward acceleration after release.
		victim.position=state.release_position.lerp(landing,flight)+Vector3.UP*(1.48*flight*(1.0-flight))
		if p>.82: victim.position.y+=sin((p-.82)/.18*PI)*.025
		victim.quaternion=Quaternion(state.direction.cross(Vector3.UP).normalized(),1.35*smooth(flight))*state.victim_rotation
		held_reaction(victim,1.0)
		reach(rig,(grip+Vector3(0,.95,0)+state.direction*.12).lerp(state.rest_tip,smooth(p)),1-p)
		attacker.set_meta("capture_phase","release")
		state.impact=flight>=1
