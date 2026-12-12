extends SceneTree
var failures:=0
func _initialize():call_deferred("run")
func check(ok:bool,message:String):
 if not ok:failures+=1;push_error(message)
func run():
 root.size=Vector2i(256,256)
 var stage=Node3D.new();root.add_child(stage)
 var env=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color.BLACK
 env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color.WHITE;env.environment.ambient_light_energy=1.0;stage.add_child(env)
 var camera=Camera3D.new();camera.position=Vector3(0,0,3);camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.size=2;stage.add_child(camera);camera.look_at(Vector3.ZERO);camera.current=true
 var mesh=MeshInstance3D.new();var quad=QuadMesh.new();quad.size=Vector2(1.5,1.5);mesh.mesh=quad;stage.add_child(mesh)
 var material=ShaderMaterial.new();material.shader=load("res://scripts/team_palette.gdshader");material.set_shader_parameter("source_tint",Color.WHITE);mesh.material_override=material
 for swatch in [
  ["shadow green",Color(.035,.055,.03),true],
  ["dark olive cloth",Color(.10,.13,.075),true],
  ["muted green steel",Color(.20,.24,.18),true],
  ["bright green",Color(.15,.50,.20),true],
  ["turquoise",Color(.10,.30,.26),true],
  ["skin",Color(.65,.42,.28),false],
  ["gold",Color(.70,.50,.14),false],
  ["neutral steel",Color(.18,.18,.18),false]]:
  var image=Image.create_empty(1,1,false,Image.FORMAT_RGBA8);image.fill(swatch[1]);material.set_shader_parameter("source_map",ImageTexture.create_from_image(image))
  for i in 3:await process_frame
  await RenderingServer.frame_post_draw
  var actual=root.get_texture().get_image().get_pixel(128,128)
  if swatch[2]:check(actual.b>actual.g*1.45 and actual.b>actual.r*1.8,"Green cloth must render royal blue: "+swatch[0]+" "+str(actual))
  elif swatch[0]=="neutral steel":check(absf(actual.r-actual.g)<.015 and absf(actual.g-actual.b)<.015,"Do not tint neutral steel")
  else:check(actual.r>actual.g and actual.g>actual.b,"Preserve "+swatch[0])
  print("PALETTE ",swatch[0]," ",actual)
 stage.queue_free();await process_frame
 # Real OpenGL uploads must resolve the same baked mesh fingerprints as the
 # headless geometry tests; otherwise a phone would redo the graph repair.
 var app=load("res://scripts/main.gd").new();app.intro_enabled=false;root.add_child(app);await process_frame
 for role in ["P","p","R","r","B","b","N","n","K","k"]:
  var piece=app._piece(role,27)
  for figure in piece.find_children("*","MeshInstance3D",true,false):
   if figure.skin:check(figure.get_meta("binding_source","")=="baked",role+" OpenGL uses baked bindings")
  piece.queue_free()
 app.queue_free();await process_frame
 print("TEAM_PALETTE failures=",failures);quit(failures)
