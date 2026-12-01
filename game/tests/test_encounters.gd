extends SceneTree
const Main=preload("res://scripts/main.gd")
const Motion=preload("res://scripts/mounted_motion.gd")
const Rig=preload("res://scripts/haathi_motion.gd")
var failures=0
var app

func check(ok: bool,label: String) -> void:
	if ok: print("PASS ",label)
	else: failures+=1; push_error("FAIL "+label)

func _initialize() -> void: call_deferred("run")

func setup(attacker: String,defender: String) -> void:
	app._new_game(true)
	app.game=Main.Rules.new("7k/8/8/8/4"+defender+"3/8/3"+attacker+"4/K7 w - - 0 1")
	app._sync_pieces()

func run() -> void:
	app=Main.new(); app.intro_enabled=false; root.add_child(app); await process_frame
	for role in ["N","B"]:
		for defender in ["p","n","r"]:
			setup(role,defender)
			var attacker: Node3D=app.pieces[11]; var victim: Node3D=app.pieces[28]
			var direction=(victim.position-attacker.position).normalized()
			attacker.position=Motion.staging(attacker,victim,direction)
			attacker.rotation.y=atan2(direction.x,direction.z)
			var state=Motion.capture_state(attacker,victim,direction)
			var original: Vector3=victim.position
			var fen=app.game.fen()
			Motion.capture_frame(.40,attacker,victim,state)
			check(victim.position.is_equal_approx(original) and not state.impact,role+" vs "+defender+": defender waits for blade contact")
			Motion.capture_frame(Motion.CONTACT,attacker,victim,state)
			print("BLADE_CONTACT ",role," vs ",defender," error=",state.contact_error)
			check(state.contact_error<.025,role+" vs "+defender+": talwar reaches the target surface")
			var weapon: Transform3D=state.rig.skeleton.get_bone_global_pose(state.rig.bones.weapon)
			check(absf((weapon*state.tip_local-weapon.origin).length()-state.tip_radius)<.001,"Sword/arm length remains rigid during contact")
			Motion.capture_frame(.80,attacker,victim,state)
			check(victim.position.distance_to(original)>.08 and is_equal_approx(victim.position.y,original.y),"Defender recoils after impact without sinking below the board")
			Motion.capture_frame(1,attacker,victim,state)
			check(app.game.fen()==fen,"Encounter presentation never changes chess state")
	setup("N","p")
	var attacker: Node3D=app.pieces[11]
	var travel=Motion.travel_state(attacker,app._square_pos(28),1.6)
	Motion.travel_frame(0,attacker,travel); var feet=Rig.feet_world(travel.rig)
	Motion.travel_frame(.05,attacker,travel); var after=Rig.feet_world(travel.rig)
	check(after.front_l.origin.distance_to(feet.front_l.origin)<.003 and after.hind_r.origin.distance_to(feet.hind_r.origin)<.003,"Mounted turn keeps supporting feet planted")
	Motion.travel_frame(travel.duration,attacker,travel)
	check(attacker.position.is_equal_approx(travel.target) and attacker.get_meta("motion_phase")=="standing","Mounted approach ends in a settled stance")
	setup("N","p"); app.cinematic=true; app._make_move(11,28)
	var deadline=Time.get_ticks_msec()+20000
	while app.busy and Time.get_ticks_msec()<deadline:await process_frame
	check(not app.busy and app.pieces.has(28) and app.game.history.size()==1 and app.pieces.size()==3,"Full Ghoda encounter commits exactly one capture")
	check(app.camera.position.is_equal_approx(app.board_camera),"Mounted encounter returns to the chosen board view")
	app._undo(); app._make_move(11,28)
	await create_timer(2.6).timeout; app._skip(); await create_timer(.3).timeout
	check(not app.busy and app.game.history.size()==1 and app.pieces.size()==3,"Skip cancels the mounted encounter without duplicate state changes")
	app._undo()
	check(app.game.board[11]=="N" and app.game.board[28]=="p" and app.pieces.size()==4,"Undo restores rider and defender after the encounter")
	print("ENCOUNTER_TESTS_COMPLETE failures=",failures); quit(failures)
