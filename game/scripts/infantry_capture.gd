extends RefCounted
const Rig=preload("res://scripts/haathi_motion.gd")
const Motion=preload("res://scripts/mounted_motion.gd")
const CONTACT=.46
static func staging(attacker:Node3D,victim:Node3D,direction:Vector3)->Vector3:
 # Position the miniature from its actual posed spear tip, including the
 # sculpt's lateral grip offset. A fixed center-to-center gap misses the body.
 var rig=Rig.bind_rig(attacker);var rotation=attacker.rotation
 attacker.rotation.y=atan2(direction.x,direction.z)
 Motion.sample_clip(rig,"attack",.44)
 var tip:Vector3=preload("res://scripts/court_rig_repair.gd").spear_tip(attacker)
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
 var phase=contact_phase*Rig.smooth(t/CONTACT) if t<CONTACT else (contact_phase if t<.52 else lerpf(contact_phase,1.0,Rig.smooth((t-.52)/.48)))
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
