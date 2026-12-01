extends SceneTree
const Repair=preload("court_rig_repair.gd")
func _initialize():call_deferred("run")
func run():
	for role in ["green_pyada","green_haathi"]:
		for fixed in [false,true]:
			var model=load("res://assets/court/"+role+".glb").instantiate()
			get_root().add_child(model)
			if fixed:Repair.apply(model,role.split("_")[1])
			var document=GLTFDocument.new()
			var state=GLTFState.new()
			var result=document.append_from_scene(model,state)
			assert(result==OK)
			result=document.write_to_filesystem(state,"/tmp/"+role+("_fixed" if fixed else "_before")+".glb")
			assert(result==OK)
			model.queue_free()
			await process_frame
	quit()
