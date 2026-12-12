extends Node3D
var light:OmniLight3D
var clock:=0.0
func _ready():
 name="LivingBrazierFire"
 light=OmniLight3D.new();light.name="BrazierGlow";light.position=Vector3(0,.35,0);light.light_color=Color("ffc078");light.light_energy=1.8;light.omni_range=5.8;light.omni_attenuation=1.7;light.shadow_enabled=false;add_child(light)
 for inner in [false,true]:
  var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
  var n=18
  for j in range(6):
   for i in range(n):
    for uv in [Vector2(i,j),Vector2(i+1,j),Vector2(i+1,j+1),Vector2(i,j),Vector2(i+1,j+1),Vector2(i,j+1)]:
     var h=uv.y/6.0;var angle=TAU*uv.x/n
     var radius=(.18+.09*sin(h*PI))*pow(1.0-h,.8)
     st.set_uv(Vector2(uv.x/n,h));st.add_vertex(Vector3(cos(angle)*radius+sin(h*3.0)*.05,h*.83,sin(angle)*radius))
  st.generate_normals()
  var flame=MeshInstance3D.new();flame.name="FlameCore" if inner else "FlameEnvelope";flame.mesh=st.commit();flame.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  var material=ShaderMaterial.new();material.shader=preload("res://scripts/camp_flame.gdshader");material.set_shader_parameter("warm",Color("ffd66c") if inner else Color("f77f24"));material.set_shader_parameter("phase",2.0 if inner else 0.0);flame.material_override=material
  if inner:flame.scale=Vector3(.65,.72,.65)
  add_child(flame)
 var sparks=CPUParticles3D.new();sparks.name="BrazierEmbers";sparks.amount=16;sparks.lifetime=1.7;sparks.preprocess=1.7;sparks.direction=Vector3.UP;sparks.spread=16;sparks.gravity=Vector3(.03,.18,0);sparks.initial_velocity_min=.25;sparks.initial_velocity_max=.55;sparks.emission_shape=CPUParticles3D.EMISSION_SHAPE_SPHERE;sparks.emission_sphere_radius=.15;sparks.position.y=.25
 var dot=QuadMesh.new();dot.size=Vector2(.026,.026);sparks.mesh=dot
 var m=StandardMaterial3D.new();m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;m.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES;m.vertex_color_use_as_albedo=true;m.albedo_color=Color("ffc46b");sparks.material_override=m;sparks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var ramp=Gradient.new();ramp.set_color(0,Color(1,.8,.3,0));ramp.add_point(.2,Color(1,.8,.3,.85));ramp.set_color(1,Color(1,.3,.04,0));sparks.color_ramp=ramp;add_child(sparks)
func _process(delta:float):
 if not is_visible_in_tree():return
 clock+=delta;light.light_energy=1.8+.12*sin(clock*6.3)+.07*sin(clock*10.7)
