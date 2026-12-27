extends Node
## Play pitch-preserving 1.1x derivatives. Source recordings remain unchanged.
const Audio=preload("res://scripts/narration_audio.gd")
const FILES = ["01_pawn", "02_rook", "03_bishop", "04_knight", "05_queen", "06_king", "07_castling", "08_pin", "09_fork"]
static var muted := false
var player: AudioStreamPlayer
var sound: Node
var paused_music := false
var source_tempo:=1.0
var reading:=false
var uses_english:=false
var _reader
var _owner:=""

# Pass text as arguments, never as executable JS. A delayed voice list or
# a stale onend callback must not affect the next instruction.
const WEB_READER="""
(() => {
 if (window.shatranjReader) return;
 try {
  const synth = window.speechSynthesis;
  if (!synth || !window.SpeechSynthesisUtterance || !synth.getVoices || !synth.speak || !synth.cancel) return;
  let current;
  function finish(job, cancel) {
   if (current !== job) return;
   current = null;
   clearTimeout(job.timeout);
   synth.removeEventListener?.('voiceschanged', job.start);
   if (cancel && job.speech) {
    try { synth.cancel(); } catch (_) {}
   }
  }
  window.shatranjReader = {
   stop(id) { if (current && current.id === id) finish(current, true); },
   state(id) { return current && current.id === id ? current.state : ''; },
   read(id, text, lang, english) {
    if (current) finish(current, true);
    const job = current = {id, state:'waiting'};
    job.start = () => {
     if (current !== job || job.speech) return;
     try {
      const voices = synth.getVoices();
      if (!voices.length) return;
      const match = code => voices.find(v => v.localService !== false &&
       v.lang.toLowerCase().split(/[-_]/)[0] === code);
      const local = text && ['hi','gu'].includes(lang) && match(lang);
      const voice = local || (english && match('en'));
      if (!voice) return finish(job, false);
      const u = job.speech = new SpeechSynthesisUtterance(local ? text : english);
      u.lang = voice.lang;
      u.voice = voice;
      u.onstart = () => {
       if (current !== job) return;
       clearTimeout(job.timeout);
       job.timeout = setTimeout(() => finish(job, true), 45000);
       job.state = local ? lang : 'en';
      };
      u.onend = u.onerror = () => finish(job, false);
      clearTimeout(job.timeout);
      job.timeout = setTimeout(() => finish(job, true), 6000);
      synth.speak(u);
     } catch (_) { finish(job, false); }
    };
    job.timeout = setTimeout(() => finish(job, false), 2000);
    synth.addEventListener?.('voiceschanged', job.start);
    job.start();
   }
  };
 } catch (_) {}
})();
"""

func _ready() -> void:
 set_process(false)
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
 _pause_music()
 player.play()
 return true

# Optional on-device reader. Only unrecorded study steps request this fallback.
func read_aloud(text:String,lang:String,english:String)->bool:
 stop()
 source_tempo=1.0
 if not OS.has_feature("web") or muted or (is_instance_valid(sound) and sound.muted):return false
 if not _reader:
  JavaScriptBridge.eval(WEB_READER)
  _reader=JavaScriptBridge.get_interface("shatranjReader")
 if not _reader:return false
 _owner=str(get_instance_id())
 _reader.read(_owner,text.strip_edges(),lang,english.strip_edges())
 set_process(true)
 _poll_reader()
 return not _owner.is_empty()

func _process(_delta:float):
 _poll_reader()

func reader_pending()->bool:
 return not _owner.is_empty()

func _poll_reader():
 var state:String=_reader.state(_owner)
 if state.is_empty() or muted or (is_instance_valid(sound) and sound.muted):
  stop()
 elif not reading and state!="waiting":
  reading=true
  uses_english=state=="en"
  _pause_music()

func _pause_music():
 if is_instance_valid(sound) and is_instance_valid(sound.music_voice):
  paused_music = sound.music_voice.playing and not sound.music_voice.stream_paused
  if paused_music: sound.music_voice.stream_paused = true

func timeline_time(elapsed:float)->float:
 var seconds=player.get_playback_position() if player and player.playing else elapsed
 return seconds*source_tempo

func wall_seconds(source_seconds:float)->float:
 return source_seconds/source_tempo

func set_muted(value: bool) -> void:
 muted = value
 if muted: stop()

func stop() -> void:
 if not _owner.is_empty():
  _reader.stop(_owner)
  _owner=""
  reading=false
  uses_english=false
  set_process(false)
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
