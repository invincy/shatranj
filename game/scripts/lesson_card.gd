extends PanelContainer
func _ready():
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 resized.connect(queue_redraw)
func _draw():
 # A soft pool of amber light connects the separately lit portrait to the card.
 var center=Vector2(size.x*.80,minf(90,size.y*.32))
 for i in range(30,0,-1):draw_circle(center,float(i)*3.6,Color(.83,.61,.30,.004))
 var gold=Color("c6a262");gold.a=.55
 for corner in [Vector2(9,9),Vector2(size.x-9,9),Vector2(9,size.y-9),Vector2(size.x-9,size.y-9)]:
  var direction=Vector2(1 if corner.x<size.x*.5 else -1,1 if corner.y<size.y*.5 else -1)
  draw_polyline(PackedVector2Array([corner+Vector2(0,13*direction.y),corner,corner+Vector2(13*direction.x,0)]),gold,1.0,true)
  var diamond=corner+direction*5
  draw_colored_polygon(PackedVector2Array([diamond+Vector2(0,-2),diamond+Vector2(2,0),diamond+Vector2(0,2),diamond+Vector2(-2,0)]),gold)
