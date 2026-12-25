extends RefCounted
## Grounded approach and contact-directed talwar choreography on the current rigs.
const Rig=preload("res://scripts/haathi_motion.gd")
const STRIDE=.42*.78
const CONTACT=.44
const DURATION=1.45
# Tip of both court riders' swords in the fitted weapon bone's coordinates.
const SWORD_TIP=Vector3(.599010,.751468,-.296621)
const CUT_PHASE=.54

static func sample_clip(rig: Dictionary,clip: String,phase: float) -> void:
	for name in rig.player.get_animation_list():
		if str(name).ends_with(clip):
			rig.player.play(name,0); rig.player.pause()
			rig.player.seek(clampf(phase,0,1)*rig.player.get_animation(name).length,true)
			return

static func travel_state(node: Node3D,target: Vector3,duration: float) -> Dictionary:
	var rig=Rig.bind_rig(node); Rig.rest_pose(rig)
	var heading=target-node.position
	var angle=wrapf(atan2(heading.x,heading.z)-node.rotation.y,-PI,PI)
	var turns=ceili(absf(angle)/(PI/2)) if absf(angle)>.035 else 0
	return {"rig":rig,"start":node.position,"target":target,"yaw":node.rotation.y,"angle":angle,
		"turns":turns,"turn_time":turns*.36,"walk_time":duration,"duration":turns*.36+.14+duration+.28,
		"turn_index":-1,"end_feet":{}}

static func travel_frame(elapsed: float,node: Node3D,state: Dictionary) -> void:
	if not is_instance_valid(node): return
	var rig: Dictionary=state.rig
	if elapsed>=state.duration-.00001:
		node.position=state.target; node.rotation.y=state.yaw+state.angle
		Rig.rest_pose(rig); node.set_meta("motion_phase","standing")
		return
	if elapsed<state.turn_time:
		var index=mini(int(elapsed/.36),state.turns-1)
		var p=fposmod(elapsed,.36)/.36
		var step_angle: float=state.angle/state.turns
		var yaw: float=state.yaw+index*step_angle
		if index!=state.turn_index:
			node.rotation.y=yaw; Rig.rest_pose(rig)
			state.turn_feet=Rig.rest_feet(rig); state.turn_index=index
		node.rotation.y=yaw+step_angle
		var targets=Rig.rest_feet(rig)
		node.rotation.y=yaw+step_angle*Rig.smooth(p)
		Rig.rest_pose(rig); Rig.move_feet(rig,state.turn_feet,targets,p)
		node.set_meta("motion_phase","turn")
		return
	node.rotation.y=state.yaw+state.angle
	var walking: float=elapsed-state.turn_time-.14
	if walking<0:
		Rig.rest_pose(rig)
		node.set_meta("motion_phase","ready")
	elif walking<=state.walk_time:
		var p=Rig.smooth(walking/state.walk_time)
		node.position=state.start.lerp(state.target,p)
		sample_clip(rig,"walk",fposmod(state.start.distance_to(state.target)*p/STRIDE,1.0))
		node.set_meta("motion_phase","walk")
	else:
		node.position=state.target
		if state.end_feet.is_empty(): state.end_feet=Rig.feet_world(rig)
		var p=clampf((walking-state.walk_time)/.28,0,1)
		Rig.rest_pose(rig); Rig.move_feet(rig,state.end_feet,Rig.rest_feet(rig),p)
		node.set_meta("motion_phase","standing" if p>=1 else "settle")

static func right_of(direction: Vector3) -> Vector3:
	return Vector3(direction.z,0,-direction.x).normalized()

static func encounter_camera(focus: Vector3,direction: Vector3) -> Vector3:
	# Look across the encounter, rather than through the defender's back.
	return focus+right_of(direction)*4.5-direction.normalized()*.5+Vector3.UP*2.4

static func target_info(victim: Node3D) -> Dictionary:
	var role=str(victim.get_meta("piece","")).to_lower()
	return {"height":float({"p":1.02,"q":1.12,"r":1.32,"n":1.24,"b":1.30}.get(role,1.02)),
		"inset":.20 if role in ["r","n","b"] else .055}

static func lance_tip() -> Vector3:
	return Vector3(.330470,2.430438,-.326639)

# Actual shaft center at the sculpt's hand; the donor grip sat below it.
const GRIP=Vector3(.242,1.51,-.240)
# Slide the shaft through the palm as the rider lowers it. Use the measured
# lower grip on the same rigid shaft to strike from outside the other base.
const COUCHED_GRIP=Vector3(.174,1.033,-.145)
const EXTENSION=.155

static func lance_mesh(attacker: Node3D) -> MeshInstance3D:
	return attacker.find_child("CourtLance",true,false) as MeshInstance3D

static func staging(attacker: Node3D,victim: Node3D,direction: Vector3) -> Vector3:
	if str(attacker.get_meta("piece")).to_lower()=="n":
		# Preserve the last (sideways) leg of the jump. Solve the stop using
		# the rider's shoulder and the actual sword length at contact.
		var rig:=Rig.bind_rig(attacker)
		sample_clip(rig,"attack",.86)
		var shoulder:=attacker.to_local(rig.skeleton.to_global(rig.skeleton.get_bone_global_pose(rig.bones.weapon).origin))
		var radius:=float(rig.skeleton.global_basis.get_scale().x)*SWORD_TIP.length()
		var offset:Vector3=sword_target(victim)-shoulder
		var stop:=shoulder.z+sqrt(maxf(.001,radius*radius-offset.x*offset.x-offset.y*offset.y))
		Rig.rest_pose(rig)
		return victim.position-direction*stop
	var lance=lance_mesh(attacker)
	var grip=attacker.to_local(lance.to_global(GRIP))
	var reach=lance.to_global(lance_tip()).distance_to(lance.to_global(COUCHED_GRIP))
	var target=target_info(victim)
	var dy: float=victim.position.y+target.height-attacker.position.y-grip.y
	var dx: float=-target.inset-grip.x
	var gap: float=grip.z+EXTENSION+sqrt(maxf(.001,reach*reach-dx*dx-dy*dy))
	return victim.position-direction*gap

static func sword_target(victim:Node3D)->Vector3:
	return Vector3(-.105,maxf(1.10,target_info(victim).height),0)

static func capture_state(attacker: Node3D,victim: Node3D,direction: Vector3) -> Dictionary:
	var rig=Rig.bind_rig(attacker); Rig.rest_pose(rig)
	var victim_rig=Rig.bind_rig(victim); Rig.rest_pose(victim_rig)
	var info=target_info(victim)
	var target=victim.position+Vector3.UP*info.height-right_of(direction)*info.inset
	var weapon: Transform3D=rig.rest.weapon
	var yaw=atan2(direction.x,direction.z)
	var victim_feet={}
	for suffix in ["l","r"]:
		if victim_rig.bones.has("foot_"+suffix):
			victim_feet[suffix]=victim_rig.skeleton.global_transform*victim_rig.rest["foot_"+suffix]
	if str(attacker.get_meta("piece")).to_lower()=="n":
		return {"rig":rig,"victim_rig":victim_rig,"direction":direction,"victim_feet":victim_feet,
			"target":victim.position+Basis(Vector3.UP,yaw)*sword_target(victim),"victim_start":victim.position,
			"impact":false,"contact_error":INF,"contact_point":target,"phase":"ready","sword":true}
	var tip_local:Vector3=weapon.affine_inverse()*lance_tip()
	var lance=lance_mesh(attacker)
	var attachment=lance.get_meta("attachment",null)
	if is_instance_valid(attachment):attachment.align()
	lance.set_meta("manual_capture",true)
	return {"lance":lance,"carry":lance.transform,"rig":rig,"victim_rig":victim_rig,"direction":direction,"right":right_of(direction),
		"victim_feet":victim_feet,
		"target":target,"tip_local":tip_local,"tip_radius":tip_local.length(),"yaw_start":attacker.rotation.y,
		"yaw_delta":wrapf(yaw-attacker.rotation.y,-PI,PI),"victim_start":victim.position,
		"impact":false,"contact_error":INF,"contact_point":target,"phase":"ready"}

static func blade_tip(rig: Dictionary,tip_local: Vector3) -> Vector3:
	return rig.skeleton.global_transform*(rig.skeleton.get_bone_global_pose(rig.bones.weapon)*tip_local)

static func aim_blade(rig: Dictionary,tip_local: Vector3,target: Vector3) -> void:
	var skeleton: Skeleton3D=rig.skeleton
	var pose: Transform3D=skeleton.get_bone_global_pose(rig.bones.weapon)
	var local_target: Vector3=skeleton.global_transform.affine_inverse()*target
	var original: Vector3=pose.basis*tip_local
	var wanted=(local_target-pose.origin).normalized()
	pose.basis=Basis(Quaternion(original.normalized(),wanted))*pose.basis
	skeleton.set_bone_global_pose(rig.bones.weapon,pose)

static func defender_reaction(victim: Node3D,state: Dictionary,p: float) -> void:
	var rig: Dictionary=state.victim_rig
	victim.position=state.victim_start+state.direction*.24*p
	# The queen has a fitted bow rig and her own defeat clip. Infantry knee
	# IK and spear-arm recoil pull her sleeve and gown onto unrelated joints.
	if state.victim_feet.size()!=2 or str(victim.get_meta("piece","")).to_lower()=="q":
		sample_clip(rig,"defeat",p)
		if str(victim.get_meta("piece","")).to_lower()=="r":
			var head: int=rig.bones.get("head",-1)
			if head>=0:
				var rest: Transform3D=rig.skeleton.get_bone_rest(head)
				rig.skeleton.set_bone_pose_rotation(head,rest.basis.get_rotation_quaternion()*Quaternion(Vector3.RIGHT,.22*sin(p*PI)))
		return
	# The infantry gives ground and buckles at the knees instead of rotating in mid-air.
	Rig.rest_pose(rig)
	var body: Transform3D=rig.rest.body
	body.origin.y-=.18*p
	body.basis=Basis(Quaternion(Vector3.RIGHT,.24*p))*body.basis
	rig.skeleton.set_bone_global_pose(rig.bones.body,body)
	for i in range(2):
		var suffix: String=["l","r"][i]
		var step=clampf(p*2-i,0,1)
		var foot: Transform3D=state.victim_feet[suffix]
		foot.origin+=state.direction*.24*Rig.smooth(step)
		foot.origin.y+=sin(step*PI)*.045
		Rig.place_foot(rig,suffix,foot)
	# Raise the spear forearm as the torso drops, keeping the shaft clear of the tile.
	var index: int=rig.bones.forearm_r
	var rest: Transform3D=rig.skeleton.get_bone_rest(index)
	rig.skeleton.set_bone_pose_rotation(index,rest.basis.get_rotation_quaternion()*Quaternion(Vector3.RIGHT,-.65*p))

static func sword_frame(t:float,attacker:Node3D,victim:Node3D,state:Dictionary)->void:
	if t>CUT_PHASE and not state.impact:sword_frame(CUT_PHASE,attacker,victim,state)
	var rig:Dictionary=state.rig
	# The donor clip only raises the sword overhead. Drive its downward arc
	# to the defender, then carry the arm through before returning to guard.
	var load_arm:=Rig.smooth(t/.30)
	var cut:=Rig.smooth((t-.30)/(CUT_PHASE-.30))
	var recover:=Rig.smooth((t-.62)/.38)
	sample_clip(rig,"attack",.32*load_arm+.54*cut+.14*recover)
	var pose:Transform3D=rig.skeleton.get_bone_global_pose(rig.bones.weapon)
	var through:=Rig.smooth((t-CUT_PHASE)/.16)
	var aimed_target:Vector3=state.target+(right_of(state.direction)*.18-Vector3.UP*.16)*through
	aim_blade(rig,SWORD_TIP,aimed_target)
	var aimed:Transform3D=rig.skeleton.get_bone_global_pose(rig.bones.weapon)
	rig.skeleton.set_bone_global_pose(rig.bones.weapon,pose.interpolate_with(aimed,cut*(1.0-recover)))
	state.phase="raise" if t<.30 else ("cut" if t<CUT_PHASE else ("contact" if t<.62 else "recover"))
	attacker.set_meta("capture_phase",state.phase)
	if t>=CUT_PHASE:
		if not state.impact:
			state.contact_point=blade_tip(rig,SWORD_TIP)
			state.contact_error=state.contact_point.distance_to(state.target)
			state.impact=true
		var reaction:=Rig.smooth((t-CUT_PHASE)/(1.0-CUT_PHASE))
		defender_reaction(victim,state,reaction)
		victim.set_meta("capture_reaction",reaction)

static func capture_frame(t: float,attacker: Node3D,victim: Node3D,state: Dictionary) -> void:
	if not is_instance_valid(attacker) or not is_instance_valid(victim): return
	if state.get("sword",false):
		sword_frame(t,attacker,victim,state)
		return
	if t>CONTACT and not state.impact: capture_frame(CONTACT,attacker,victim,state)
	var rig: Dictionary=state.rig
	Rig.rest_pose(rig)
	# The mount braces as the rider levels the lance and yields after impact.
	# Only the neck joint moves, leaving lance/hand registration intact.
	var neck:int=rig.bones.get("neck",-1)
	if neck>=0:
		var nod:=.11*Rig.smooth(t/.26)-.18*Rig.smooth((t-.30)/.16)+.07*Rig.smooth((t-.52)/.46)
		var rest:Transform3D=rig.skeleton.get_bone_rest(neck)
		rig.skeleton.set_bone_pose_rotation(neck,rest.basis.get_rotation_quaternion()*Quaternion(Vector3.RIGHT,nod))
	attacker.rotation.y=state.yaw_start+state.yaw_delta*Rig.smooth(t/.25)
	var extension=Rig.smooth((t-.28)/(CONTACT-.28))*(1.0-Rig.smooth((t-.54)/.20))
	var level=Rig.smooth(t/.27)*(1.0-Rig.smooth((t-.75)/.25))
	var lance: MeshInstance3D=state.lance
	var carry: Transform3D=state.carry
	var parent=lance.get_parent_node_3d()
	var grip: Vector3=carry*GRIP
	var forward: Vector3=parent.global_basis.inverse()*state.direction
	var wanted: Vector3=(parent.to_local(state.target)-grip-forward*EXTENSION).normalized()
	var handle=GRIP.lerp(COUCHED_GRIP,level)
	state.handle=handle
	var axis=(carry.basis*(lance_tip()-handle)).normalized()
	var aim=Basis(Quaternion.IDENTITY.slerp(Quaternion(axis,wanted),level))
	var orientation=aim*carry.basis
	lance.transform=Transform3D(orientation,grip+forward*EXTENSION*extension-orientation*handle)
	# The hand stays on the shaft while the elbow advances only through the thrust.
	var pose: Transform3D=rig.skeleton.get_bone_global_pose(rig.bones.weapon)
	pose.origin+=rig.skeleton.global_basis.inverse()*state.direction*EXTENSION*extension
	rig.skeleton.set_bone_global_pose(rig.bones.weapon,pose)
	if t<.28: state.phase="level"
	elif t<CONTACT: state.phase="thrust"
	elif t<.54: state.phase="contact"
	elif t<.75: state.phase="withdraw"
	else: state.phase="recover"
	attacker.set_meta("capture_phase",state.phase)
	if t>=CONTACT:
		if not state.impact:
			state.contact_point=lance.to_global(lance_tip())
			state.contact_error=state.contact_point.distance_to(state.target)
			state.impact=true
		var p=Rig.smooth((t-CONTACT)/(1-CONTACT))
		defender_reaction(victim,state,p)
		victim.set_meta("capture_reaction",p)
	if t>=1:
		Rig.rest_pose(rig)
		lance.set_meta("manual_capture",false)
		var attachment=lance.get_meta("attachment",null)
		if is_instance_valid(attachment):attachment.align()
