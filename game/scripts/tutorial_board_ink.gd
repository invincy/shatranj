extends MeshInstance3D
## Tutorial ink shares the board's 3D viewport and depth buffer.
const EDGE=Color("322015")
const GOLD=Color("ffc45c")
const LIGHT=Color("fff0c0")
const DANGER=Color("ff816e")
const MOVE=Color("4fe5a2")
var markers:Array=[]
const SURFACE_HEIGHT=0.038
var ink:=ImmediateMesh.new()
var board

func _ready():
 mesh=ink
 cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var material:=StandardMaterial3D.new()
 material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 material.vertex_color_use_as_albedo=true
 material.vertex_color_is_srgb=true
 material.cull_mode=BaseMaterial3D.CULL_DISABLED
 material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 material_override=material

func render(routes:Array,frames:Array):
 ink.clear_surfaces();markers.clear()
 if routes.is_empty() and frames.is_empty():return
 ink.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
 for frame in frames:mark(frame[0],frame[1],frame[2] if frame.size()>2 else "focus")
 for route in routes:ribbon(route[0],route[1])
 ink.surface_end()

func center(square:int)->Vector3:
 return board._square_pos(square)+Vector3.UP*SURFACE_HEIGHT

func triangle(a:Vector3,b:Vector3,c:Vector3,color:Color):
 ink.surface_set_color(color)
 ink.surface_add_vertex(a)
 ink.surface_add_vertex(b)
 ink.surface_add_vertex(c)

func stroke(a:Vector3,b:Vector3,width:float,color:Color):
 var side=(b-a).normalized().cross(Vector3.UP)*width*.5
 triangle(a-side,a+side,b+side,color)
 triangle(a-side,b+side,b-side,color)

func ring(square:int,inner:float,outer:float,color:Color):
 var origin=center(square)+Vector3.UP*.003
 for i in range(48):
  var a=TAU*i/48.0;var b=TAU*(i+1)/48.0
  var left=Vector3(cos(a),0,sin(a));var right=Vector3(cos(b),0,sin(b))
  triangle(origin+left*inner,origin+left*outer,origin+right*outer,color)
  triangle(origin+left*inner,origin+right*outer,origin+right*inner,color)
func mark(square:int,color:Color,kind:String):
 markers.append({"square":square,"kind":kind,"color":color})
 match kind:
  "move":
   ring(square,0,.13,Color(MOVE,.70));ring(square,.105,.14,MOVE)
  "capture":
   ring(square,.425,.475,DANGER);ring(square,.38,.49,Color(DANGER,.18))
  "threat":
   ring(square,.44,.49,DANGER);ring(square,.39,.52,Color(DANGER,.18))
  "selected":
   ring(square,.38,.49,Color(GOLD,.22));ring(square,.425,.465,GOLD)
  _:
   ring(square,.24,.28,color)

func ribbon(squares:Array,color:Color):
 var points:=PackedVector3Array()
 for square in squares:points.append(center(square)+Vector3.UP*.008)
 var last=points.size()-1
 var direction=(points[last]-points[last-1]).normalized()
 points[0]+=(points[1]-points[0]).normalized()*.34
 var tip=points[last]-direction*.32
 var side=direction.cross(Vector3.UP)
 points[last]=tip-direction*.22
 for i in range(last):
  stroke(points[i],points[i+1],.15,EDGE)
 var lift=Vector3.UP*.003
 for i in range(last):
  stroke(points[i]+lift,points[i+1]+lift,.082,color)
 var base=points[last]-direction*.04
 triangle(tip+lift,base+side*.185+lift,base-side*.185+lift,EDGE)
 lift*=2
 triangle(tip-direction*.042+lift,base+direction*.024+side*.127+lift,base+direction*.024-side*.127+lift,color)
