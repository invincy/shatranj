extends RefCounted
## Portrait-safe single-camera framing. No extra viewport, lights or render pass.
## All positions are in the existing board world's coordinate space.
static func shot(camera:Camera3D, staging:Vector3, target:Vector3, role:String, victim_role:String, size:Vector2i)->Dictionary:
	var direction:=target-staging
	direction.y=0.0
	if direction.length_squared()<.00001:direction=Vector3.FORWARD
	direction=direction.normalized()
	var profile:=Vector3(-direction.z,0,direction.x)
	var focus:=(staging+target)*.5+Vector3.UP*(1.10 if role=="r" else .84)
	# Keep the closer, less disorienting side of the board.
	if profile.dot(camera.position-focus)<0.0:profile=-profile
	var back:=(profile+Vector3.UP*.43-direction*.35).normalized()
	var basis:=Basis.looking_at(-back,Vector3.UP)
	var aspect:=maxf(.25,float(size.x)/maxf(1.0,float(size.y)))
	var tangent:=tan(deg_to_rad(camera.fov*.5))
	var tx:=tangent*aspect if camera.keep_aspect==Camera3D.KEEP_HEIGHT else tangent
	var ty:=tangent if camera.keep_aspect==Camera3D.KEEP_HEIGHT else tangent/aspect
	var heights:Dictionary={"p":1.55,"k":1.84,"q":1.82,"n":2.04,"b":2.12,"r":1.92}
	var radii:Dictionary={"p":.48,"k":.5,"q":.60,"n":.76,"b":.78,"r":.84}
	var dist:=2.15
	for pair in [[staging,role],[target,victim_role]]:
		var h:float=heights.get(pair[1],2.0)
		if role=="r" and pair[0]==target:h+=.7
		var radius:float=radii.get(pair[1],.7)
		for x in [-radius,radius]:
			for z in [-radius,radius]:
				for y in [0.0,h]:
					var p:Vector3=pair[0]+Vector3(x,y,z)-focus
					var depth:=p.dot(back)
					dist=maxf(dist,maxf(depth+absf(p.dot(basis.x))/(tx*.90),depth+absf(p.dot(basis.y))/(ty*.90)))
	return {"position":focus+back*dist,"focus":focus,"quaternion":basis.get_rotation_quaternion()}

# Keep the same screen direction when cutting from the archer to the defender.
static func portrait(wide:Dictionary,subject:Vector3,role:String,camera:Camera3D,size:Vector2i)->Dictionary:
	var fit=shot(camera,subject,subject,role,role,size)
	var distance:float=fit.position.distance_to(fit.focus)
	var focus:=subject+Vector3.UP*.88
	var basis:=Basis(wide.quaternion)
	return {"position":focus+basis.z*distance,"focus":focus,"quaternion":wide.quaternion}
