extends Button
const Academy=preload("res://scripts/academy_progress.gd")
var FONT:=FontVariation.new()
var caption:=""
var primary:=false
var progress_count:=0
var emblem:Texture2D
var gleam:=0.0
var highlight:Tween

func _init():
 FONT.base_font=preload("res://assets/fonts/Cinzel.ttf")
 FONT.variation_opentype={"wght":700}
 FONT.variation_embolden=.55

func _ready():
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

func seal(center:Vector2,r:float):
 draw_circle(center,r+2,Color("683712"),true,-1,true)
 draw_circle(center,r+1,Color("fff0a9"),true,-1,true)
 draw_circle(center,r,Color("153c32"),true,-1,true)
 for i in 16:
  var angle=TAU*i/16
  var axis=Vector2.from_angle(angle)
  var wing=axis.orthogonal()*1.8
  var p=center+axis*r*.74
  draw_colored_polygon([p-wing,center+axis*r*.97,p+wing],Color("d4a75e"))
 draw_arc(center,r*.71,0,TAU,48,Color("9d864e"),1,true)
 if emblem:draw_texture_rect(emblem,Rect2(center-Vector2.ONE*r*.54,Vector2.ONE*r*1.08),false,Color("fff0bc"))

func _draw():
 if size.x<60 or size.y<40:return
 draw_colored_polygon(contour(0),Color("20130b"))
 bevel(1,Color("ffe8a3"),Color("8c5e2b"))
 bevel(3,Color("754c21"),Color("41260e"))
 bevel(5,Color("ecc789"),Color("ab803f"))
 var bright=Color("ffdb88") if primary else Color("305d4c")
 var dark=Color("cc8d3c") if primary else Color("0b2723")
 bevel(6,bright.lightened(gleam*.2),dark.lightened(.10*gleam))
 var border=contour(9);border.append(border[0])
 draw_polyline(border,Color("b27934") if primary else Color("628568"),1,true)
 draw_line(Vector2(18,7),Vector2(size.x-18,7),Color(1,.9,.64,.58),1)
 if is_pressed():draw_colored_polygon(contour(6),Color(0,0,0,.13))
 var small=size.x<158
 var left=clampf(size.y*.91,60,82) if primary else (35.0 if small else 43.0)
 var right=21.0 if primary else 12.0
 var room=size.x-left-right
 var font_size=clampi(int(size.y*(.32 if primary else .31)),13,30 if primary else 21)
 while FONT.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x>room and font_size>10:font_size-=1
 var ink=Color("392007") if primary else Color("ffebb3")
 var cy=size.y*.5+(1 if is_pressed() else 0)
 if primary:seal(Vector2(left*.56,cy),minf(size.y*.29,26))
 elif emblem and left>20:
  var d=17 if small else clampf(size.y*.39,18,25)
  draw_texture_rect(emblem,Rect2(Vector2(22 if small else 28,cy)-Vector2.ONE*d*.5,Vector2.ONE*d),false,Color("ffdda1"))
 var y=cy+font_size*.36
 if primary:y=cy-3
 var pos=Vector2(left,roundf(y))
 draw_string(FONT,pos+Vector2.DOWN,caption,HORIZONTAL_ALIGNMENT_CENTER,room,font_size,Color("ffe6a7") if primary else Color("091811"))
 draw_string(FONT,pos,caption,HORIZONTAL_ALIGNMENT_CENTER,room,font_size,ink)
 if primary:
  var count=Academy.lesson_count()
  var bar=Rect2(left,size.y-18,room,4)
  draw_rect(bar,Color("86551f"))
  draw_rect(Rect2(bar.position,Vector2(room*progress_count/float(count),bar.size.y)),Color("174736"))
  var baseline=Vector2(left,bar.position.y-5)
  draw_string(ThemeDB.fallback_font,baseline,"Royal Academy",HORIZONTAL_ALIGNMENT_LEFT,room,12,ink)
  draw_string(ThemeDB.fallback_font,baseline,str(progress_count)+" / "+str(count),HORIZONTAL_ALIGNMENT_RIGHT,room,12,ink)
