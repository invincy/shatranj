extends RefCounted
## Chapter controller; BoardTraining owns rendering, audio, cancellation and match restoration.
const Data=preload("res://scripts/piece_safety_data.gd")
const Rules=preload("res://scripts/chess_rules.gd")
var level:=0
var stage:="explain"
var exercise:=0
var selected_square:=-1
var position:Dictionary={}
var demo_line:Array=[]
var demo_cursor:=0
var waiting_follow:=false
var hint_used:=false
var clean:=true
var score:=0
var round_number:=0
var solved:=0
var feedback_routes:Array=[]

func start(t):
 level=t.index-10;stage="explain";exercise=0;score=0;solved=0;round_number=0
 t.portrait_view.hide();t.portrait_space.hide()
 t.language_button.show();t.language_button.text="GU" if t.story.language=="hi" else "HI"
 t.hint_button.hide();t.shot_active=false;t.set_camera_stage("board");t.fit_board(74.0)
 t.voice.player.finished.connect(narration_finished.bind(t),CONNECT_ONE_SHOT)
 if level==5:
  t.feedback.text="Mixed challenge\n5 positions · pass with 4 independent solutions.\nHints and wrong attempts remove that position’s point."
  position=assessment_position(0)
 else:
  position=Data.LEVELS[level].positions[0].duplicate(true)
  t.feedback.text=Data.LEVELS[level].explain
 show_position(t)
 var playing:bool=t.voice.play_file("res://assets/audio/stop-losing-pieces/%02d_%s.mp3"%[level+1,t.story.language])
 t.voice_status.visible=not playing and not t.voice.muted and not t.app.sound.muted
 t.voice_status.text="Audio unavailable — read the lesson and continue"
 # Reading/skip is an explicit action. Audio endings never award progress.
 action(t,"Start challenge" if level==5 else "Watch safe move")

func narration_finished(t):
 if not is_instance_valid(t) or t.index!=level+10 or stage!="explain":return
 advance(t)

func action(t,title:String,enabled:=true):
 t.next_button.text=title;t.next_button.disabled=not enabled;t.next_button.visible=true

func show_position(t):
 t.app.game=Rules.new(position.fen);t.app.notation.clear();t.app.last_move={};t.app.facing_by_square.clear()
 t.app.selected=-1;t.app._clear_markers();t.app._sync_pieces();t.app._update_ui();t.app.ended=false
 selected_square=-1;t.selected=false;t.practice_target=-1;waiting_follow=false;feedback_routes=[]
 t.fit_board(74.0)

func advance(t):
 if t.app.busy:return
 t.voice.stop()
 match stage:
  "explain":
   if level==5:begin_exercise(t,0)
   else:
    stage="demonstrating";t.phase="safety_demo";t.next_button.hide()
    demo_line=[position.moves[0]]
    if position.reply!="":demo_line.append_array([position.reply,position.follow])
    demo_cursor=0;demonstrate_next(t)
  "demonstrated":begin_exercise(t,0)
  "solved":
   if level==5:
    if exercise<4:begin_exercise(t,exercise+1)
    elif score>=4:finish(t)
    else:
     round_number+=1;score=0;solved=0;begin_exercise(t,0)
   elif exercise==0:begin_exercise(t,1)
   else:finish(t)
  "finished":
   if t.index==t.available.back():t.app._show_academy()
   else:t.load_lesson(t.index+1)

func demonstrate_next(t):
 if not is_instance_valid(t) or t.phase=="leaving" or stage!="demonstrating":return
 if demo_cursor>=demo_line.size():
  stage="demonstrated";t.phase="safety_explain"
  t.feedback.text="Safe move demonstrated.\n"+Data.LEVELS[level].rule
  action(t,"Your turn");return
 var move:String=demo_line[demo_cursor];demo_cursor+=1
 t.feedback.text="Watch: "+move.substr(0,2)+" → "+move.substr(2,2)
 t.app._make_move(Rules.square_index(move.substr(0,2)),Rules.square_index(move.substr(2,2)))

func assessment_position(item:int)->Dictionary:
 # Horizontal reflections are fresh legal positions, not the taught examples.
 var p:Dictionary=Data.LEVELS[item].positions[round_number%2].duplicate(true)
 var game=Rules.new(p.fen)
 var old=game.board.duplicate()
 for s in range(64):game.board[s]=old[mirror_square(s)]
 p.fen=game.fen()
 for key in ["source","target","attacker"]:p[key]=mirror_name(p[key])
 var moves:Array=[]
 for move in p.moves:moves.append(mirror_move(move))
 p.moves=moves
 for key in ["reply","follow"]:
  if p[key]!="":p[key]=mirror_move(p[key])
 p.task=["Save the attacked knight.","Keep the bishop in place and defend it with a pawn.","Win the central pawn without losing your rook. Finish the exchange.","Keep your knight in place and remove its attacker.","Develop your knight while keeping the bishop defended."][item]
 p.wrong="Check the threat again. "+["Your knight is attacked by a pawn.","Use a one-square pawn advance to defend the bishop.","Use the pawn first; the rook would be lost to a recapture.","Capture the attacking pawn with your rook.","Your rook is a defender. Develop the knight instead."][item]
 return p

static func mirror_square(s:int)->int:return (s/8)*8+7-s%8
static func mirror_name(s:String)->String:return Rules.square_name(mirror_square(Rules.square_index(s)))
static func mirror_move(s:String)->String:return mirror_name(s.substr(0,2))+mirror_name(s.substr(2,2))

func begin_exercise(t,item:int):
 exercise=item;stage="practice";t.phase="practice";clean=true;hint_used=false
 position=assessment_position(item) if level==5 else Data.LEVELS[level].positions[item].duplicate(true)
 show_position(t);t.next_button.hide();t.hint_button.show();t.hint_button.text="Hint"
 t.feedback.text=("Challenge %d / 5\n"%[item+1] if level==5 else ("Guided practice\n" if item==0 else "New position · no answer highlights\n"))+position.task

func hint(t):
 if stage!="practice" or t.app.busy:return
 hint_used=true;clean=false
 var source:String=position.follow.substr(0,2) if waiting_follow else position.source
 var destination:String=position.follow.substr(2,2) if waiting_follow else position.moves[0].substr(2,2)
 t.feedback.text="Hint: "+source+" → "+destination+"\n"+position.task
 feedback_routes=[[Rules.square_index(source),Rules.square_index(destination)]]

func tap(t,square:int):
 if stage!="practice" or t.app.busy:return
 var game=t.app.game
 if Rules.side(game.board[square])==game.turn:
  selected_square=square;t.selected=true;feedback_routes=[]
  t.app._clear_markers();t.app.selected=square
  if level<5 and exercise==0:t.app._select(square)
  return
 if selected_square<0:
  t.feedback.text="Select one of your pieces first.\n"+position.task;return
 var move=Rules.square_name(selected_square)+Rules.square_name(square)
 var legal:=false
 for m in game.legal_moves(selected_square):
  if m.to==square:legal=true;break
 if not legal:
  clean=false;t.feedback.text="That move is illegal. Keep your king safe and follow the piece’s movement.";return
 var accepted:Array=[position.follow] if waiting_follow else position.moves
 if move not in accepted:
  clean=false;feedback_routes=[];t.feedback.text="Try again\n"+("Recapture the pawn with your rook." if waiting_follow else position.wrong);return
 t.phase="safety_move";stage="moving";t.hint_button.hide();t.feedback.text="Watch the move…"
 t.app._make_move(selected_square,square)

func move_finished(t):
 if stage=="demonstrating":demonstrate_next.call_deferred(t);return
 if stage=="reply":
  waiting_follow=true;stage="practice";t.phase="practice";selected_square=-1;t.selected=false
  t.hint_button.show();t.feedback.text="Opponent recaptured.\nNow recapture that pawn with your rook.";return
 if stage!="moving":return
 if position.reply!="" and not waiting_follow:
  stage="reply";t.phase="safety_reply"
  t.feedback.text="Opponent recaptures. Count what remains."
  opponent_reply.call_deferred(t);return
 stage="solved";t.phase="safety_solved";selected_square=-1;t.selected=false;solved+=1
 t.app._clear_markers();t.hint_button.hide();feedback_routes=[]
 if level==5:
  if clean and not hint_used:score+=1
  t.feedback.text="Solved %d / 5 · independent %d / 5\n"%[solved,score]+("First attempt, no hint." if clean and not hint_used else "Solved with help. Review the explanation before moving on.")
  if exercise==4:
   if score>=4:finish(t)
   else:
    t.feedback.text+="\nPass requires 4/5. Retry with a different set."
    action(t,"Retry challenge")
  else:action(t,"Next position")
 elif exercise==0:
  t.feedback.text="Good. Now apply the idea in a different position."
  action(t,"Try a new position")
 else:finish(t)

func opponent_reply(t):
 if not is_instance_valid(t) or stage!="reply" or t.phase=="leaving":return
 var move:String=position.reply
 t.app._make_move(Rules.square_index(move.substr(0,2)),Rules.square_index(move.substr(2,2)))

func finish(t):
 stage="finished";t.phase="complete";t.complete=true;t.hint_button.hide()
 t.app.academy.finish(t.index);t.completed[t.index]=true
 t.feedback.text=("Challenge passed · %d / 5 independent\n"%score if level==5 else "Lesson completed · guided + independent practice\n")+"Use this safety check in your next game."
 action(t,"Back to Academy" if t.index==t.available.back() else "Next lesson")
 t.layout()

func describe(t,routes:Array,frames:Array):
 if position.is_empty():return
 const Ink=preload("res://scripts/tutorial_board_ink.gd")
 if stage=="explain" and level<5 or (stage=="practice" and level<5 and exercise==0 and not waiting_follow):
  var target:int=Rules.square_index(position.target)
  var attacker:int=Rules.square_index(position.attacker)
  routes.append([[attacker,target],Ink.DANGER]);frames.append([target,Ink.DANGER,"threat"])
 for path in feedback_routes:routes.append([path,Ink.GOLD])
 if stage=="practice" and selected_square>=0:
  frames.append([selected_square,Ink.GOLD,"selected"])
  # Only the guided exercise shows legal destinations. Transfer/test provide no answer markers.
  if level<5 and exercise==0:
   for move in t.app.game.legal_moves(selected_square):
    frames.append([move.to,Ink.DANGER if move.captured!="" else Ink.MOVE,"capture" if move.captured!="" else "move"])
