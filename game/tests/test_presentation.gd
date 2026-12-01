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
	camera.fov=50.0
	for size in [Vector2i(360,640),Vector2i(390,844),Vector2i(960,540)]:
		for pair in [[Vector3(0,0,0),Vector3(1,0,1),"p","p"],[Vector3(-3,0,-3),Vector3(3,0,3),"q","r"]]:
			var shot=Camera.shot(camera,pair[0],pair[1],pair[2],pair[3],size)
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
	print("PASS pawn blend endpoint and initial pose")
	quit()
