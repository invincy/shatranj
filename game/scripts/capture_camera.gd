extends RefCounted
## Orbit around a moving focal point rather than cutting a chord across the
## board. The world stays upright during a push-in from a near-top view.
static func glide(camera:Camera3D,t:float,start:Vector3,target:Vector3,start_q:Quaternion,end_q:Quaternion)->void:
	if t<=0.0 or t>=1.0:
		camera.position=start if t<=0.0 else target
		camera.quaternion=start_q if t<=0.0 else end_q
		return
	var a:=Basis(start_q).z
	var b:=Basis(end_q).z
	if a.y<=.02 or b.y<=.02:
		camera.position=start.lerp(target,t)
		camera.quaternion=start_q.slerp(end_q,t)
		return
	var radius_a:=maxf(.25,(start.y-.90)/a.y)
	var radius_b:=maxf(.25,(target.y-.90)/b.y)
	var focus:=(start-a*radius_a).lerp(target-b*radius_b,t)
	var azimuth:=lerp_angle(atan2(a.x,a.z),atan2(b.x,b.z),t)
	var pitch:=lerpf(asin(clampf(a.y,0,.99999)),asin(clampf(b.y,0,.99999)),t)
	var back:=Vector3(sin(azimuth)*cos(pitch),sin(pitch),cos(azimuth)*cos(pitch))
	# A geometric radius keeps the apparent enlargement even across long dives.
	camera.position=focus+back*exp(lerpf(log(radius_a),log(radius_b),t))
	camera.basis=Basis.looking_at(-back,Vector3.UP)

## Portrait-safe single-camera framing. No extra viewport, lights or render pass.
## All positions are in the existing board world's coordinate space.
static func shot(camera:Camera3D, staging:Vector3, target:Vector3, role:String, victim_role:String, size:Vector2i,others:Array=[])->Dictionary:
	var direction:=target-staging
	direction.y=0.0
	if direction.length_squared()<.00001:direction=Vector3.FORWARD
	direction=direction.normalized()
	var profile:=Vector3(-direction.z,0,direction.x)
	var toss:=role=="r" and victim_role in ["p","q"]
	var focus:=(staging+target)*.5+Vector3.UP*(1.13 if toss else .90)
	# Keep the closer, less disorienting side of the board.
	var home:=camera.basis.z
	if profile.dot(home)<0.0:profile=-profile
	# From a player's end of the file keep a little of their original heading,
	# especially on a long queen shot. Riders need extra clearance for weapons.
	var lean:=.36 if role=="q" else .22
	if direction.dot(home)<0.0:lean=-lean
	var lift:=.28 if toss else (.44 if role in ["n","b"] else .37)
	# Check both shoulders before committing to a close-up. A neighbouring
	# figure can block a shot even when the two fighters fit the screen.
	var back:=(profile+Vector3.UP*lift+direction*lean).normalized()
	var best:=INF
	if not others.is_empty():
		for side in [1.0,-1.0]:
			for offset in [lean,-lean,0.0]:
				var view:Vector3=(profile*side+Vector3.UP*lift+direction*offset).normalized()
				var cost:=.4*(1.0-view.dot(home))+.08*absf(offset-lean)
				for extra in others:
					var kind=str(extra.get_meta("piece","")).to_lower()
					var broad:bool=kind in ["r","b","n"]
					var top:=1.28 if kind=="p" else (2.04 if broad else 1.65)
					for actor in [staging,target,staging.lerp(target,.5)]:
						var delta:Vector3=extra.position-actor
						var across:=Vector3(view.x,0,view.z).normalized()
						var depth:=delta.dot(across)
						if depth<.1 or depth>6.0:continue
						var separation:=absf(delta.dot(across.cross(Vector3.UP)))
						var reach:=1.12 if broad else .90
						var ray_y:=.78+depth*view.y/Vector2(view.x,view.z).length()
						if ray_y<top and separation<reach:
							cost+=(reach-separation)*minf(1.0,(top-ray_y)*3.0)*4
				if cost<best:
					best=cost;back=view
	var basis:=Basis.looking_at(-back,Vector3.UP)
	var aspect:=maxf(.25,float(size.x)/maxf(1.0,float(size.y)))
	var tangent:=tan(deg_to_rad(camera.fov*.5))
	var tx:=tangent*aspect if camera.keep_aspect==Camera3D.KEEP_HEIGHT else tangent
	var ty:=tangent if camera.keep_aspect==Camera3D.KEEP_HEIGHT else tangent/aspect
	var heights:Dictionary={"p":1.48,"k":2.0,"q":1.82,"n":2.36,"b":2.4,"r":1.88}
	var radii:Dictionary={"p":.52,"k":.55,"q":.65,"n":.90,"b":.90,"r":1.0}
	var dist:=2.65
	for pair in [[staging,role],[target,victim_role]]:
		var h:float=heights.get(pair[1],2.0)
		if toss and pair[0]==target:h+=.95
		var radius:float=radii.get(pair[1],.7)
		for x in [-radius,radius]:
			for z in [-radius,radius]:
				for y in [0.0,h]:
					var p:Vector3=pair[0]+Vector3(x,y,z)-focus
					var depth:=p.dot(back)
					dist=maxf(dist,maxf(depth+absf(p.dot(basis.x))/(tx*.935),depth+absf(p.dot(basis.y))/(ty*.91)))
	return {"position":focus+back*dist,"focus":focus,"quaternion":basis.get_rotation_quaternion()}
