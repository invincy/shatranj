extends RefCounted
## Portrait-safe single-camera framing. No extra viewport, lights or render pass.
## All positions are in the existing board world's coordinate space.
static func shot(camera:Camera3D, staging:Vector3, target:Vector3, role:String, victim_role:String, size:Vector2i)->Dictionary:
	var direction:=target-staging
	direction.y=0.0
	if direction.length_squared()<.00001:direction=Vector3.FORWARD
	direction=direction.normalized()
	var profile:=Vector3(-direction.z,0,direction.x)
	var focus:=(staging+target)*.5+Vector3.UP*.90
	# Keep the closer, less disorienting side of the board.
	if profile.dot(camera.position-focus)<0.0:profile=-profile
	var back:=(profile+Vector3.UP*.34-direction*.18).normalized()
	var basis:=Basis.looking_at(-back,Vector3.UP)
	var aspect:=maxf(.25,float(size.x)/maxf(1.0,float(size.y)))
	var tangent:=tan(deg_to_rad(camera.fov*.5))
	var tx:=tangent*aspect if camera.keep_aspect==Camera3D.KEEP_HEIGHT else tangent
	var ty:=tangent if camera.keep_aspect==Camera3D.KEEP_HEIGHT else tangent/aspect
	var heights:Dictionary={"p":1.85,"k":2.0,"q":2.0,"n":2.2,"b":2.4,"r":2.0}
	var radii:Dictionary={"p":.52,"k":.55,"q":.65,"n":.90,"b":.90,"r":1.0}
	var dist:=3.2
	for pair in [[staging,role],[target,victim_role]]:
		var h:float=heights.get(pair[1],2.0)
		var radius:float=radii.get(pair[1],.7)
		for x in [-radius,radius]:
			for z in [-radius,radius]:
				for y in [0.0,h]:
					var p:Vector3=pair[0]+Vector3(x,y,z)-focus
					var depth:=p.dot(back)
					dist=maxf(dist,maxf(depth+absf(p.dot(basis.x))/(tx*.84),depth+absf(p.dot(basis.y))/(ty*.84)))
	return {"position":focus+back*dist,"focus":focus,"quaternion":basis.get_rotation_quaternion()}
