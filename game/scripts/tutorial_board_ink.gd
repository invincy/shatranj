extends MeshInstance3D
## Tutorial ink shares the board's 3D viewport and depth buffer.
const EDGE=Color("322015")
const GOLD=Color("ffc45c")
const LIGHT=Color("fff0c0")
const DANGER=Color("ff986e")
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
 material_override=material

func render(routes:Array,frames:Array):
 ink.clear_surfaces()
 if routes.is_empty() and frames.is_empty():return
 ink.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
 for frame in frames:corners(frame[0],frame[1])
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

func corners(square:int,color:Color):
 var origin=center(square)
 for x in [-1,1]:
  for z in [-1,1]:
   var corner=origin+Vector3(x*.445,0,z*.445)
   var a=corner-Vector3(x*.215,0,0)
   var b=corner-Vector3(0,0,z*.215)
   stroke(a,corner,.115,EDGE)
   stroke(corner,b,.115,EDGE)
   var lift=Vector3.UP*.003
   stroke(a+lift,corner+lift,.055,color)
   stroke(corner+lift,b+lift,.055,color)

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
