extends RefCounted
const MOVE=Color("4fe5a2")
const CAPTURE=Color("ff816e")
const SELECTED=Color("f1cb75")
const CONTACT=preload("res://scripts/contact_shadow.gdshader")
static func material(color:Color,metal:=0.0)->StandardMaterial3D:
 var m=StandardMaterial3D.new();m.albedo_color=color;m.metallic=metal;m.roughness=.86;return m
static func plinth(parent:Node3D,blue:bool,factor:float)->Node3D:
 var base=Node3D.new();base.name="CourtPedestal";base.position.y=.038;base.scale=Vector3(factor,1,factor);parent.add_child(base)
 var stone=material(Color("657180") if blue else Color("67584a"))
 var brass=material(Color("b2bdcc") if blue else Color("a58a54"),.35)
 for part in [[.34,.018,.009,brass],[.30,.056,.046,stone],[.315,.018,.0846,brass]]:
  var ob=MeshInstance3D.new();var mesh=CylinderMesh.new();mesh.top_radius=part[0];mesh.bottom_radius=part[0];mesh.height=part[1];mesh.radial_segments=40;ob.mesh=mesh;ob.position.y=part[2];ob.material_override=part[3];ob.layers=3;base.add_child(ob)
 var rim=MeshInstance3D.new();var torus=TorusMesh.new();torus.inner_radius=.305;torus.outer_radius=.322;torus.rings=40;torus.ring_segments=6;rim.mesh=torus;rim.position.y=.075;rim.material_override=material(Color("84b5e7") if blue else Color("cd8754"),.25);rim.layers=3;base.add_child(rim)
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
