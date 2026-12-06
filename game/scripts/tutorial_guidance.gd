extends Control
const Ink=preload("res://scripts/tutorial_board_ink.gd")
var training
var ink
var previous:Array=[]
var caption:=""

func _ready():
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 clip_contents=true
 ink=Ink.new()
 ink.board=training.app
 training.app.world.add_child(ink)

func _exit_tree():
 if is_instance_valid(ink):ink.queue_free()

func _process(_delta):
 if not is_instance_valid(training):return
 position=training.app.board_container.position
 size=training.app.board_container.size
 var t=training
 var cue:Array=[]
 if t.index<9 and t.index!=7 and t.phase in ["demo","demo_reset","waiting_cue"]:
  cue=t.VisualCues.cue(t.index,t.narration_time())
 var state=[t.study.step,t.index,t.phase,t.pin_stage,t.selected,t.practice_target,t.app.busy,t.story.beat,t.story.hint,cue,t.index==8 and t.narration_time()>=5.07]
 if state==previous:return
 previous=state
 var routes:Array=[]
 var frames:Array=[]
 caption=""
 if t.phase!="leaving":
  describe(routes,frames,cue)
 ink.render(routes,frames)
 queue_redraw()

func describe(routes:Array,frames:Array,cue:Array):
 var t=training
 var lesson=t.Lessons.LESSONS[t.index]
 if t.index==t.opening.LESSON:
  if t.phase=="meet_army":frames.append_array([[0,Ink.GOLD],[7,Ink.GOLD]])
  if t.phase=="meet_demo":routes.append([[0,24],Ink.GOLD])
  if t.phase in ["meet_select","meet_move"]:frames.append([7,Ink.GOLD])
  if t.phase=="meet_move":
   for dest in t.opening.targets:frames.append([dest,Ink.LIGHT])
  if t.practice_target>=0:routes.append([[7,t.practice_target],Ink.GOLD])
  return
 if t.index>=10:
  if t.phase=="explore" and not (t.index==10 and t.study.step==6):
   for square in t.study.squares:frames.append([square,Ink.GOLD])
  return
 if t.index==7:
  var exposed=t.pin_stage=="exposed"
  if t.complete or t.pin_stage=="capture":
   routes.append([[12,60],Ink.GOLD])
   frames.append([60,Ink.GOLD])
  else:
   routes.append([[60,4 if exposed else 12],Ink.DANGER])
   routes.append([[12,11 if exposed else 4],Ink.DANGER if exposed else Ink.GOLD])
   frames.append([12,Ink.GOLD])
  frames.append([4,Ink.DANGER if exposed else Ink.LIGHT])
 elif t.index==9 and t.phase=="demo":
  for path in t.story.paths:routes.append([path,Ink.GOLD])
  for square in t.story.squares:frames.append([square,Ink.LIGHT])
 elif not cue.is_empty():
  var danger=t.index==5 and cue[0]>=4.37
  for path in cue[2]:routes.append([path,Ink.DANGER if danger else Ink.GOLD])
  for square in cue[3]:frames.append([square,Ink.DANGER if danger else Ink.LIGHT])
 elif t.practice_target>=0:
  routes.append([t.VisualCues.path(lesson.from,t.practice_target,t.index in [3,8]),Ink.GOLD])
  frames.append([t.practice_target,Ink.LIGHT])
  if t.index==6:routes.append([[7,5] if t.practice_target==6 else [0,3],Ink.GOLD])
 if t.index==5 and t.phase=="practice":
  for path in t.VisualCues.cue(5,10.0)[2]:routes.append([path,Ink.DANGER])
 if t.index==8 and (t.narration_time()>=5.07 or t.complete):
  for target in [50,45]:
   routes.append([t.VisualCues.path(35,target,true),Ink.DANGER])
   frames.append([target,Ink.DANGER])
 if t.phase!="practice" or t.app.busy:return
 var source:int=lesson.from
 frames.append([source,Ink.GOLD])
 if t.index==9 and t.story.hint:
  routes.append([[41,49],Ink.GOLD])
  frames.append([49,Ink.LIGHT])
 if not t.selected:
  caption="Tap "+t.app.Rules.square_name(source)+" · select piece"
 elif t.index==9:
  caption="Find checkmate"
 else:
  caption="Choose a highlighted square"
  for move in t.app.game.legal_moves(source):
   if lesson.targets.is_empty() or move.to in lesson.targets:
    frames.append([move.to,Ink.DANGER if t.app.game.board[move.to]!="" else Ink.LIGHT])

func _draw():
 if caption.is_empty():return
 var font=ThemeDB.fallback_font
 var text_size=font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,14)
 var box_size=text_size+Vector2(20,14)
 var at=Vector2((size.x-box_size.x)*.5,8)
 var style=StyleBoxFlat.new()
 style.bg_color=Color("0b191eee")
 style.border_color=Ink.GOLD
 style.set_border_width_all(1)
 style.set_corner_radius_all(8)
 draw_style_box(style,Rect2(at,box_size))
 draw_string(font,at+Vector2(10,20),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,14,Ink.LIGHT)
