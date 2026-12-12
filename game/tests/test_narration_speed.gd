extends SceneTree
const Audio=preload("res://scripts/narration_audio.gd")
const Voice=preload("res://scripts/lesson_voice.gd")
var failures:=0
func _initialize():call_deferred("run")
func check(ok:bool,title:String):
 if not ok:failures+=1;push_error(title)
func frames(count:=4):
 for i in range(count):await process_frame
func run():
 var records=JSON.parse_string(FileAccess.get_file_as_string("res://assets/audio/narration-1_1/manifest.json"))
 check(records.size()==23 and Audio.RECORDINGS.size()==23,"All 23 existing Academy recordings covered")
 var voice=Voice.new();root.add_child(voice)
 for r in records:
  check(FileAccess.get_sha256(r.source)==r.sourceSha256,"Original bytes unchanged: "+r.source)
  check(FileAccess.get_sha256(r.path)==r.sha256,"Retimed checksum: "+r.path)
  check(is_equal_approx(r.targetSpeed,1.1) and is_equal_approx(r.tempo,1.1/r.sourceSpeed),"Correct source-dependent tempo")
  check(absf(r.duration-r.sourceDuration/r.tempo)<.12,"Expected pitch-preserving duration")
  check(voice.play_file(r.source),"Existing caller resolves retimed file: "+r.source)
  check(voice.player.stream.resource_path==r.path,"Only 1.1x derivative is played")
  check(voice.player.pitch_scale==1.0,"Runtime applies no second speed/pitch shift")
  check(absf(voice.player.stream.get_length()-r.duration)<.15,"Complete retimed stream duration")
  check(is_equal_approx(voice.source_tempo,r.tempo),"Matching reference clock conversion")
  voice.set_muted(true)
  check(not voice.play_file(r.source) and is_equal_approx(voice.timeline_time(10.0),10.0*r.tempo),"Muted fallback uses the same retimed clock")
  voice.set_muted(false)
 voice.stop();voice.queue_free();await create_timer(.15).timeout
 var app=load("res://scripts/main.gd").new();app.intro_enabled=false;app.academy.path="user://narration-speed-test.cfg";root.add_child(app);await frames()
 var original=app.game;app._begin_training("basics",0);await frames();var t=app.training
 t.lesson_serial+=1;t.stop_camera();t.phase="waiting_cue";t.set_process(false)
 var cue:float=t.PRACTICE_CUES[0]
 t.voice.player.seek(t.voice.wall_seconds(cue)-.2);await frames(1);t._process(0)
 check(t.phase=="waiting_cue","Practice stays locked before retimed spoken invitation")
 t.voice.player.seek(t.voice.wall_seconds(cue)+.1);await frames(1);t._process(0)
 await create_timer(.5).timeout
 check(t.phase=="practice","Retimed media cue unlocks practice")
 app._show_academy();await frames();check(app.game==original,"Retimed lesson preserves match restoration")
 Voice.muted=true;app._begin_training("basics",1);await frames();t=app.training
 t.lesson_serial+=1;t.stop_camera();t.phase="waiting_cue";t.set_process(false)
 t.lesson_elapsed=t.PRACTICE_CUES[1]+.1;t._process(0)
 check(t.phase=="waiting_cue","Muted lesson does not unlock at old faster wall time")
 t.lesson_elapsed=t.voice.wall_seconds(t.PRACTICE_CUES[1])+.1;t._process(0);await create_timer(.5).timeout
 check(t.phase=="practice","Muted lesson follows slowed invitation timing")
 app._show_academy();Voice.muted=false;await frames()
 app._begin_training("safety",10);await frames();t=app.training
 var source=records.filter(func(r):return r.source=="res://assets/audio/stop-losing-pieces/01_hi.mp3")[0]
 t.voice.player.seek(source.sourceDuration+.1);await frames()
 check(t.voice.player.playing and t.safety.stage=="explain","New chapter continues beyond old recording end")
 t.voice.player.seek(t.voice.player.stream.get_length()-.05);await create_timer(.25).timeout
 check(t.safety.stage!="explain" and not t.complete,"Retimed real MP3 ending advances without awarding XP")
 app._show_academy();await frames();check(app.game==original,"End-event exit restores original match")
 app.queue_free();await frames()
 if FileAccess.file_exists("user://narration-speed-test.cfg"):DirAccess.remove_absolute("user://narration-speed-test.cfg")
 print("NARRATION_SPEED failures=",failures);quit(failures)
