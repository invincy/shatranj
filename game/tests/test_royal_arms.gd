extends SceneTree
const Main=preload("res://scripts/main.gd")
var failures:=0

func check(ok: bool,label: String) -> void:
	if ok: print("PASS ",label)
	else: push_error("FAIL "+label); failures+=1

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var app=Main.new(); app.intro_enabled=false; root.add_child(app)
	await process_frame
	for role in ["q","k"]:
		app._mount_portrait(role)
		var piece: Node3D=app.pieces[11]
		var rig: Skeleton3D=app._royal_skeleton(piece)
		for bone in ["forearm_l","forearm_r","hand_l","hand_r"]:
			check(rig.find_bone(bone)>=0,role+" exports articulated "+bone)
		app._animate(piece,"attack")
		var player: AnimationPlayer=app._animation_player(piece)
		player.advance(.15); player.seek(.74,true); player.pause()
		await process_frame
		check(player.current_animation_length>1.5,role+" exports full anticipation and recovery")
		var mantle=rig.find_bone("mantle_tip")
		check(mantle>=0 and rig.get_bone_pose_rotation(mantle).get_angle()>.001,role+" mantle responds during the attack")
		if role=="q":
			var held=piece.find_children("RoyalHeldArrow*","MeshInstance3D",true,false)
			check(held.size()==1,"Rani has one separately controlled nocked arrow")
			check(held.size()==1 and held[0].get_aabb().size.length()<.9,"Held-arrow mesh contains the projectile, not the royal body")
			app._held_arrow(piece,false)
			check(held.size()==1 and not held[0].visible,"Release hides only the held arrow")
			var body_visible=false
			for model in piece.find_children("*","MeshInstance3D",true,false):
				if model.visible and model.get_aabb().size.length()>1.0: body_visible=true
			check(body_visible,"Queen and bowstring remain visible after release")
			var socket=rig.find_bone("bow_draw")
			check(socket>=0 and app._bow_release_point(piece).distance_to(rig.to_global(rig.get_bone_global_pose(socket).origin))<.001,"Projectile starts at animated bowstring socket")
	app._mount_portrait("k",false)
	check(app.pieces[11].get_meta("model_variant")=="raja","Saffron king uses the wrapped-turban model")
	app._mount_portrait("k",true)
	check(app.pieces[11].get_meta("model_variant")=="raja_mughal","Emerald king uses the distinct court model")
	check(app._royal_skeleton(app.pieces[11]).find_bone("mantle_tip")>=0,"Emerald king retains animated cloth joints")
	app._royal_encounter("q"); app.cinematic=true
	app._make_move(11,27)
	var saw_projectile=false
	for i in range(180):
		await create_timer(.02).timeout
		for effect in get_nodes_in_group("capture_effects"):
			if str(effect.name)=="RoyalProjectile": saw_projectile=true
		if saw_projectile or not app.busy: break
	check(app.busy and saw_projectile,"Royal capture produces its release effect")
	app._skip()
	await create_timer(.35).timeout
	check(not app.busy and app.game.history.size()==1 and app.pieces.has(27),"Skip around arrow release commits one capture")
	check(get_nodes_in_group("capture_effects").is_empty(),"Skip cleans up royal projectile effects")
	app._undo()
	check(app.game.board[11]=="Q" and app.game.board[27]=="p","Undo restores both royal encounter pieces")
	print("ROYAL_ARMS_TESTS_COMPLETE failures=",failures)
	quit(failures)
