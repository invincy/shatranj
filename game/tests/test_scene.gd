extends SceneTree
const Main=preload("res://scripts/main.gd")
var failures:=0
var app

func check(condition: bool,title: String) -> void:
	if condition: print("PASS ",title)
	else: push_error("FAIL "+title); failures+=1

func _initialize() -> void:
	call_deferred("run")

func material_names(node: Node) -> Array[String]:
	var names: Array[String]=[]
	if node is MeshInstance3D:
		for surface in range(node.mesh.get_surface_count()):
			var material=node.mesh.surface_get_material(surface)
			if material: names.append(material.resource_name.split(".")[0])
	for child in node.get_children(): names.append_array(material_names(child))
	return names

func run() -> void:
	app=Main.new(); app.intro_enabled=false; root.add_child(app)
	await process_frame
	check(app.pieces.size()==32 and app.assets.size()==7,"All 32 original Blender models instantiated")
	check(app.stone_roles.has("haathi") and app.stone_roles.has("pyada"),"Refined Haathi and Pyada assets are selected")
	var maps_loaded=app.surface_maps.size()==9
	for pair in app.surface_maps.values(): maps_loaded=maps_loaded and pair[0]!=null and pair[1]!=null
	check(maps_loaded,"All nine physical surface texture pairs load in engine")
	for role in ["haathi","pyada"]:
		var model=app.assets[role].instantiate()
		var names=material_names(model)
		var expected=["LivingHide","LivingEar","LivingIvory","LivingCloth","LivingWood","LivingWarsteel"] if role=="haathi" else ["LivingSkin","LivingCloth","LivingLinen","LivingLeather","LivingSteel","LivingWood"]
		var separate_surfaces=true
		for name in expected: separate_surfaces=separate_surfaces and names.has(name)
		check(separate_surfaces,role+" preserves distinct anatomy, fabric and equipment material slots through Blender export")
		model.free()
	var foreground_hidden=true
	for boundary in app.court.get_children():
		if boundary.has_meta("boundary_origin") and boundary.get_meta("boundary_origin").z>0:
			foreground_hidden=foreground_hidden and not boundary.visible
	check(foreground_hidden,"Near palace arcade does not obscure the playing board")
	app._set_view(90,43,17.5)
	var side_hidden=true
	for boundary in app.court.get_children():
		if boundary.has_meta("boundary_origin") and boundary.get_meta("boundary_origin").x>0:
			side_hidden=side_hidden and not boundary.visible
	check(side_hidden,"Orbiting hides the near side gallery")
	app._view_preset("front")
	check(app.pieces[4].get_child(0).scale.y>app.pieces[3].get_child(0).scale.y and app.pieces[3].get_child(0).scale.y>1.0,"Raja and Rani have larger royal silhouettes")
	check(is_zero_approx(app.board_camera.x) and app.board_camera.z>0,"Default board faces player straight on")
	app._view_preset("top")
	check(app.view_tilt==88.0,"Overhead camera preset")
	app._set_view(28,52,18)
	check(app.view_yaw==28 and app.view_tilt==52 and app.view_distance==18,"Independent rotate, tilt and distance controls")
	app._view_preset("front")
	for role in app.assets:
		var model=app.assets[role].instantiate()
		var player=app._animation_player(model)
		check(player!=null and player.get_animation_list().size()>=6,role+" includes attack, walk and exported skeletal animations")
		model.free()
	app.cinematic=false
	var press:=InputEventMouseButton.new(); press.button_index=MOUSE_BUTTON_LEFT; press.pressed=true
	press.position=app.camera.unproject_position(app._square_pos(12))*app.board_container.size/Vector2(app.viewport.size)
	app._board_input(press)
	check(app.selected==12,"Screen tap selects e2 through camera projection")
	press.position=app.camera.unproject_position(app._square_pos(28))*app.board_container.size/Vector2(app.viewport.size)
	app._board_input(press)
	await create_timer(.8).timeout
	check(app.game.board[28]=="P" and app.pieces.has(28) and not app.busy,"Legal move synchronizes rules and visuals")
	app._undo()
	check(app.game.board[12]=="P" and app.pieces.size()==32,"Undo restores rules and complete board")
	app._new_game(true); app.cinematic=true
	app._make_move(11,14)
	await create_timer(.12).timeout
	app._set_view(15,60,18)
	check(app.camera.position.is_equal_approx(app.board_camera) and app.view_yaw==15,"Changing view mid-capture finishes animation at chosen view")
	check(not app.busy and app.game.board[14]=="R" and app.pieces.size()==5,"Skip finishes capture exactly once")
	await create_timer(.8).timeout
	check(not app.busy and app.pieces.has(14),"Stale animation callback cannot overwrite skipped result")
	app._undo()
	check(app.game.board[11]=="R" and app.game.board[14]=="p","Undo after skip restores victim")
	app._make_move(11,14)
	await create_timer(.1).timeout
	app._new_game()
	await create_timer(.8).timeout
	check(app.game.history.is_empty() and app.pieces.size()==32 and not app.busy,"Reset during capture cancels old timeline")
	app._new_game(true); app.cinematic=false
	app._make_move(11,14)
	await create_timer(.9).timeout
	check(not app.busy and app.game.history.size()==1 and app.pieces.size()==5,"Quick capture reaches same state")
	app._flip()
	check(app.camera.position.is_equal_approx(app.board_camera),"Board flip sets exact camera")
	app.game.load_fen("4k3/8/8/8/8/8/8/R3K2R w KQ - 0 1")
	app.last_move={}; app._sync_pieces(); app._update_ui()
	app._make_move(4,6)
	await create_timer(.9).timeout
	check(app.pieces.has(5) and app.pieces.has(6) and not app.pieces.has(7),"Castling updates both visual pieces")
	app.game.load_fen("4k3/8/8/8/8/8/8/R3K2R w KQ - 0 1")
	app.last_move={}; app.facing_by_square.clear(); app._sync_pieces(); app.cinematic=true
	app._make_move(4,6)
	for i in range(110):
		if not app.busy or not app.pieces.has(4) or app.pieces[4].get_meta("motion_phase","")=="standing": break
		await create_timer(.04).timeout
	check(app.busy and app.pieces.has(4) and str(app._animation_player(app.pieces[4]).assigned_animation).ends_with("idle"),"Raja stops walking after settling while the castling Haathi completes its escort")
	app._skip(); app.cinematic=false
	app.game.load_fen("4k3/8/8/3pP3/8/8/8/4K3 w - d6 0 1")
	app.last_move={}; app._sync_pieces(); app._update_ui()
	app._make_move(36,43)
	await create_timer(.9).timeout
	check(not app.pieces.has(35) and app.pieces.has(43),"En passant visual removes correct square")
	app.game.load_fen("4k3/P7/8/8/8/8/8/4K3 w - - 0 1")
	app.last_move={}; app._sync_pieces(); app._update_ui()
	app._make_move(48,56,"b")
	await create_timer(.9).timeout
	check(app.pieces[56].get_meta("piece")=="B","Promotion replaces model with selected role")
	app.game.load_fen("4k3/8/8/8/3p4/8/8/3QK3 w - - 0 1")
	app.last_move={}; app._sync_pieces(); app._update_ui(); app.cinematic=true
	var start=app.pieces[3].position
	app._make_move(3,27)
	await create_timer(.65).timeout
	check(app.pieces[3].position.is_equal_approx(start),"Rani fires from her original square")
	for i in range(260):
		if not app.busy: break
		await create_timer(.05).timeout
	check(not app.busy and app.pieces.has(27) and app.camera.position.is_equal_approx(app.board_camera),"Rani capture returns to exact board camera")
	app._impact(Vector3.ZERO,true)
	check(get_nodes_in_group("capture_effects").size()==6,"Heavy impact creates six restrained dust flecks")
	await create_timer(.7).timeout
	check(get_nodes_in_group("capture_effects").is_empty(),"Impact effects clean themselves up")
	app._new_game(); app._set_view(12,52,18)
	var original_fen=app.game.fen()
	app._start_intro()
	check(app.intro_active and app.intro_panel.visible,"Opening tour displays skippable captions")
	app._make_move(12,28)
	check(app.game.fen()==original_fen and app.game.history.is_empty(),"Tour prevents moves without changing chess state")
	await create_timer(.25).timeout
	app._end_intro()
	check(not app.intro_active and not app.intro_panel.visible and app.camera.position.is_equal_approx(app.board_camera),"Skip intro restores chosen view and enables play")
	await create_timer(1.8).timeout
	check(app.camera.position.is_equal_approx(app.board_camera),"Cancelled tour callback cannot move camera later")
	app._start_intro()
	app._set_view(-20,60,19)
	check(not app.intro_active and app.camera.position.is_equal_approx(app.board_camera),"Manual camera control safely exits intro")
	app._start_intro(); app._new_game(true)
	await create_timer(.2).timeout
	check(not app.intro_active and app.game.board[11]=="R","Demo reset safely cancels opening tour")
	app._new_game(); original_fen=app.game.fen(); app._start_intro()
	await create_timer(7.8).timeout
	check(not app.intro_active and app.game.fen()==original_fen and app.camera.position.is_equal_approx(app.board_camera),"Complete procession returns to play without modifying position")
	app._walk_study()
	await create_timer(1.1).timeout
	check(app.busy and app.game.history.size()==1 and app.pieces[11].position.x>app._square_pos(11).x,"Haathi walk study uses a real legal move and advances the rig")
	check(app.skip_button.visible,"Long Haathi movements expose Skip animation")
	await create_timer(5.0).timeout
	check(not app.busy and app.pieces.has(14) and app.game.board[14]=="R","Distance-matched Haathi walk finishes on g2")
	app._new_game(true); app.cinematic=true
	app._make_move(11,14)
	await create_timer(8.0).timeout
	check(not app.busy and app.pieces.size()==5 and app.pieces.has(14),"Full grounded Haathi capture finishes with one removed defender")
	check(app.camera.position.is_equal_approx(app.board_camera),"Grounded Haathi capture restores the chosen camera")
	check(is_equal_approx(app.pieces[14].rotation.y,PI/2),"Board refresh preserves the Haathi's arrival facing")
	app._new_game(true); app._make_move(11,14)
	await create_timer(3.85).timeout
	check(app.pieces[14].get_meta("held_by_trunk",false),"Cinematic defender is attached during the hold beat")
	app._skip()
	await create_timer(.8).timeout
	check(not app.busy and app.pieces.size()==5 and app.game.history.size()==1,"Skip during trunk attachment commits capture exactly once")
	app._undo()
	check(app.pieces.size()==6 and app.game.board[14]=="p","Undo after a held capture restores the defender")
	app._mounted_study(); app.cinematic=true
	check(app.pieces.size()==5 and app.game.board[9]=="R" and app.game.board[11]=="N" and app.game.board[13]=="B","Royal mounts study opens a legal five-piece position")
	for move in [Vector2i(11,28),Vector2i(13,34)]:
		app._mounted_study(); app._make_move(move.x,move.y)
		await create_timer(4.0).timeout
		check(not app.busy and app.pieces.has(move.y) and not app.pieces.has(move.x),"Mounted move finishes and synchronizes chess state: "+str(move))
		app._undo()
		check(app.pieces.has(move.x) and not app.pieces.has(move.y),"Mounted move undo restores source: "+str(move))
	print("SCENE_TESTS_COMPLETE failures=",failures)
	quit(failures)
