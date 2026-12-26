extends Button
const Academy=preload("res://scripts/academy_progress.gd")
var FONT:=FontVariation.new()
var caption:=""
var primary:=false
var stacked:=false
var progress_count:=0
var emblem:Texture2D
var gleam:=0.0
var highlight:Tween

func _init():
 FONT.base_font=preload("res://assets/fonts/Cinzel.ttf")
 FONT.variation_opentype={"wght":700}
 FONT.variation_embolden=.55

func _ready():
 texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
 accessibility_name=caption.capitalize()
 for state in ["normal","hover","pressed","focus","disabled"]:add_theme_stylebox_override(state,StyleBoxEmpty.new())
 for event in [mouse_entered,mouse_exited,focus_entered,focus_exited,button_down,button_up]:
  event.connect(update_highlight)
 resized.connect(queue_redraw)

func update_highlight():
 if highlight:highlight.kill()
 var target=1.0 if is_hovered() or has_focus() else 0.0
 highlight=create_tween()
 highlight.tween_method(func(v:float):gleam=v;queue_redraw(),gleam,target,.15).set_trans(Tween.TRANS_SINE)

func contour(inset:float)->PackedVector2Array:
 var r=Rect2(Vector2.ONE*inset,size-Vector2.ONE*inset*2)
 var cut=maxf(3,(13 if primary else 10)-inset*.58)
 return PackedVector2Array([r.position+Vector2(cut,0),Vector2(r.end.x-cut,r.position.y),Vector2(r.end.x,r.position.y+cut),r.end-Vector2(0,cut),r.end-Vector2(cut,0),Vector2(r.position.x+cut,r.end.y),Vector2(r.position.x,r.end.y-cut),r.position+Vector2(0,cut)])

func bevel(inset:float,top:Color,bottom:Color):
 var face=contour(inset)
 var colors=PackedColorArray()
 for point in face:colors.append(top.lerp(bottom,point.y/size.y))
 draw_polygon(face,colors)

func brass_frame():
 # A raised outer lip, one dark channel and a hairline on the enamel.
 draw_colored_polygon(contour(0),Color("251810"))
 bevel(1,Color("ffe9a7"),Color("926030"))
 bevel(3,Color("885522"),Color("402817"))
 var bright=Color("ffdf91") if primary else Color("205544")
 var dark=Color("d59847") if primary else Color("082b26")
 bevel(4,bright.lightened(.12*gleam),dark.lightened(.09*gleam))
 var line=contour(7);line.append(line[0])
 draw_polyline(line,Color("ae722dc9") if primary else Color("cca15599"),1,true)
 draw_line(Vector2(16,4.5),Vector2(size.x-16,4.5),Color(1,.93,.69,.65),1)
 if has_focus():
  var rim=contour(2);rim.append(rim[0])
  draw_polyline(rim,Color("fff6c4"),2,true)
 if is_pressed():draw_colored_polygon(contour(4),Color(0,0,0,.16))

func draw_emblem(at:Vector2,d:float):
 var bounds:=Rect2((at-Vector2.ONE*d*.5).round(),Vector2.ONE*d)
 draw_texture_rect(emblem,Rect2(bounds.position+Vector2.DOWN*1.5,bounds.size),false,Color("0000007a"))
 draw_texture_rect(emblem,bounds,false)

func label_size(room:float,ideal:int)->int:
 while ideal>11 and FONT.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,ideal).x>room:
  ideal-=1
 return ideal

func lettering(center:Vector2,font_size:int):
 var room=FONT.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
 var pos=(center+Vector2(-room*.5,font_size*.36)).round()
 var shadow=Color("ffe6a7") if primary else Color("081511")
 var ink=Color("361e08") if primary else Color("ffebbd")
 draw_string(FONT,pos+Vector2.DOWN,caption,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,shadow)
 draw_string(FONT,pos,caption,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,ink)

func learn_face(cy:float):
 var r=roundf(minf(size.y*.32,30))
 var center:=Vector2(19+r,cy)
 draw_circle(center,r+1,Color("ffe9a8"),true,-1,true)
 draw_circle(center,r,Color("71461c"),true,-1,true)
 draw_circle(center,r-1.5,Color("103e30"),true,-1,true)
 draw_emblem(center,r*1.55)
 var left=center.x+r+13
 var room=size.x-left-22
 var font_size=label_size(room,clampi(roundi(size.y*.31),19,30))
 var label_width=FONT.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
 lettering(Vector2(left+label_width*.5,cy-size.y*.142),font_size)
 var count=Academy.lesson_count()
 var completed=clampi(progress_count,0,count)
 var baseline=Vector2(left,roundf(cy+size.y*.147))
 var secondary_size=12 if size.y<90 else 13
 draw_string(ThemeDB.fallback_font,baseline,"Royal Academy",HORIZONTAL_ALIGNMENT_LEFT,room,secondary_size,Color("412609"))
 draw_string(ThemeDB.fallback_font,baseline,str(completed)+" / "+str(count),HORIZONTAL_ALIGNMENT_RIGHT,room,secondary_size,Color("412609"))
 var bar_y=roundf(cy+size.y*.21)
 for i in count:
  var start=roundf(left+room*i/count)
  var end=roundf(left+room*(i+1)/count)
  draw_rect(Rect2(start,bar_y,end-start-1,4),Color("10513b") if i<completed else Color("895424a0"))

func secondary_face(cy:float):
 var horizontal=size.x*.5
 if stacked:
  var font_size=label_size(size.x-31,clampi(roundi(size.y*.23),14,19))
  var d=roundf(size.y*.44)
  draw_emblem(Vector2(horizontal,cy-size.y*.136),d)
  lettering(Vector2(horizontal,cy+size.y*.208),font_size)
 else:
  var d=roundf(size.y*.51)
  var gap=9.0
  var font_size=label_size(size.x-30-d-gap,clampi(roundi(size.y*.31),15,21))
  var text_width=FONT.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
  draw_emblem(Vector2(horizontal-(text_width+gap)*.5,cy),d)
  lettering(Vector2(horizontal+(d+gap)*.5,cy),font_size)

func _draw():
 if size.x<60 or size.y<40:return
 brass_frame()
 var cy=size.y*.5+(1 if is_pressed() else 0)
 if primary:learn_face(cy)
 else:secondary_face(cy)
