extends SceneTree
## Run outside the exported PCK: godot --headless --main-pack builds/web/index.pck --script /absolute/path/to/this.gd
const Audio=preload("res://scripts/narration_audio.gd")
const Voice=preload("res://scripts/lesson_voice.gd")
var errors:=0
func check(ok:bool,reason:String):
 if not ok:
  errors+=1
  push_error(reason)

func _initialize():call_deferred("run")

func verify_stream(voice,source:String,packed_path:String,tempo:float):
 var started:bool=voice.play_file(source)
 check(started and voice.player.playing,"Packaged voice plays "+source)
 if started:
  check(voice.player.stream.resource_path==packed_path,"Correct audio file for "+source)
  check(voice.player.pitch_scale==1.0 and is_equal_approx(voice.source_tempo,tempo),"Original pitch and expected cue clock for "+source)
  check(voice.player.stream.get_length()>.2,"Non-empty recording "+source)
 # Let the audio server mix each stream before replacing it.
 await create_timer(.2).timeout
 check(voice.player.playing,"Stream remains active after first mix "+source)

func run():
 var voice=Voice.new();root.add_child(voice)
 check(Audio.RECORDINGS.size()==23,"All 23 retimed recordings are mapped")
 for source in Audio.RECORDINGS:
  check(not ResourceLoader.exists(source),"Source MP3 is retained in Git, not duplicated in the exported game: "+source)
  await verify_stream(voice,source,Audio.RECORDINGS[source].path,Audio.RECORDINGS[source].tempo)
 for lang in ["hi","gu"]:
  for cue in range(1,18):
   var path="res://assets/audio/army/%s/%02d.mp3"%[lang,cue]
   await verify_stream(voice,path,path,1.0)
 voice.stop();voice.queue_free();await create_timer(1.25).timeout
 print("NARRATION_EXPORT failures=",errors," (23 retimed and 34 army streams)")
 quit(errors)
