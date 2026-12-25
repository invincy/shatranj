extends RefCounted
const MOVE=Color("4fe5a2")
const CAPTURE=Color("ff816e")
const SELECTED=Color("f1cb75")
const CONTACT=preload("res://scripts/contact_shadow.gdshader")
static func material(color:Color,metal:=0.0)->StandardMaterial3D:
 var m=StandardMaterial3D.new();m.albedo_color=color;m.metallic=metal;m.roughness=.86;return m
static var turned_bases: Dictionary = {}

## Turned profile with an enamel waist, bright bead and contrasting top rim.
## Shared dimensions keep feet, contact shadows and captures at the original height.
static func _turned_base(emerald: bool) -> ArrayMesh:
 if turned_bases.has(emerald):return turned_bases[emerald]
 var cast=preload("res://scripts/court_metal.gd").new()
 var gold=Color("eab45d")
 var edge=Color("ffe6a9")
 var bronze=Color("95602f")
 var inlay=Color("0d5243") if emerald else Color("932c17")
 var lip=Color("2a9974") if emerald else Color("ffc567")
 var stone=Color("294039") if emerald else Color("a77447")
 var profile=[
  [0.0,0.0,stone],[.326,0.0,bronze],[.34,.009,gold],[.34,.016,edge],[.328,.024,gold],
  [.305,.027,bronze],[.295,.033,inlay],[.295,.061,inlay],
  [.307,.065,bronze],[.32,.071,gold],[.32,.079,edge],[.31,.089,lip],
  [.295,.0936,lip],[.260,.0936,lip],[.253,.0936,gold],[0.0,.0936,stone]]
 const SIDES=48
 for i in SIDES:
  var left=Vector3.BACK.rotated(Vector3.UP,TAU*i/SIDES)
  var right=Vector3.BACK.rotated(Vector3.UP,TAU*(i+1)/SIDES)
  for j in range(1,profile.size()):
   var p=profile[j-1];var q=profile[j]
   cast.quad(left*p[0]+Vector3.UP*p[1],left*q[0]+Vector3.UP*q[1],right*q[0]+Vector3.UP*q[1],right*p[0]+Vector3.UP*p[1],q[2])
  # Paired etchings on jade; single elongated diamonds on saffron.
  var radial=(left+right).normalized()
  var axis=Vector3.UP.cross(radial)
  var top=radial*.277+Vector3.UP*.094
  var waist=radial*.296+Vector3.UP*.047
  var width=.008 if emerald else .017
  if emerald or i%2==0:
   cast.quad(waist-axis*width,waist+Vector3.UP*.011,waist+axis*width,waist-Vector3.UP*.011,edge)
  if i%4==0 or (emerald and i%4==1):
   cast.quad(top-axis*width,top-radial*.014,top+axis*width,top+radial*.014,edge if emerald else inlay)
 turned_bases[emerald]=cast.finish()
 return turned_bases[emerald]

static func plinth(parent:Node3D,emerald:bool,factor:float)->Node3D:
 var base=Node3D.new();base.name="CourtPedestal";base.position.y=.038;base.scale=Vector3(factor,1,factor);parent.add_child(base)
 var metal=MeshInstance3D.new();metal.name="InlaidRim";metal.mesh=_turned_base(emerald);metal.layers=3;base.add_child(metal)
 var shadow=preload("res://scripts/ground_contact.gd").new();shadow.name="ContactShadow";var plane=PlaneMesh.new();plane.size=Vector2.ONE*1.05*factor;shadow.mesh=plane;shadow.position.y=.034;shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;shadow.material_override=ShaderMaterial.new();shadow.material_override.shader=CONTACT;parent.add_child(shadow)
 return base
static func marker(parent:Node3D,position:Vector3,color:Color,dot:bool)->MeshInstance3D:
 var ob=MeshInstance3D.new();var m=material(color);m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;m.albedo_color=Color(color,.85)
 if dot:
  var shape=CylinderMesh.new();shape.top_radius=.12;shape.bottom_radius=.12;shape.height=.009;shape.radial_segments=32;ob.mesh=shape;ob.set_meta("kind","move")
 else:
  var ring=TorusMesh.new();ring.inner_radius=.425;ring.outer_radius=.475;ring.rings=40;ring.ring_segments=8;ob.mesh=ring;ob.set_meta("kind","capture" if color==CAPTURE else "selected")
 ob.material_override=m;ob.position=position+Vector3.UP*.045;ob.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;parent.add_child(ob);return ob

# An outlined corner on each side of the destination stays visible beside
# a wide animal. The source circle remains different from the landing marks.
static var corners:ArrayMesh
static func landing(parent:Node3D,at:Vector3)->MeshInstance3D:
 if not corners:
  var tool=SurfaceTool.new()
  tool.begin(Mesh.PRIMITIVE_TRIANGLES)
  for i in 4:
   var turn=Basis(Vector3.UP,i*PI*.5)
   for layer in 2:
    var outer=.49 if layer==0 else .468
    var inner=.375 if layer==0 else .398
    var end=.18 if layer==0 else .205
    var y=.05+layer*.002
    tool.set_color(Color("402816") if layer==0 else Color("ffe183"))
    for point in [Vector2(end,outer),Vector2(outer,outer),Vector2(end,inner),Vector2(end,inner),Vector2(outer,outer),Vector2(outer,inner),Vector2(inner,inner),Vector2(outer,inner),Vector2(outer,end),Vector2(outer,end),Vector2(inner,end),Vector2(inner,inner)]:
     tool.add_vertex(turn*Vector3(point.x,y,point.y))
  var mat=StandardMaterial3D.new()
  mat.vertex_color_use_as_albedo=true;mat.vertex_color_is_srgb=true
  mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;mat.cull_mode=BaseMaterial3D.CULL_DISABLED
  tool.set_material(mat);tool.index();corners=tool.commit()
 var mark=MeshInstance3D.new()
 mark.name="LandingCorners";mark.mesh=corners;mark.position=at
 mark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(mark)
 return mark
