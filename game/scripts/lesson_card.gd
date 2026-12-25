extends PanelContainer
const Hud=preload("res://scripts/royal_hud.gd")
var portrait_width:=0.0
var portrait_center:=Vector2.ZERO
var portrait_foot:=Vector2.ZERO
var portrait_floor:=0.0
func _ready():
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 resized.connect(queue_redraw)
func _draw():
 # A quiet arched niche frames only the portrait, never the written exercises.
 if portrait_width>0 and portrait_floor>50:
  var radius:=minf(portrait_width*.43,portrait_floor*.46)
  var center:=portrait_center
  for i in range(16,0,-1):
   draw_circle(center,radius*i/16.0,Color(.91,.72,.38,.011))
  for r in [radius,radius-4]:
   draw_arc(center,r,-PI,0,42,Color("d4b77c54"),1.0,true)
   for side in [-1,1]:
    var p:=center+Vector2(side*r,0)
    draw_line(p,Vector2(p.x,portrait_floor-4),Color("d4b77c54"),1.0,true)
  Hud.diamond(self,center+Vector2.UP*radius,3.0,Hud.GOLD)
  if portrait_foot.y>4:
   draw_set_transform(portrait_foot+Vector2(0,2),0,Vector2(1,.17))
   for i in range(8,0,-1):
    draw_circle(Vector2.ZERO,radius*.75*i/8.0,Color(0,.02,.01,.15))
   draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
 var gold=Color("d3ad67b0")
 for corner in [Vector2(8,8),Vector2(size.x-8,8),Vector2(8,size.y-8),Vector2(size.x-8,size.y-8)]:
  var direction=Vector2(1 if corner.x<size.x*.5 else -1,1 if corner.y<size.y*.5 else -1)
  draw_polyline(PackedVector2Array([corner+Vector2(0,11*direction.y),corner,corner+Vector2(11*direction.x,0)]),gold,1.0,true)
  Hud.diamond(self,corner+direction*4,1.75,gold)
