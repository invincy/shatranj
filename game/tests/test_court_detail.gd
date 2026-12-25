extends SceneTree

const Main = preload("res://scripts/main.gd")
const Rig = preload("res://scripts/haathi_motion.gd")
const Repair = preload("res://scripts/court_rig_repair.gd")
var failures := 0

func _initialize():
	call_deferred("run")

func check(ok: bool,message: String):
	if not ok:
		failures += 1
		push_error(message)

func run():
	var app = Main.new()
	app.intro_enabled = false
	root.add_child(app)
	await process_frame
	var rims := {}
	var ornaments := {}
	for piece in app.pieces.values():
		var variant: String = piece.get_meta("model_variant")
		var team := variant.get_slice("_",0)
		var rim: MeshInstance3D = piece.get_node("CourtPedestal/InlaidRim")
		var sk: Skeleton3D = Rig.find_skeleton(piece)
		var item: MeshInstance3D = sk.get_node("Headdress/Regalia")
		for part in [item,rim]:
			check(part.layers==3 and part.mesh.get_surface_count()==1,variant+" one surface under character lighting")
			check(part.mesh.get_aabb().size.y>.01,variant+" nonempty assembly")
		check(rims.get(team,rim.mesh)==rim.mesh,variant+" shares its army's turned rim")
		check(ornaments.get(variant,item.mesh)==item.mesh,variant+" shares ornament geometry")
		rims[team] = rim.mesh
		if ornaments.has(variant):continue
		ornaments[variant] = item.mesh
		var skin: Skin
		for mesh in piece.find_children("*","MeshInstance3D",true,false):
			if mesh.skin:
				skin = mesh.skin
				break
		var head := sk.find_bone("head")
		var bind := skin.get_bind_pose(Repair._binding(skin,"head"))
		var player: AnimationPlayer = Rig.find_player(piece)
		player.play("attack",0)
		player.pause()
		for t in [0.0,.45,.9]:
			player.seek(player.current_animation_length*t,true)
			await process_frame
			var expected := sk.global_transform*sk.get_bone_global_pose(head)*bind
			check(item.global_transform.is_equal_approx(expected),variant+" bound to head throughout attack")
	check(ornaments.size()==12 and rims.size()==2,"full set")
	check(rims.values()[0]!=rims.values()[1],"distinct rims")
	app.queue_free()
	await process_frame
	print("Court details: ",ornaments.size()," variants, ",rims.size()," rims, ",failures," failures")
	quit(failures)
