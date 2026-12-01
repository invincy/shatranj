extends SceneTree
const Main=preload("res://scripts/main.gd")
const Motion=preload("res://scripts/royal_motion.gd")
const Rig=preload("res://scripts/haathi_motion.gd")
func _initialize():call_deferred("run")
func vector(v: Vector3) -> Array:return [v.x,v.y,v.z]
func run():
	var app=Main.new();app.intro_enabled=false;root.add_child(app);await process_frame
	var result={}
	for role in ["k","q"]:
		app._mount_portrait(role)
		var node: Node3D=app.pieces[11];node.rotation.y=0
		var state=Motion.travel_state(node,node.position+Vector3(0,0,1.0),2.0)
		for phase in [.12,.18,.25,.4]:
			Motion.travel_frame(state.turn_time+Motion.ANTICIPATION+state.walk_time*phase,node,state)
			var bones={};var rig=state.rig
			for name in rig.bones:
				var m: Transform3D=rig.skeleton.get_bone_global_pose(rig.bones[name])
				bones[name]=[vector(m.basis.x),vector(m.basis.y),vector(m.basis.z),vector(m.origin)]
			result[role+"_"+str(phase)]={"bones":bones,"phase":phase}
	var file=FileAccess.open("user://royal-qa21.json",FileAccess.WRITE);file.store_string(JSON.stringify(result));file.close();quit()
