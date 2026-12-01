extends RefCounted
## Study21: planted biped support, bounded two-link leg IK and stepped turns.
## Only active royals are evaluated. This module never modifies chess state.
const Rig=preload("res://scripts/haathi_motion.gd")
const STRIDE=.28
const LOWER=.055
const LIFT=.055
const FEET=["l","r"]
const ANTICIPATION=.16
const SETTLE=.24

static func cache_carry(node: Node3D,rig: Dictionary) -> void:
	if str(node.get_meta("piece","")).to_lower()!="q" or rig.has("carry"): return
	var saved=[]
	for i in range(rig.skeleton.get_bone_count()): saved.append(rig.skeleton.get_bone_pose(i))
	var player: AnimationPlayer=rig.player
	var previous=player.assigned_animation
	var position=player.current_animation_position
	var carry={}
	for clip in player.get_animation_list():
		if not str(clip).ends_with("idle"): continue
		player.play(clip,0);player.pause();player.seek(0,true)
		for name in ["arm","weapon","forearm_l","forearm_r","hand_l","hand_r","bow_draw"]:
			var index: int=rig.skeleton.find_bone(name)
			if index>=0: carry[index]=rig.skeleton.get_bone_pose(index)
		break
	if not previous.is_empty():
		player.play(previous,0);player.pause();player.seek(position,true)
	for i in range(saved.size()): rig.skeleton.set_bone_pose(i,saved[i])
	rig["carry"]=carry

static func apply_carry(rig: Dictionary) -> void:
	for index in rig.get("carry",{}): rig.skeleton.set_bone_pose(index,rig.carry[index])

static func feet(rig: Dictionary,rest: bool=false) -> Dictionary:
	var result={}
	for side in FEET:
		var pose: Transform3D=rig.rest["foot_"+side] if rest else rig.skeleton.get_bone_global_pose(rig.bones["foot_"+side])
		result[side]=rig.skeleton.global_transform*pose
	return result

static func sample(rig: Dictionary,cycles: float,blend: float=1.0) -> void:
	var player: AnimationPlayer=rig.player
	for clip in player.get_animation_list():
		if str(clip).ends_with("walk"):
			if player.assigned_animation!=clip: player.play(clip,0)
			player.pause()
			player.seek(fposmod(cycles,1.0)*player.get_animation(clip).length,true)
			break
	# The exported fast walk has hem clearance baked in. Remove it before
	# applying runtime IK clearance, so the two offsets never accumulate.
	clear_hem(rig,-1.0)
	if blend<.999:
		for i in range(rig.skeleton.get_bone_count()):
			# Godot bone poses include the rest translation; do not blend to zero.
			var rest: Transform3D=rig.skeleton.get_bone_rest(i)
			if rig.get("carry",{}).has(i): rest=rig.carry[i]
			rig.skeleton.set_bone_pose(i,rest.interpolate_with(rig.skeleton.get_bone_pose(i),blend))

static func lower_body(rig: Dictionary,amount: float,sway: float=0.0) -> void:
	# Override only root/leg chains. Upper-body clips and cloth remain sampled.
	var root_pose: Transform3D=rig.rest.root
	root_pose.origin.y-=amount
	root_pose.origin.x+=sway
	rig.skeleton.set_bone_global_pose(rig.bones.root,root_pose)
	for side in FEET:
		for prefix in ["leg_","shin_","foot_"]:
			var i: int=rig.bones[prefix+side]
			rig.skeleton.set_bone_pose(i,rig.skeleton.get_bone_rest(i))

static func clear_hem(rig: Dictionary,factor: float=1.0) -> void:
	# Follow knee extension using the existing cloth panels. Preserve their
	# sampled flutter, embroidery weights and rest silhouette.
	for side in FEET:
		if not rig.bones.has("skirt_"+side): continue
		var hip: Vector3=rig.skeleton.get_bone_global_pose(rig.bones["leg_"+side]).origin
		var knee: Vector3=rig.skeleton.get_bone_global_pose(rig.bones["shin_"+side]).origin
		var amount=clampf((maxf(0,knee.z-hip.z)-.015)/.10,0,1)
		var bone: int=rig.bones["skirt_"+side]
		var pose: Transform3D=rig.skeleton.get_bone_global_pose(bone)
		pose.basis=Basis(Vector3.RIGHT,-.18*amount*factor)*pose.basis
		pose.origin.z+=.10*amount*factor
		rig.skeleton.set_bone_global_pose(bone,pose)

static func plant(rig: Dictionary,side: String,world_pose: Transform3D) -> float:
	# Return reach excess for regression tests. Never stretch a shin to an
	# unreachable target: clamp the ankle on the limb's sphere before solving.
	var skeleton: Skeleton3D=rig.skeleton
	var pose: Transform3D=skeleton.global_transform.affine_inverse()*world_pose
	var hip: Vector3=skeleton.get_bone_global_pose(rig.bones["leg_"+side]).origin
	var l1: float=rig.rest["leg_"+side].origin.distance_to(rig.rest["shin_"+side].origin)
	var l2: float=rig.rest["shin_"+side].origin.distance_to(rig.rest["foot_"+side].origin)
	var delta=pose.origin-hip
	var excess=maxf(0,delta.length()-l1-l2)
	if delta.length()>l1+l2:
		pose.origin=hip+delta.normalized()*(l1+l2-.00001)
		world_pose=skeleton.global_transform*pose
	Rig.place_foot(rig,side,world_pose)
	return excess

static func turn_duration(angle: float) -> float:
	return ceili(absf(angle)/(PI/4))*.32 if absf(angle)>.035 else 0.0

static func turned_feet(node: Node3D,rig: Dictionary,yaw: float) -> Dictionary:
	var saved=node.rotation.y
	node.rotation.y=yaw
	var result=feet(rig,true)
	node.rotation.y=saved
	return result

static func turn_frame(p: float,node: Node3D,yaw: float,angle: float) -> void:
	var rig=Rig.bind_rig(node)
	cache_carry(node,rig)
	if absf(angle)<.035:
		Rig.rest_pose(rig);node.rotation.y=yaw+angle
		apply_carry(rig)
		node.set_meta("motion_phase","standing")
		return
	var pairs=maxi(1,ceili(absf(angle)/(PI/4)))
	var phase=clampf(p,0,1)*pairs
	var pair=mini(int(phase),pairs-1)
	var within=clampf(phase-pair,0,1)
	var a=yaw+angle*pair/pairs
	var b=yaw+angle*(pair+1)/pairs
	var old=turned_feet(node,rig,a)
	var target=turned_feet(node,rig,b)
	var index=0 if within<.5 else 1
	var t=clampf(within*2-index,0,1)
	# Each 45-degree turn consists of two foot placements. The support foot
	# keeps its complete world transform while the pelvis turns between them.
	node.rotation.y=lerpf(a,b,(index+Rig.smooth(t))*.5)
	sample(rig,p*pairs,.35*sin(PI*p))
	var lower=LOWER*minf(1,minf(p/.12,(1-p)/.12))
	lower_body(rig,maxf(0,lower),(.012 if index==0 else -.012)*sin(PI*t))
	var left: Transform3D=old.l.interpolate_with(target.l,Rig.smooth(clampf(within*2,0,1)))
	var right: Transform3D=old.r.interpolate_with(target.r,Rig.smooth(clampf(within*2-1,0,1)))
	if index==0: left.origin.y+=pow(sin(PI*t),2)*LIFT
	else: right.origin.y+=pow(sin(PI*t),2)*LIFT
	var error=maxf(plant(rig,"l",left),plant(rig,"r",right))
	clear_hem(rig)
	node.set_meta("reach_excess",error)
	node.set_meta("support_foot","r" if index==0 else "l")
	node.set_meta("footfalls",mini(int(phase*2),pairs*2))
	node.set_meta("motion_phase","turning" if p<1 else "standing")

static func travel_state(node: Node3D,target: Vector3,duration: float) -> Dictionary:
	var rig=Rig.bind_rig(node);cache_carry(node,rig);Rig.rest_pose(rig);apply_carry(rig)
	var delta=target-node.position
	var angle=wrapf(atan2(delta.x,delta.z)-node.rotation.y,-PI,PI)
	var turning=turn_duration(angle)
	var urgent=bool(node.get_meta("post_shot_advance",false))
	var steps=maxi(2,ceili(delta.length()/((.32 if urgent else STRIDE)/2)))
	return {"rig":rig,"start":node.position,"target":target,"yaw":node.rotation.y,"angle":angle,
		"turn_time":turning,"walk_time":duration,"duration":turning+ANTICIPATION+duration+SETTLE,
		"urgent":urgent,"distance":delta.length(),"direction":delta.normalized(),"steps":steps,"footfalls":0,
		"turn_steps":int(round(turning/.32))*2,"max_reach_excess":0.0,"start_feet":{},"end_feet":{}}

static func travel_frame(elapsed: float,node: Node3D,state: Dictionary) -> void:
	if not is_instance_valid(node): return
	if elapsed<state.turn_time:
		turn_frame(elapsed/state.turn_time,node,state.yaw,state.angle)
		state.footfalls=node.get_meta("footfalls",0)
		state.max_reach_excess=maxf(state.max_reach_excess,node.get_meta("reach_excess",0.0))
		return
	node.rotation.y=state.yaw+state.angle
	var walking: float=elapsed-state.turn_time-ANTICIPATION
	if state.start_feet.is_empty():
		var saved=node.position;node.position=state.start
		state.start_feet=feet(state.rig,true)
		node.position=state.target;state.end_feet=feet(state.rig,true);node.position=saved
	var positions: Dictionary=state.start_feet.duplicate()
	var base_lower=LOWER+(.025 if state.get("urgent",false) else 0.0)
	var lower=base_lower
	var sway=0.0
	if walking<0:
		var p=Rig.smooth((walking+ANTICIPATION)/ANTICIPATION)
		node.position=state.start;sample(state.rig,0,p)
		lower=base_lower*p
		state.footfalls=state.turn_steps
		node.set_meta("motion_phase","anticipation")
	elif walking<=state.walk_time:
		var p=Rig.smooth(walking/state.walk_time)
		var progress: float=p*state.steps
		var index=mini(int(progress),state.steps-1)
		var t=clampf(progress-index,0,1)
		var step: float=state.distance/state.steps
		node.position=state.start.lerp(state.target,p)
		sample(state.rig,progress/2)
		for i in range(2):
			var side: String=FEET[i]
			var pose: Transform3D=state.start_feet[side]
			if i==index%2:
				var from=0.0 if index<2 else index*step
				var to=minf(state.distance,(index+2)*step)
				pose.origin+=state.direction*lerpf(from,to,Rig.smooth(t))
				pose.origin.y+=pow(sin(PI*t),2)*LIFT
			else:
				pose.origin+=state.direction*(0.0 if index==0 else minf(state.distance,(index+1)*step))
			positions[side]=pose
		sway=(.012 if index%2==0 else -.012)*sin(PI*t)
		state.footfalls=state.turn_steps+mini(int(progress),state.steps)
		node.set_meta("support_foot",FEET[1-index%2])
		node.set_meta("motion_phase","walking")
	else:
		node.position=state.target
		var settle=clampf((walking-state.walk_time)/SETTLE,0,1)
		sample(state.rig,state.steps/2.0,1-Rig.smooth(settle))
		positions=state.end_feet
		lower=base_lower*(1-Rig.smooth(settle))
		state.footfalls=state.turn_steps+state.steps
		node.set_meta("motion_phase","standing" if settle>=.999 else "settling")
	if state.get("urgent",false) and walking>=0 and walking<=state.walk_time:
		# Small forward intent in the torso; keep the leg IK and soles untouched.
		var torso: Transform3D=state.rig.skeleton.get_bone_global_pose(state.rig.bones.body)
		torso.basis=torso.basis*Basis(Vector3.RIGHT,-.045*sin(PI*walking/state.walk_time))
		state.rig.skeleton.set_bone_global_pose(state.rig.bones.body,torso)
	lower_body(state.rig,lower,sway)
	for side in FEET:
		state.max_reach_excess=maxf(state.max_reach_excess,plant(state.rig,side,positions[side]))
	clear_hem(state.rig)
	node.set_meta("footfalls",state.footfalls)
