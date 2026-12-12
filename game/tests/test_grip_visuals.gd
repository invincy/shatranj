extends SceneTree
const Rig=preload("res://scripts/haathi_motion.gd")
var failures:=0
func _initialize():call_deferred("run")
func check(ok:bool,message:String):
 if not ok:failures+=1;push_error(message)
func snapshot()->Image:
 for i in 3:await process_frame
 await RenderingServer.frame_post_draw
 return root.get_texture().get_image()
func run():
 root.size=Vector2i(600,640)
 var app=load("res://scripts/main.gd").new();app.intro_enabled=false;root.add_child(app);await process_frame
 app.game_ui.hide();app.board_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);app._refresh_render_resolution();app.world.hide();app.scene_environment.fog_enabled=false
 var stage=Node3D.new();app.viewport.add_child(stage);app.camera.reparent(stage)
 for values in [[Vector3(-25,-35,0),1.45],[Vector3(-30,145,0),.8]]:
  var light=DirectionalLight3D.new();light.rotation_degrees=values[0];light.light_energy=values[1];stage.add_child(light)
 var folder="user://grip-review";DirAccess.make_dir_recursive_absolute(folder)
 for role in ["P","p","Q","q","K","k","R","r","N","n","B","b"]:
  var piece=app._piece(role,27);piece.reparent(stage);piece.rotation=Vector3.ZERO
  app.camera.v_offset=0;app.camera.position=piece.position+Vector3(-2.65,1.2,.35);app.camera.look_at(piece.position+Vector3(0,.9,0))
  var player=Rig.find_player(piece);player.play("attack",0);player.pause()
  player.seek(.75 if role.to_lower()=="q" else player.current_animation_length*(.44 if role.to_lower()=="p" else .5),true)
  app._held_arrow(piece,role.to_lower()=="q")
  var before:Image=await snapshot();before.save_png(folder+"/"+role+"-side.png")
  app._victim_hit(piece);var effect=piece.get_node("HitResponse");effect.set_process(false)
  var contact:Image=await snapshot();contact.save_png(folder+"/"+role+"-hit.png")
  var changed=0;var lightening=0.0
  for y in range(0,before.get_height(),2):
   for x in range(0,before.get_width(),2):
    var a=before.get_pixel(x,y);var b=contact.get_pixel(x,y);var delta=maxf(absf(a.r-b.r),maxf(absf(a.g-b.g),absf(a.b-b.b)))
    if delta>.01:changed+=1;lightening+=b.get_luminance()-a.get_luminance()
  check(changed>40 and lightening>0,role+" renders a visible warm enemy contact glint")
  effect._process(.25);await process_frame
  var after:Image=await snapshot();var error=0.0
  for y in range(0,before.get_height(),4):
   for x in range(0,before.get_width(),4):
    var a=before.get_pixel(x,y);var b=after.get_pixel(x,y);error+=absf(a.r-b.r)+absf(a.g-b.g)+absf(a.b-b.b)
  check(error<.05,role+" rendered base palette is fully restored after impact")
  app.camera.position=piece.position+Vector3(1.45,1.2,2.75);app.camera.look_at(piece.position+Vector3(0,.9,0))
  var front:Image=await snapshot();front.save_png(folder+"/"+role+"-front.png")
  print("GRIP_VISUAL ",role," changed pixels=",changed," restored error=",error)
  piece.queue_free();await process_frame
 app.queue_free();await process_frame
 print("GRIP_VISUALS failures=",failures);quit(failures)
