extends SceneTree
## Run outside the exported PCK: godot --headless --main-pack builds/web/index.pck --script /absolute/path/to/this.gd
const Audio=preload("res://scripts/narration_audio.gd")
const Voice=preload("res://scripts/lesson_voice.gd")
func _initialize():call_deferred("run")
func run():
 var voice=Voice.new();root.add_child(voice)
 assert(Audio.RECORDINGS.size()==23)
 for source in Audio.RECORDINGS:
  assert(not ResourceLoader.exists(source),"Source MP3 is retained in Git, not duplicated in the exported game")
  assert(voice.play_file(source),"Packaged canonical caller finds its 1.1x recording")
  assert(voice.player.stream.resource_path==Audio.RECORDINGS[source].path)
  assert(voice.player.pitch_scale==1.0)
 voice.stop();voice.queue_free();await create_timer(.15).timeout
 print("NARRATION_EXPORT failures=0; all 23 retimed streams play without original MP3s")
 quit()
