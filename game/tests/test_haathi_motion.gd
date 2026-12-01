extends SceneTree
const Main=preload("res://scripts/main.gd")
const Motion=preload("res://scripts/haathi_motion.gd")
var failures=0
var app

func check(ok: bool,label: String) -> void:
	if ok: print("PASS ",label)
	else: failures+=1; push_error("FAIL "+label)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	app=Main.new(); app.intro_enabled=false; root.add_child(app)
	await process_frame
	app._new_game(true)
	var elephant=app.pieces[11]; elephant.rotation.y=PI
	var target=app._square_pos(14)
	var state=Motion.travel_state(elephant,target,3.5)
	var rig=state.rig
	Motion.travel_frame(0,elephant,state)
	check(is_equal_approx(elephant.rotation.y,PI),"Travel begins at the existing facing, without an instant turn")
	var initial_feet=Motion.feet_world(rig)
	Motion.travel_frame(.12,elephant,state)
	var turned_feet=Motion.feet_world(rig)
	check(elephant.rotation.y<PI and elephant.rotation.y>PI/2 and elephant.position.is_equal_approx(state.start),"Elephant turns gradually before travelling")
	var planted=true
	for foot in ["front_l","hind_r","front_r"]:
		planted=planted and turned_feet[foot].origin.distance_to(initial_feet[foot].origin)<.003
	check(planted,"Three supporting feet remain planted during the first turning step")
	check(turned_feet.hind_l.origin.y>initial_feet.hind_l.origin.y+.01,"Turning foot lifts from the tile")
	Motion.travel_frame(state.duration-.23,elephant,state)
	check(elephant.position.is_equal_approx(target) and elephant.get_meta("motion_phase")=="settle","Feet settle after root movement stops")
	Motion.travel_frame(state.duration,elephant,state)
	check(is_equal_approx(elephant.rotation.y,PI/2),"Arrival preserves the direction of travel")
	var feet=Motion.feet_world(rig); var rest=Motion.rest_feet(rig); var settled=true
	for foot in Motion.FEET: settled=settled and feet[foot].origin.distance_to(rest[foot].origin)<.003
	check(settled,"All four feet finish in a grounded standing pose")
	app._new_game(true)
	elephant=app.pieces[11]; var victim=app.pieces[14]
	elephant.position=target-Vector3.RIGHT
	elephant.rotation.y=PI/2
	var capture=Motion.capture_state(elephant,victim,true)
	var victim_start: Vector3=victim.position
	Motion.capture_frame(.299,elephant,victim,capture)
	check(victim.position.is_equal_approx(victim_start),"Defender stays grounded until trunk contact")
	Motion.capture_frame(.30,elephant,victim,capture)
	check(victim.position.distance_to(victim_start)<.03,"First grip connects without teleporting the defender")
	Motion.capture_frame(.55,elephant,victim,capture)
	var tip=Motion.trunk_tip(capture.rig)
	check((victim.position+capture.grip_offset).distance_to(tip)<.003 and victim.position.y>victim_start.y+.4,"Lifted defender follows the actual trunk tip")
	check(capture.contact_error<.025,"Trunk reaches its choreographed lift target")
	Motion.capture_frame(.75,elephant,victim,capture)
	check(capture.released and not victim.get_meta("held_by_trunk"),"Defender detaches at the release beat")
	Motion.capture_frame(1,elephant,victim,capture)
	check(capture.impact and victim.position.x>victim_start.x+.5,"Release lands beyond the capture square")
	app._new_game(true); elephant=app.pieces[11]; victim=app.pieces[14]
	var shove=Motion.capture_state(elephant,victim,false)
	Motion.capture_frame(.7,elephant,victim,shove)
	check(victim.position.y<.16 and not shove.released,"Large defenders use a grounded shove instead of a trunk lift")
	print("HAATHI_MOTION_TESTS_COMPLETE failures=",failures)
	quit(failures)
