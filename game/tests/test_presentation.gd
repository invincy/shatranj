extends SceneTree
const Bridge=preload("res://scripts/pawn_pose_bridge.gd")
const Camera=preload("res://scripts/capture_camera.gd")
func _initialize():call_deferred("run")
func run():
	var node:=Node3D.new()
	get_root().add_child(node)
	var model=load("res://assets/court/green_pyada.glb").instantiate()
	node.add_child(model)
	var motion=load("res://scripts/pyada_motion.gd")
	var poses=Bridge.snapshot(node)
	var state=motion.travel_state(node,Vector3(1,0,1),.9)
	motion.travel_frame(0.0,node,state)
	Bridge.blend(node,poses,0.0)
	var initial=Bridge.snapshot(node)
	for i in poses.size():assert(initial[i].is_equal_approx(poses[i]))
	for i in 50:
		var t:float=state.duration*float(i)/49.0
		motion.travel_frame(t,node,state)
		Bridge.blend(node,poses,t)
	assert(node.position.is_equal_approx(Vector3(1,0,1)))
	var camera:=Camera3D.new()
	get_root().add_child(camera)
	camera.position=Vector3(0,12,12)
	camera.look_at(Vector3.ZERO)
	camera.fov=50.0
	var origin:=camera.position
	var rotation:=camera.quaternion
	for size in [Vector2i(360,640),Vector2i(390,844),Vector2i(960,540)]:
		for pair in [[Vector3(0,0,0),Vector3(1,0,1),"p","p"],[Vector3(-3,0,-3),Vector3(3,0,3),"q","r"]]:
			var shot=Camera.shot(camera,pair[0],pair[1],pair[2],pair[3],size)
			for i in 21:
				Camera.glide(camera,float(i)/20,origin,shot.position,rotation,shot.quaternion)
				assert(camera.position.y>1.0 and camera.position.is_finite())
				assert(absf(camera.basis.x.y)<.001,"the horizon stays level")
			assert(camera.position.is_equal_approx(shot.position))
			Camera.glide(camera,1.0,shot.position,origin,shot.quaternion,rotation)
			assert(camera.position.is_equal_approx(origin) and camera.quaternion.is_equal_approx(rotation))
			var basis=Basis(shot.quaternion)
			var tx=tan(deg_to_rad(camera.fov*.5))*float(size.x)/size.y
			var ty=tan(deg_to_rad(camera.fov*.5))
			for center in [pair[0],pair[1]]:
				for x in [-.5,.5]:
					for z in [-.5,.5]:
						for y in [0.,1.8]:
							var v:Vector3=basis.inverse()*(center+Vector3(x,y,z)-shot.position)
							assert(v.z<0)
							assert(absf(v.x/-v.z)<tx and absf(v.y/-v.z)<ty)
		print("PASS capture framing ",size)
	# A king at e1 used to hide the queen's firing hand for d2 x g2.
	camera.keep_aspect=Camera3D.KEEP_WIDTH
	camera.position=Vector3(0,12,8)
	camera.look_at(Vector3.ZERO)
	var king:=Node3D.new();king.position=Vector3(.5,0,3.5);king.set_meta("piece","K");root.add_child(king)
	var arrow=Camera.shot(camera,Vector3(-.5,0,2.5),Vector3(2.5,0,2.5),"q","p",Vector2i(320,520),[king])
	assert(arrow.position.z<2.5,"the camera clears the piece in front of the bow")
	king.queue_free()
	print("PASS pawn blend endpoint and initial pose")
	quit()
