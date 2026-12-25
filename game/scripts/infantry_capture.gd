extends RefCounted
const Rig=preload("res://scripts/haathi_motion.gd")
const Motion=preload("res://scripts/mounted_motion.gd")
const CONTACT=.46
const KING_TIP=Vector3(.226855,-.392913,.319108) # Measured in the fitted sword hand.
static func tip_position(attacker:Node3D)->Vector3:
 if str(attacker.get_meta("piece")).to_lower()=="p":
  return preload("res://scripts/court_rig_repair.gd").spear_tip(attacker)
 var rig=Rig.bind_rig(attacker)
 return rig.skeleton.to_global(rig.skeleton.get_bone_global_pose(rig.bones.hand_r)*KING_TIP)
static func staging(attacker:Node3D,victim:Node3D,direction:Vector3)->Vector3:
 # Position the miniature from its actual posed weapon tip, including the
 # sculpt's lateral grip offset. A fixed center-to-center gap misses the body.
 var rig=Rig.bind_rig(attacker);var rotation=attacker.rotation
 attacker.rotation.y=atan2(direction.x,direction.z)
 Motion.sample_clip(rig,"attack",.44 if str(attacker.get_meta("piece")).to_lower()=="p" else .50)
 var tip:=tip_position(attacker)
 var offset=tip-attacker.position
 Rig.rest_pose(rig);attacker.rotation=rotation
 return victim.position-Vector3(offset.x,0,offset.z)
static func state(attacker: Node3D,victim: Node3D,direction: Vector3) -> Dictionary:
 var vr=Rig.bind_rig(victim);Rig.rest_pose(vr)
 var feet={}
 for suffix in ["l","r"]:
  if vr.bones.has("foot_"+suffix):feet[suffix]=vr.skeleton.global_transform*vr.rest["foot_"+suffix]
 return {"rig":Rig.bind_rig(attacker),"victim_rig":vr,"victim_feet":feet,"victim_start":victim.position,"direction":direction,"role":str(attacker.get_meta("piece")).to_lower(),"impact":false}
static func frame(t: float,attacker: Node3D,victim: Node3D,s: Dictionary) -> void:
 var contact_phase=.44 if s.role=="p" else .50
 # Load the arm slowly, accelerate through the thrust/cut, hold the contact
 # pose briefly, then let the blade recover while the defender buckles.
 var ready=.26 if s.role=="p" else .21
 var phase=.20*Rig.smooth(t/ready)
 if t>=ready:phase=lerpf(.20,contact_phase,Rig.smooth((t-ready)/(CONTACT-ready)))
 if t>=.52:phase=lerpf(contact_phase,1.0,Rig.smooth((t-.52)/.48))
 Motion.sample_clip(s.rig,"attack",phase)
 attacker.set_meta("capture_phase","windup" if t<.30 else ("strike" if t<CONTACT else ("contact" if t<.52 else "recover")))
 if t<CONTACT:
  Rig.rest_pose(s.victim_rig)
  victim.set_meta("capture_reaction",0.0)
 else:
  s.impact=true
  var reaction=Rig.smooth((t-CONTACT)/(1-CONTACT))
  Motion.defender_reaction(victim,s,reaction)
  victim.set_meta("capture_reaction",reaction)
