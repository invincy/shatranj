extends Control
const Ink=preload("res://scripts/tutorial_board_ink.gd")
const FILE_COLOR=Color("ffcf70")
const RANK_COLOR=Color("80edbd")

# These guides are drawn in the board mesh, beneath the figures. A file or
# rank has no arrowhead: the lesson is naming a place, not making a move.
class StudyInk extends Ink:
 func mark(square:int,color:Color,kind:String):
  if kind=="spoken":
   # A narrow ring leaves both the model and the printed file/rank legible.
   ring(square,.395,.49,Color(EDGE,.94))
   ring(square,.414,.472,color)
   return
  if kind=="file" or kind=="rank":
   var along:=Vector3.FORWARD if kind=="file" else Vector3.RIGHT
   var side:=along.cross(Vector3.UP)
   var start:=center(square)-along*.49
   var end:=start+along*7.98
   stroke(start,end,.95,Color(color,.24))
   for signum in [-1,1]:
    var delta:Vector3=side*.455*signum+Vector3.UP*.002
    stroke(start+delta,end+delta,.064,Color(EDGE,.54))
    stroke(start+delta,end+delta,.037,color)
   return
  if kind!="study":
   super.mark(square,color,kind)
   return
  markers.append({"square":square,"kind":kind,"color":color})
  var point:=center(square)+Vector3.UP*.005
  stroke(point-Vector3.RIGHT*.46,point+Vector3.RIGHT*.46,.92,Color(color,.22))
  for i in 4:
   var right:=Vector3.RIGHT.rotated(Vector3.UP,i*PI*.5)
   var down:=right.cross(Vector3.UP)
   var corner:=point+(right+down)*.42
   for axis in [right,down]:
    stroke(corner+axis*.06,corner-axis*.27,.135,EDGE)
    stroke(corner+axis*.04,corner-axis*.24,.082,color)

var training
var ink
var previous:Array=[]
var last_projection:Array=[]
var caption:=""

func _ready():
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 clip_contents=true
 ink=StudyInk.new()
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
 var state=[t.camera_stage,t.index,t.phase,t.pin_stage,t.selected,t.practice_target,t.app.busy,t.story.beat,t.story.hint,cue,t.index==8 and t.narration_time()>=5.07]
 if t.index in [16,17,18]:
  state.append(t.study.revision)
  # Keep the text sharp at UI resolution. Only reposition labels if the
  # projection changes. The underlying world geometry moves with the board.
  var camera:Camera3D=t.app.camera
  var projection=[size,t.app.viewport.size,camera.get_camera_transform(),camera.get_camera_projection()]
  if last_projection!=projection:
   last_projection=projection
   queue_redraw()
 elif t.index>=10:state.append([t.safety.stage,t.safety.exercise,t.safety.selected_square,t.safety.feedback_routes,t.safety.waiting_follow])
 if state==previous:return
 previous=state
 var routes:Array=[]
 var frames:Array=[]
 caption=""
 if t.phase!="leaving" and t.camera_stage not in ["introduction","capture"]:
  describe(routes,frames,cue)
 ink.render(routes,frames)
 queue_redraw()

func describe(routes:Array,frames:Array,cue:Array):
 var t=training
 if t.index>=10:
  if t.index<16:t.safety.describe(t,routes,frames)
  elif t.index in [16,17,18] and t.phase=="explore":
   var study=t.study
   if study.file>=0:frames.append([study.file,FILE_COLOR,"file"])
   if study.rank>=0:frames.append([study.rank*8,RANK_COLOR,"rank"])
   for square in study.opposite:frames.append([square,RANK_COLOR,"study"])
   for square in study.focus_squares:frames.append([square,FILE_COLOR,"study"])
   for square in study.emphasis:
    frames.append([square,Color("fff4bd") if square<48 else Color("abffde"),"spoken"])
   if study.route.size()>=2:routes.append([study.route,Ink.GOLD])
  return
 var lesson=t.Lessons.LESSONS[t.index]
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
 frames.append([source,Ink.GOLD,"selected"])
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
    frames.append([move.to,Ink.DANGER if move.captured!="" else Ink.MOVE,"capture" if move.captured!="" else "move"])

# Match the positions engraved in the wooden border, leaving all 64 squares
# open for taps. Keep the type upright even when students orbit the camera.
func _draw():
 if not is_instance_valid(training) or training.index not in [16,17,18] or training.phase!="explore":return
 var origin:Vector3=training.app._square_pos(0)-Vector3.UP*.005
 draw_axis(origin+Vector3.BACK*.79,Vector3.RIGHT,"abcdefgh",training.study.file,FILE_COLOR)
 draw_axis(origin+Vector3.LEFT*.79,Vector3.FORWARD,"12345678",training.study.rank,RANK_COLOR)

 for sq in training.study.labels:
  var point:Vector3=training.app._square_pos(sq)
  if training.app.camera.is_position_behind(point):continue
  var at:Vector2=training.app.camera.unproject_position(point)*size/Vector2(training.app.viewport.size)
  var font:=ThemeDB.fallback_font
  var px:=roundi(clampf(minf(size.x,size.y)/29,11,22))
  var model=training.app.pieces.get(sq)
  if is_instance_valid(model) and model.visible:
   # Stay inside the tile, at its centre-facing edge, clear of the base.
   var inward=Vector3.FORWARD if sq<8 else Vector3.BACK
   at=training.app.camera.unproject_position(point+inward*.30)*size/Vector2(training.app.viewport.size)
  var text:String=training.app.Rules.square_name(sq)
  var tint=RANK_COLOR if sq==7 or sq>=48 else FILE_COLOR
  var dims:=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px)
  var pad:=Vector2(3,0)
  var badge:=Rect2(at-dims*.5-pad,dims+pad*2)
  draw_style_box(training.Hud.surface(Color("10231fff"),tint,4),badge)
  draw_string(font,at+Vector2(-dims.x*.5,(font.get_ascent(px)-font.get_descent(px))*.5),text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,tint)

func draw_axis(first:Vector3,axis:Vector3,glyphs:String,active:int,tint:Color):
 var camera:Camera3D=training.app.camera
 var scale_factor:=size/Vector2(training.app.viewport.size)
 var start:=first-axis*.42
 var end:=first+axis*7.42
 if camera.is_position_behind(start) or camera.is_position_behind(end):return
 var a:=camera.unproject_position(start)*scale_factor
 var b:=camera.unproject_position(end)*scale_factor
 var tile:=a.distance_to(b)/7.84
 if tile<15:return
 var font:=ThemeDB.fallback_font
 var height:=clampf(tile*.55,16,34)
 var px:=roundi(height*.75)
 var baseline:=(font.get_ascent(px)-font.get_descent(px))*.5
 draw_line(a,b,Color("bb935677"),height+1.5,true)
 draw_line(a,b,Color("0a211efc"),height,true)
 for i in 8:
  var at:Vector2=(camera.unproject_position(first+axis*i)*scale_factor).round()
  var selected:bool=i==active
  if selected:
   draw_circle(at,height*.57,Color("0c1b18"),true,-1,true)
   draw_circle(at,height*.50,tint,true,-1,true)
  var pos:=Vector2(at.x-height*.5,roundf(at.y+baseline))
  draw_string(font,pos,glyphs[i],HORIZONTAL_ALIGNMENT_CENTER,height,px,Color("10221e") if selected else Color("ffedc9"))
