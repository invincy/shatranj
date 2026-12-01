extends SceneTree
const Main=preload("res://scripts/main.gd")
const Duel=preload("res://scripts/infantry_capture.gd")
var failures:=0
func check(ok: bool,label: String):
 if ok:print("PASS ",label)
 else:failures+=1;push_error(label)
func _initialize():call_deferred("run")
func run():
 var app=Main.new();app.intro_enabled=false;root.add_child(app);await process_frame
 var sound=app.sound;var previous=[sound.muted,sound.music_enabled,sound.music_volume]
 sound.muted=false;sound.music_enabled=true;sound.music_volume=.3;sound._update_music()
 check(sound.music_voice.playing and sound.music_voice.stream.loop,"Original instrumental loops on its own player")
 sound.stop_all();check(sound.music_voice.playing,"Skipping effects does not restart the music")
 sound.muted=true;sound._update_music();check(not sound.music_voice.playing,"Global mute silences music")
 sound.muted=false;sound.music_enabled=false;sound._update_music();check(not sound.music_voice.playing,"Music can be disabled independently")
 app._change_theme(1);check(app.ambient_dust.emitting,"Battlefield has drifting dust")
 app._dust_burst(Vector3.ZERO,true);app._set_dust_enabled(false);await process_frame
 check(not app.ambient_dust.emitting and get_nodes_in_group("dust_bursts").is_empty(),"Dust toggle clears ambient and contact particles")
 app._set_dust_enabled(true);app._change_theme(0);check(not app.ambient_dust.emitting,"Outdoor dust stays out of the palace")
 for role in ["p","k"]:
  if role=="p":app._pyada_study()
  else:app._royal_encounter("k")
  var a=app.pieces[11];var v=app.pieces[20 if role=="p" else 19];var start=v.position
  var state=Duel.state(a,v,(v.position-a.position).normalized());var fen=app.game.fen()
  Duel.frame(.35,a,v,state)
  check(not state.impact and v.position.is_equal_approx(start),role+" defender waits for contact")
  Duel.frame(.48,a,v,state)
  check(state.impact and a.get_meta("capture_phase")=="contact",role+" contact includes a brief hold")
  Duel.frame(1,a,v,state)
  check(v.get_meta("capture_reaction")>0.99 and app.game.fen()==fen,role+" grounded reaction does not mutate rules")
 app._pyada_study();app.cinematic=false;var victim=app.pieces[20];app._make_move(11,20)
 await create_timer(.1).timeout
 check(victim.get_meta("capture_reaction")==0.0 and victim.scale==Vector3.ONE,"Fast defender does not shrink or react before impact")
 await create_timer(.65).timeout
 check(not app.busy and app.game.history.size()==1,"Fast capture still commits exactly once")
 sound.muted=previous[0];sound.music_enabled=previous[1];sound.music_volume=previous[2];sound._update_music()
 app.queue_free();await process_frame;await process_frame
 print("ATMOSPHERE_TESTS_COMPLETE failures=",failures);quit(failures)
