extends SceneTree
const Repair = preload("res://scripts/court_rig_repair.gd")
func _initialize():call_deferred("run")
func find(n:Node,klass:String):
	if n.is_class(klass):return n
	for c in n.get_children():
		var r=find(c,klass)
		if r:return r
	return null
func run():
	for role in ["green_pyada","orange_pyada","green_haathi","orange_haathi"]:
		var root=load("res://assets/court/"+role+".glb").instantiate()
		get_root().add_child(root)
		var m:MeshInstance3D=find(root,"MeshInstance3D")
		var old: ArrayMesh=m.mesh
		var p:AnimationPlayer=find(root,"AnimationPlayer")
		var sk:Skeleton3D=find(root,"Skeleton3D")
		var report=Repair.repair(m,role.split("_")[1])
		assert(not report.is_empty(),role)
		assert(m.mesh.get_surface_count()==old.get_surface_count())
		assert(m.mesh.surface_get_material(0)==old.surface_get_material(0))
		var a=m.mesh.surface_get_arrays(0)
		var oa=old.surface_get_arrays(0)
		assert(a[Mesh.ARRAY_INDEX]==oa[Mesh.ARRAY_INDEX])
		assert(a[Mesh.ARRAY_TEX_UV]==oa[Mesh.ARRAY_TEX_UV])
		var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var b:PackedInt32Array=a[Mesh.ARRAY_BONES]
		var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
		for i in v.size():
			var sum:=0.0
			for j in 4:sum+=w[i*4+j]
			assert(absf(sum-1.0)<.01,role+" normalized weights")
		if role.ends_with("pyada"):
			assert(report.spear_vertices>300 and report.skirt_vertices>0 and report.grip_vertices>0)
			# Verify the spear head, not the shaft base, points forward in
			# the existing animated capture at its midpoint.
			var apex=Vector3.ZERO
			var base=Vector3.ZERO
			var high=-INF
			var low=INF
			var hand=sk.find_bone("hand_r")
			for i in v.size():
				if b[i*4]!=hand or w[i*4]<.99:continue
				if v[i].y>high:high=v[i].y;apex=v[i]
				if v[i].y<low:low=v[i].y;base=v[i]
			p.play("attack")
			p.seek(p.get_animation("attack").length*.5,true)
			sk.force_update_all_bone_transforms()
			var pose=sk.get_bone_global_pose(hand)*m.skin.get_bind_pose(hand)
			assert((pose*apex).z>(pose*base).z+.8,"spear head forward")
			assert(Repair.spear_tip(root) is Vector3,"actual spear tip lookup")
		else:
			assert(report.trunk_vertices>0 and report.rear_vertices>0)
			for i in v.size():
				if v[i].z>.44 and v[i].y<.50:
					for j in 4:assert(b[i*4+j] not in [11,14] or w[i*4+j]<.01)
			assert(m.mesh.get_aabb().position.y>=old.get_aabb().position.y-.00001)
		print("PASS ",role," ",report)
		root.queue_free()
	quit(0)
