extends RefCounted

# The learner sets the pace by finding a piece on the position in front of them.
const ARMY=[
 ["P","Each side starts with 16 pieces. That's 32 on the board! Find one of your 8 pawns. Each pawn is worth about 1 point."],
 ["N","You have 2 knights. Each is worth about 3 pawns. Tap either knight."],
 ["B","You also have 2 bishops. Like a knight, each is worth about 3 points. Find either bishop."],
 ["R","Your 2 elephants are rooks. Each is worth about 5 points. Tap a rook."],
 ["Q","One queen commands the straight lines and diagonals. She's worth about 9 points. Find her."],
 ["K","One king completes your army. He has no trade value: keeping him safe decides the game. Tap your king."],
 ["R","Try a trade! A knight and two pawns add up to 5 points. Which single piece has about that value?"]
]
const STAGES=[
 ["","N","Opening · Bring your army into play. Find a knight that could jump toward the centre."],
 ["r1bq1rk1/ppp2ppp/2np1n2/4p3/2B1P3/2NP1N2/PPP2PPP/R1BQ1RK1 w - - 0 8","B","Middlegame · Your pieces work together to attack. Find the bishop on c4 that aims at f7."],
 ["8/5k2/6p1/8/3K4/2P5/8/8 w - - 0 35","K","Endgame · Few pieces remain. Your king can help a pawn advance. Tap your king on d4."]
]
var step:=0
var squares:Array=[]
var prompt:=""

func show(t):
 var roles=ARMY if t.index==16 else STAGES
 var row=roles[step]
 var piece:String=row[-2]
 if t.index==17:t.story.show_position(t,row[0])
 squares.clear()
 for square in range(64):
  if t.app.game.board[square]==piece and not (t.index==17 and step==1 and square!=26):
   squares.append(square)
 prompt=row[-1]
 t.feedback.text="Step %d of %d\n%s"%[step+1,roles.size(),prompt]

func start(t):
 step=0
 t.voice.stop()
 t.voice_status.hide()
 t.phase="explore"
 t.language_button.hide()
 t.voice_mute.hide()
 t.portrait_view.hide()
 t.portrait_space.hide()
 t.set_camera_stage("board")
 t.app.board_look=Vector3(0,.1,0)
 t.story.show_position(t,"")
 t.layout()
 t.fit_board(78.0)
 show(t)

func tap(t,square:int):
 if square not in squares:
  t.feedback.text="Try again. "+prompt
  return
 step+=1
 var total=ARMY.size() if t.index==16 else STAGES.size()
 if step<total:
  show(t)
  return
 squares.clear()
 t.finish_exercise()
 t.feedback.text="Exactly! A rook is about 5 points. Values help you compare trades. The position matters too." if t.index==16 else "Opening: develop. Middlegame: coordinate. Endgame: activate your king and advance your pawns."
