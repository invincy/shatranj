extends RefCounted
## Two-link arm solver with an explicit palm frame and bounded forearm twist.
const MAX_WRIST=deg_to_rad(30.0)
# Range is measured from the sculpt's already turned resting palm.
const MAX_TWIST=deg_to_rad(140.0)
static func frame(a:Vector3,b:Vector3,normal:Vector3)->Transform3D:
 var y=(b-a).normalized();var z=(normal-y*normal.dot(y)).normalized()
 if z.length_squared()<.5:z=y.cross(Vector3.RIGHT if absf(y.x)<.8 else Vector3.UP).normalized()
 var x=y.cross(z).normalized();z=x.cross(y).normalized()
 return Transform3D(Basis(x,y,z),a)
static func rest(shoulder:Vector3,elbow:Vector3,wrist:Vector3)->Dictionary:
 var normal=(elbow-shoulder).cross(wrist-elbow).normalized()
 return {"upper":frame(shoulder,elbow,normal),"lower":frame(elbow,wrist,normal),"hand":Transform3D(Basis.IDENTITY,wrist)}
static func solve(shoulder:Vector3,rest_elbow:Vector3,rest_wrist:Vector3,goal:Vector3,desired:Basis,pole:Vector3=Vector3.ZERO,neutral_hand:bool=false)->Dictionary:
 var rest_pose=rest(shoulder,rest_elbow,rest_wrist)
 var l1=shoulder.distance_to(rest_elbow);var l2=rest_elbow.distance_to(rest_wrist)
 var axis=(goal-shoulder).normalized();var distance=clampf(goal.distance_to(shoulder),absf(l1-l2)+.001,l1+l2-.001)
 var wrist=shoulder+axis*distance
 # Prefer an elbow that leaves the palm neutral for the requested grip.
 var preferred=wrist-desired*(rest_wrist-rest_elbow).normalized()*l2
 var bend_dir=preferred-shoulder if pole.is_zero_approx() else pole
 bend_dir-=axis*bend_dir.dot(axis)
 if bend_dir.length_squared()<.000001:
  bend_dir=rest_elbow-shoulder; bend_dir-=axis*bend_dir.dot(axis)
 bend_dir=bend_dir.normalized()
 var along=(l1*l1-l2*l2+distance*distance)/(2*distance)
 var elbow=shoulder+axis*along+bend_dir*sqrt(maxf(0,l1*l1-along*along))
 var normal=(elbow-shoulder).cross(wrist-elbow).normalized()
 var upper=frame(shoulder,elbow,normal);var lower=frame(elbow,wrist,normal)
 var twist=0.0;var angle=0.0
 var hand=lower.basis*rest_pose.lower.basis.inverse()
 if not neutral_hand:
  # Pronation belongs to the forearm; do not force it all into the wrist.
  var relative=(lower.basis.inverse()*desired*rest_pose.lower.basis).get_rotation_quaternion()
  twist=wrapf(2.0*atan2(relative.y,relative.w),-PI,PI);twist=clampf(twist,-MAX_TWIST,MAX_TWIST)
  lower.basis=lower.basis*Basis(Vector3.UP,twist)
  hand=lower.basis*rest_pose.lower.basis.inverse()
  var delta=(hand.inverse()*desired).get_rotation_quaternion();angle=delta.get_angle()
  if angle>PI:angle=TAU-angle
  hand=hand*Basis(Quaternion.IDENTITY.slerp(delta,minf(1.0,MAX_WRIST/maxf(.000001,angle))))
 return {"upper":upper,"lower":lower,"hand":Transform3D(hand,wrist),"wrist_angle":minf(angle,MAX_WRIST),"requested_wrist_angle":angle,"forearm_twist":twist,"reach_error":wrist.distance_to(goal)}
static func socket(shoulder:Vector3,elbow:Vector3,wrist:Vector3,target:Vector3,offset:Vector3,pole:Vector3)->Dictionary:
 var goal=target-offset;var pose:Dictionary
 for iteration in 8:
  pose=solve(shoulder,elbow,wrist,goal,Basis.IDENTITY,pole,true)
  goal=target-pose.hand.basis*offset
 pose=solve(shoulder,elbow,wrist,goal,Basis.IDENTITY,pole,true)
 pose["grip_error"]=(pose.hand*offset).distance_to(target)
 return pose
