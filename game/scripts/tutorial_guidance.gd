extends Control
var training
var icons:Dictionary={}
func _ready():
 for role in ["p","r","b","n","q","k"]:icons[role]=load("res://assets/icons/"+role+".svg")
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT);clip_contents=true
func _process(_delta):
 if is_instance_valid(training):
  position=training.app.board_container.position;size=training.app.board_container.size
 queue_redraw()
func project(square:int,offset:=Vector3.ZERO)->Vector2:
 var app=training.app
 return app.camera.unproject_position(app._square_pos(square)+offset)*app.board_container.size/Vector2(app.viewport.size)
func outline(square:int,color:Color):
 var points=PackedVector2Array()
 for offset in [Vector3(-.46,.08,-.46),Vector3(.46,.08,-.46),Vector3(.46,.08,.46),Vector3(-.46,.08,.46),Vector3(-.46,.08,-.46)]:points.append(project(square,offset))
 draw_polyline(points,color,3.0,true)
func arrow_path(squares:Array,color:Color):
 if squares.size()<2:return
 var points=PackedVector2Array()
 for square in squares:points.append(project(int(square),Vector3(0,.09,0)))
 draw_polyline(points,Color(0,0,0,.65),5.0,true)
 draw_polyline(points,color,2.5,true)
 var end=points[-1];var direction=(end-points[-2]).normalized()
 draw_line(end,end-direction.rotated(.5)*10,color,2.5,true)
 draw_line(end,end-direction.rotated(-.5)*10,color,2.5,true)
func draw_explanation():
 var index:int=training.index
 var color=Color("f2d38a");color.a=.82
 if index==9 and training.phase=="demo":
  for path in training.story.paths:arrow_path(path,color)
  for square in training.story.squares:outline(square,color)
  return
 if index==7:
  draw_pin();return
 if training.phase in ["demo","demo_reset","waiting_cue"]:
  var cue=training.VisualCues.cue(index,training.narration_time())
  if index==5 and training.narration_time()>=4.37:color=Color(1,.42,.34,.82)
  for path in cue[2]:arrow_path(path,Color("9ff1bf") if index==6 and path[0]==7 else color)
  for square in cue[3]:outline(square,color)
 elif training.practice_target>=0:
  var lesson=training.Lessons.LESSONS[index]
  arrow_path(training.VisualCues.path(lesson.from,training.practice_target,index in [3,8]),color)
  outline(training.practice_target,color)
  if index==6:arrow_path([7,5] if training.practice_target==6 else [0,3],Color("9ff1bf"))
 if index==5 and training.phase=="practice":
  for route in training.VisualCues.cue(5,10.0)[2]:arrow_path(route,Color(1,.42,.34,.65))
 if index==8 and (training.narration_time()>=5.07 or training.complete):
  arrow_path(training.VisualCues.path(35,50,true),Color("ffb09c"))
  arrow_path(training.VisualCues.path(35,45,true),Color("ffb09c"))
  outline(50,Color("ffb09c"));outline(45,Color("ffb09c"))
func _draw():
 if not is_instance_valid(training) or training.phase=="leaving":return
 draw_explanation()
 if not is_instance_valid(training) or training.phase!="practice" or training.app.busy:return
 var app=training.app
 var lesson=training.Lessons.LESSONS[training.index]
 var square:int=lesson.from
 var caption="Tap "+app.Rules.square_name(square)+" · select piece"
 var color=Color("ffe19a")
 if training.index==9 and training.story.hint:
  arrow_path([41,49],color);outline(49,color)
 if training.selected and training.index==9:
  caption="Find checkmate"
 elif training.selected:
  color=Color("9ff1bf")
  for move in app.game.legal_moves(lesson.from):
   if lesson.targets.is_empty() or move.to in lesson.targets:outline(move.to,Color("ffb09c") if app.game.board[move.to]!="" else color)
  caption="Choose a highlighted square"
 else:
  outline(square,color)
  var point=project(square,Vector3(0,.1,0))
  var tile_width=project(square,Vector3(.45,0,0)).distance_to(project(square,Vector3(-.45,0,0)))
  var pulse=clampf(tile_width*.5,10,22)+1.5*sin(Time.get_ticks_msec()*.003)
  draw_arc(point,pulse,0,TAU,48,color,2.0,true)
 # A compact prompt at the board edge, never over the piece's head/body.
 var font=ThemeDB.fallback_font
 var bounds=Rect2(Vector2.ZERO,size)
 var font_size=14
 var text_size=font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size)
 var box_size=text_size+Vector2(20,14)
 var at=Vector2(bounds.get_center().x-box_size.x*.5,bounds.position.y+8)
 draw_style_box(panel_style(color),Rect2(at,box_size))
 draw_string(font,at+Vector2(10,20),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,color)
func panel_style(color:Color)->StyleBoxFlat:
 var style=StyleBoxFlat.new();style.bg_color=Color("0b191eee");style.border_color=color;style.set_border_width_all(1);style.set_corner_radius_all(8);return style

func draw_pin():
 var red=Color(1,.4,.3,.8)
 var gold=Color(1,.82,.4,.8)
 var enemy=project(60,Vector3(0,.09,0))
 var shield=project(12,Vector3(0,.09,0))
 var king=project(4,Vector3(0,.09,0))
 var exposed=training.pin_stage=="exposed"
 if training.complete:
  arrow_path([12,60],gold);outline(60,gold);outline(4,gold);return
 if training.pin_stage=="capture":
  draw_line(shield,enemy,gold,3,true);outline(60,gold);outline(4,gold);return
 draw_line(enemy,king if exposed else shield,red,3,true)
 outline(60,red);outline(4,red if exposed else gold)
 if not exposed:
  draw_line(shield,king,gold,2,true)
  outline(12,gold)
 else:
  var sideways=project(11,Vector3(0,.09,0))
  draw_line(shield,sideways,red,2,true)
  draw_line(sideways-Vector2(7,7),sideways+Vector2(7,7),red,3,true)
  draw_line(sideways+Vector2(-7,7),sideways+Vector2(7,-7),red,3,true)
