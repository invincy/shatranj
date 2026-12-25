extends RefCounted

# Drawn at native UI resolution. No viewport textures or per-frame redraws.
const GOLD=Color("e6c182")
const INK=Color("102b27")
const IVORY=Color("fff1d6")
const JADE=Color("82e3b5")

static func surface(bg:Color,border:Color,radius:=6)->StyleBoxFlat:
 var box=StyleBoxFlat.new()
 box.bg_color=bg;box.border_color=border
 box.set_border_width_all(1 if border.a>0 else 0)
 box.set_corner_radius_all(radius)
 box.content_margin_left=4;box.content_margin_right=4
 box.content_margin_top=2;box.content_margin_bottom=2
 return box

static func tool(button:Button):
 button.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
 button.add_theme_stylebox_override("hover",surface(Color("1c3c34"),Color("766344")))
 button.add_theme_stylebox_override("pressed",surface(Color("2b5245"),GOLD))
 button.add_theme_stylebox_override("focus",surface(Color.TRANSPARENT,Color("caa15a88")))

static func diamond(canvas:Control,at:Vector2,r:float,color:Color):
 canvas.draw_colored_polygon(PackedVector2Array([at+Vector2.UP*r,at+Vector2.RIGHT*r,at+Vector2.DOWN*r,at+Vector2.LEFT*r]),color)

static func turn_band(label:Label):
 var tint:Color=label.get_theme_color("font_color")
 var center:=label.size*.5
 var half_text:=label.get_theme_font("font").get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,label.get_theme_font_size("font_size")).x*.5
 var edge:=half_text+24.0
 if center.x<edge+3:return
 var at:=center-Vector2(edge-4,0)
 if tint==IVORY:
  diamond(label,at,6.0,GOLD)
  diamond(label,at,3.0,INK)
 elif tint==JADE:
  for i in range(8):
   var axis:=Vector2.from_angle(i*PI/4.0)
   canvas_leaf(label,at,axis,tint)
  diamond(label,at,3.0,GOLD)
 else:
  for i in range(12):
   var axis:=Vector2.from_angle(i*PI/6.0)
   label.draw_line(at+axis*6.7,at+axis*(11 if i%2==0 else 9),tint,1.45,true)
  label.draw_circle(at,4.6,tint,true,-1.0,true)
 for side in [-1,1]:
  var start:=center+Vector2(side*(edge+14),0)
  var stop:=center+Vector2(side*(center.x-4),0)
  if absf(start.x-center.x)+6.0<absf(stop.x-center.x):
   label.draw_line(start,stop,Color("c8a36765"),1.0,true)
   diamond(label,start,2.8,GOLD)

static func canvas_leaf(canvas:Control,at:Vector2,axis:Vector2,tint:Color):
 var mid:=at+axis*6.5
 var width:=axis.orthogonal()*2.1
 canvas.draw_colored_polygon(PackedVector2Array([at+axis*3.3,mid-width,at+axis*11.0,mid+width]),tint)

static func rail(bar:HBoxContainer):
 bar.draw_style_box(surface(INK,Color("886c43"),8),Rect2(Vector2.ZERO,bar.size))
 for button in bar.get_children().slice(1):
  var x:float=button.position.x-2
  bar.draw_line(Vector2(x,10),Vector2(x,bar.size.y-10),Color("c8a36750"),1.0)

static func match_icon(button:Button,symbol:String):
 var at:=Vector2(button.size.x*.5,button.size.y*.34)
 var ink:=IVORY if button.is_pressed() else GOLD
 if symbol=="home":
  # A scalloped palace arch and finial.
  button.draw_polyline(PackedVector2Array([at+Vector2(-9,7),at+Vector2(-7,7),at+Vector2(-7,-3),at+Vector2(0,-8),at+Vector2(7,-3),at+Vector2(7,7),at+Vector2(9,7)]),ink,1.6,true)
  button.draw_arc(at+Vector2(0,3),3.2,PI,TAU,10,ink,1.5,true)
  for x in [-3.2,3.2]:button.draw_line(at+Vector2(x,3),at+Vector2(x,8),ink,1.6,true)
  diamond(button,at+Vector2(0,-9),2.2,ink)
 elif symbol=="menu":
  for i in range(3):
   var pos:=at+Vector2(0,(i-1)*6)
   button.draw_line(pos-Vector2(9,0),pos+Vector2(9,0),ink,1.5,true)
   diamond(button,pos+Vector2(4 if i==1 else -4,0),3.0,ink)
 elif symbol=="flip":
  for side in [-1,1]:
   var offset:float=0 if side==1 else PI
   button.draw_arc(at,8,offset+.3,offset+2.85,16,ink,1.6,true)
   button.draw_polyline(PackedVector2Array([at+Vector2(-3,3)*side,at+Vector2(-8,2)*side,at+Vector2(-9,7)*side]),ink,1.6,true)
 else:
  button.draw_arc(at-Vector2(2,2),7.0,0,TAU,28,ink,1.6,true)
  button.draw_line(at+Vector2(3,3),at+Vector2(9,9),ink,2.3,true)
  button.draw_line(at+Vector2(-5,-2),at+Vector2(1,-2),ink,1.4,true)
  if symbol=="in":button.draw_line(at+Vector2(-2,-5),at+Vector2(-2,1),ink,1.4,true)
