extends RefCounted

const ROOK_SETUP="4k3/8/8/R7/8/8/8/4K3 w - - 0 1"
const QUEEN_SETUP="7k/8/5KQ1/8/8/8/8/8 w - - 0 1"
const HI_TIMES=[9.0,12.1,13.4,16.2,19.7,21.6,24.8,32.6,35.1]
const GU_TIMES=[10.2,13.4,14.9,18.2,21.1,23.5,26.5,35.0,37.9]
var language:="hi"
var hint:=false
var beat:=0
var paths:Array=[]
var squares:Array=[]
var clock:=0.0

func show_position(t,fen:String):
 var app=t.app
 app.game=app.Rules.new(fen)
 app.notation.clear()
 app.last_move={}
 app.facing_by_square.clear()
 app.selected=-1
 app._clear_markers()
 app._sync_pieces()
 app._update_ui()
 app.ended=false
 paths=[]
 squares=[]

func start(t):
 hint=false
 beat=0
 clock=0
 show_position(t,"")
 squares=[60]
 t.feedback.text="You know how the pieces move. How do we win?"
 var folder="hindi" if language=="hi" else "gujarati"
 var playing:bool=t.voice.play_file("res://assets/audio/"+folder+"/10_checkmate.mp3")
 t.voice_status.visible=not playing and not t.voice.muted and not t.app.sound.muted
 t.voice_status.text="Audio unavailable — follow the written lesson"

func update(t):
 var times=HI_TIMES if language=="hi" else GU_TIMES
 if t.voice.player.playing:
  clock=t.voice.player.get_playback_position()
 else:
  clock=t.lesson_elapsed
 if t.app.busy or beat>=times.size() or clock<times[beat]:return
 match beat:
  0:
   show_position(t,ROOK_SETUP)
   t.feedback.text="Watch the elephant give check."
   t.app._make_move(32,36)
   paths=[[36,60]]
  1:
   t.feedback.text="Did we win? Can the king escape?"
   squares=[60]
  2:
   paths=[[60,59]]
   squares=[59]
   t.feedback.text="The king escapes to d8!"
   t.app._make_move(60,59)
  3:
   show_position(t,QUEEN_SETUP)
   t.feedback.text="The queen gives check. Where can the king go?"
   t.app._make_move(46,54)
   paths=[[54,63]]
  4:
   squares=[62]
   paths=[[54,62]]
   t.feedback.text="The queen covers g8."
  5:
   squares=[62,55]
   paths=[[54,62],[54,55]]
   t.feedback.text="She covers h7 too. Can the king take her?"
  6:
   paths=[[45,54]]
   squares=[54]
   t.feedback.text="Our king protects the queen."
  7:
   paths=[[45,54],[54,63]]
   squares=[62,55]
   t.feedback.text="Checkmate! The king is in check and no move can save it."
  8:
   var lesson=t.Lessons.LESSONS[t.index]
   show_position(t,lesson.fen)
   t.phase="practice"
   t.fit_board(54.0)
   t.hint_button.show()
   t.feedback.text="Your turn! Can you give checkmate with your queen?"
   t.app._marker(lesson.from,t.app.GOLD,false)
 beat+=1
