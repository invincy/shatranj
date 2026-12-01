extends SceneTree
const Main=preload("res://scripts/main.gd")
const Motion=preload("res://scripts/royal_motion.gd")
var failures:=0
var app
func check(ok: bool,label: String) -> void:
	if ok: print("PASS ",label)
	else: failures+=1; push_error("FAIL "+label)
func _initialize() -> void: call_deferred("run")
func quiet() -> bool:
	for voice in app.sound.voices:
		if voice.playing: return false
	return not app.sound.call_voice.playing
func wait_move(seconds: float) -> void:
	var limit=Time.get_ticks_msec()+int(seconds*1000)
	while app.busy and Time.get_ticks_msec()<limit: await create_timer(.05).timeout
func run() -> void:
	app=Main.new(); app.intro_enabled=false; root.add_child(app); await process_frame
	app.sound.set_muted(false); app.sound.set_volume(.35)
	check(app.sound.voices.size()==6 and app.sound.streams.size()==13 and app.sound.call_voice!=null,"Audio keeps six foley voices plus an independent animal voice and thirteen cues")
	for role in ["q","k"]:
		app._mount_portrait(role)
		var node: Node3D=app.pieces[11]
		var initial=node.position; var yaw=node.rotation.y
		var target=initial+Vector3(4,0,0)
		var state=Motion.travel_state(node,target,app._travel_time(node,target,.35))
		var fen=app.game.fen()
		Motion.travel_frame(.01,node,state)
		check(absf(node.rotation.y-yaw)<.01 and node.position==initial,role+" anticipates the turn without snapping or translating")
		Motion.travel_frame(state.turn_time+.16+state.walk_time*.5,node,state)
		check(node.position.distance_to(initial.lerp(target,.5))<.001,role+" distance-sampled walk reaches the midpoint")
		Motion.travel_frame(state.duration,node,state)
		check(node.position.distance_to(target)<.001 and node.get_meta("motion_phase")=="standing",role+" settles at its exact destination")
		check(app.game.fen()==fen,role+" movement presentation does not mutate chess state")
		if role=="q":
			var rig: Skeleton3D=app._royal_skeleton(node)
			check(rig.find_bone("bow_string_lower")>=0 and rig.find_bone("bow_string_upper")>=0,"Exported Rani has two anchored string joints")
	for role in ["p","n","b","r","q","k"]:
		if role in ["q","k"]: app._royal_encounter(role)
		elif role=="p": app._pyada_study()
		elif role=="r": app._new_game(true)
		else: app._encounter_study(role)
		app.cinematic=true
		var move=Vector2i(11,27) if role=="q" else (Vector2i(11,19) if role=="k" else (Vector2i(11,20) if role=="p" else (Vector2i(11,14) if role=="r" else (Vector2i(11,28) if role=="n" else Vector2i(13,34)))))
		# Use the legal destination of the built-in encounter fixtures.
		if role=="n": move=Vector2i(11,28)
		app.sound.events.clear(); app._make_move(move.x,move.y)
		await wait_move(18)
		check(not app.busy and app.game.history.size()==1,role+" full encounter completes exactly one legal capture")
		var cue="bow" if role=="q" else ("blade" if role in ["k","n","b"] else ("heavy" if role=="r" else "hit"))
		check(app.sound.events.has(cue),role+" emits its contact-specific cue")
		app._undo(); await process_frame
		check(quiet() and get_nodes_in_group("capture_effects").is_empty(),role+" undo clears voices and effects")
	app._royal_encounter("q");app.cinematic=true;app._make_move(11,27)
	await create_timer(1.4).timeout;app._skip();await create_timer(.5).timeout
	check(quiet() and get_nodes_in_group("capture_effects").is_empty() and app.game.history.size()==1,"Skip cancels royal audio/effects without duplicate commit")
	app._undo();app._make_move(11,27);await create_timer(.7).timeout;app._new_game()
	await create_timer(1.5).timeout
	check(quiet() and get_nodes_in_group("capture_effects").is_empty() and app.pieces.size()==32 and app.game.history.is_empty(),"New game cancels in-flight royal callbacks")
	app.sound.play("heavy");app.sound.set_muted(true);check(quiet(),"Mute stops active voices immediately")
	var count=app.sound.events.size();app.sound.play("bow");check(app.sound.events.size()==count,"Mute suppresses subsequent cues")
	app.sound.set_muted(false);app.sound.set_volume(0);app.sound.play("blade");check(quiet(),"Zero volume remains silent")
	app.sound.set_volume(.35)
	app._royal_encounter("q");app.cinematic=false;app._make_move(11,27)
	await wait_move(2)
	check(not app.busy and app.game.history.size()==1,"Fast royal capture remains below two seconds")
	app._undo();await process_frame
	for black in [false,true]:
		app._mount_portrait("k",black)
		var king: Node3D=app.pieces[11]; king.rotation.y=0
		app._animate(king,"attack")
		var player: AnimationPlayer=app._animation_player(king)
		player.advance(.15);player.seek(.8,true);player.pause();await process_frame
		var tip: Vector3=app._weapon_contact(king,"k")-king.position
		check(tip.z>.55 and tip.z<.85 and absf(tip.x)<.10 and tip.y>.7 and tip.y<1.2,"King blade cue follows the animated tip: "+str(black))
	app._new_game(true);app.game=Main.Rules.new("7k/8/8/8/8/8/R7/K7 w - - 0 1")
	app._sync_pieces();app.cinematic=false;app.sound.events.clear();app._make_move(8,15)
	await wait_move(2)
	check(app.sound.events.has("check") and app.game.in_check(),"Check cue follows a legally checked position")
	app._new_game();app.cinematic=false
	for move in [Vector2i(13,21),Vector2i(52,36),Vector2i(14,30),Vector2i(59,31)]:
		app._make_move(move.x,move.y);await wait_move(3)
	check(app.game.outcome()=="checkmate" and app.sound.events.has("mate") and app.game.board.has("K") and app.game.board.has("k"),"Checkmate cue ends the game without capturing either king")
	app._undo();await process_frame
	check(quiet() and app.game.outcome()!="checkmate","Undo cancels the terminal cue and restores play")
	app._new_game();app.queue_free();await process_frame;await create_timer(.05).timeout
	print("STUDY20_TESTS_COMPLETE failures=",failures);quit(failures)
