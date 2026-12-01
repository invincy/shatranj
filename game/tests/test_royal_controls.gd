extends SceneTree
const Main=preload("res://scripts/main.gd")
var failures:=0
var app
func check(ok: bool,label: String) -> void:
	if ok: print("PASS ",label)
	else:failures+=1;push_error("FAIL "+label)
func _initialize():call_deferred("run")
func wait_move(seconds: float):
	var end=Time.get_ticks_msec()+int(seconds*1000)
	while app.busy and Time.get_ticks_msec()<end:await create_timer(.04).timeout
func silent() -> bool:
	for voice in app.sound.voices:
		if voice.playing:return false
	return true
func run():
	app=Main.new();app.intro_enabled=false;root.add_child(app);await process_frame
	app.sound.set_muted(false);app.sound.set_volume(.35)
	for role in ["k","q"]:
		for delay in [.08,1.0,2.0]:
			app.cinematic=true;app._royal_walk_study(role)
			var target=38 if role=="q" else 20
			check(app.busy and app.skip_button.visible,role+" footwork study exposes skip")
			await create_timer(delay).timeout;app._skip();await create_timer(.10).timeout
			check(not app.busy and app.game.history.size()==1 and app.pieces.has(target),role+" skip at "+str(delay)+" lands exactly once")
			check(silent() and get_nodes_in_group("capture_effects").is_empty(),role+" skip stops footsteps/effects")
			app._undo();await process_frame
			check(app.pieces.has(11) and app.game.history.is_empty(),role+" undo restores pre-walk position")
		app._royal_walk_study(role);await create_timer(1).timeout;app._new_game();await create_timer(.4).timeout
		check(app.pieces.size()==32 and app.game.history.is_empty() and not app.busy and silent(),role+" new game cancels walking and footfalls")
		app.cinematic=false;app._royal_walk_study(role);await wait_move(1)
		check(not app.busy and app.game.history.size()==1,role+" fast move still completes below one second")
		app.cinematic=true;app._royal_walk_study(role);await wait_move(12)
		check(not app.busy and app.game.history.size()==1,role+" full stepped study completes without user intervention")
		check(app.camera.position.is_equal_approx(app.board_camera),role+" study returns to the chosen board view")
	print("ROYAL_CONTROLS_TESTS_COMPLETE failures=",failures);quit(failures)
