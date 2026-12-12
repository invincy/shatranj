extends Node
## Play pitch-preserving 1.1x derivatives. Source recordings remain unchanged.
const Audio=preload("res://scripts/narration_audio.gd")
const FILES = ["01_pawn", "02_rook", "03_bishop", "04_knight", "05_queen", "06_king", "07_castling", "08_pin", "09_fork"]
static var muted := false
var player: AudioStreamPlayer
var sound: Node
var paused_music := false
var source_tempo:=1.0

func _ready() -> void:
 player = AudioStreamPlayer.new()
 player.pitch_scale = 1.0
 add_child(player)
 player.finished.connect(_restore_music)

func play_lesson(index: int) -> bool:
 if index < 0 or index >= FILES.size():
  stop();return false
 return play_file("res://assets/audio/hindi/" + FILES[index] + ".mp3")

func play_file(path:String)->bool:
 stop()
 var recording:Dictionary=Audio.RECORDINGS.get(path,{"path":path,"tempo":1.0})
 source_tempo=recording.tempo
 # Retain the matching cue conversion even when speech is muted/unavailable.
 if muted or (is_instance_valid(sound) and sound.muted): return false
 if not ResourceLoader.exists(recording.path): return false
 var stream = load(recording.path) as AudioStreamMP3
 if stream == null: return false
 player.stream = stream
 player.pitch_scale = 1.0
 if is_instance_valid(sound) and is_instance_valid(sound.music_voice):
  paused_music = sound.music_voice.playing and not sound.music_voice.stream_paused
  if paused_music: sound.music_voice.stream_paused = true
 player.play()
 return true

func timeline_time(elapsed:float)->float:
 var seconds=player.get_playback_position() if player and player.playing else elapsed
 return seconds*source_tempo

func wall_seconds(source_seconds:float)->float:
 return source_seconds/source_tempo

func set_muted(value: bool) -> void:
 muted = value
 if muted: stop()

func stop() -> void:
 if is_instance_valid(player):
  player.stream_paused = false
  player.stop()
  player.stream = null
 _restore_music()

func _restore_music() -> void:
 if paused_music and is_instance_valid(sound) and is_instance_valid(sound.music_voice):
  sound.music_voice.stream_paused = false
 paused_music = false

func _exit_tree() -> void:
 stop()
