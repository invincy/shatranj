extends SceneTree
var failures:=0
func _initialize():call_deferred("run")
func check(ok:bool,message:String):
 if not ok:failures+=1;push_error(message)
func run():
 var app=load("res://scripts/main.gd").new();app.intro_enabled=false;app.academy.path="user://portrait-hero-qa.cfg";root.add_child(app);await process_frame
 var original=app.game
 app._begin_training("basics",0);var t=app.training
 t.lesson_serial+=1;t.phase="practice";t.voice.stop();t.stop_camera()
 for dimensions in [Vector2i(320,640),Vector2i(390,844),Vector2i(414,896),Vector2i(1280,800)]:
  root.size=dimensions;await process_frame;await process_frame;t.layout();await process_frame
  for role in ["P","R","B","N","Q","K"]:
   var v=t.portrait_view
   v.show_piece(role,12);await process_frame
   var low=Vector2(INF,INF);var high=Vector2(-INF,-INF)
   for mesh in v.model.find_children("*","MeshInstance3D",true,false):
    if not mesh.is_visible_in_tree():continue
    for point in range(8):
     var screen=v.camera.unproject_position(mesh.global_transform*mesh.get_aabb().get_endpoint(point))*v.size/Vector2(v.viewport3d.size)+v.position
     low=low.min(screen);high=high.max(screen)
   var panel=t.panel.get_global_rect()
   check(low.x>=v.position.x and high.x<=v.position.x+v.size.x,"Full "+role+" silhouette fits its transparent viewport")
   var feet=v.camera.unproject_position(Vector3(0,.038,0))*v.size/Vector2(v.viewport3d.size)+v.position
   check(low.y>=66 and feet.y<=panel.end.y-58,"Hero clears the top navigation and bottom controls")
   if dimensions.y>dimensions.x:
    check(low.y<=panel.position.y-30,"Head extends above the card: "+role+" "+str(dimensions))
    check(high.y-low.y>=115,"Hero remains visibly larger than the old thumbnail")
   if dimensions.x>=1000:
    check(high.y-low.y>=225,"Tall lesson panel uses the space for the full miniature")
    check(feet.y<=t.progress_meter.get_global_rect().position.y-8,"Base stays above the progress meter")
   check(t.panel.size.x-t.portrait_space.custom_minimum_size.x>=150,"Separate instruction column remains readable")
   if DisplayServer.get_name()!="headless":
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png("user://portrait-hero-"+str(dimensions.x)+"-"+role+".png")
  print("PASS hero portraits ",dimensions)
 app._show_home();check(app.game==original,"Portrait changes preserve the current match")
 app.queue_free();await process_frame
 print("PORTRAIT_HERO failures=",failures);quit(failures)
