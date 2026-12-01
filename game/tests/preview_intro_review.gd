extends SceneTree
func _initialize(): call_deferred("run")
func run():
 var app=load("res://scripts/main.gd").new()
 app.intro_enabled=false
 root.add_child(app)
 await process_frame
 app._start_intro()
 if app.intro_tween:app.intro_tween.kill()
 app.camera.position=Vector3(0,8,13)
 app.camera.look_at(Vector3(0,0,-1))
 for size in [Vector2i(1280,800),Vector2i(414,896),Vector2i(896,414),Vector2i(320,640)]:
  root.size=size
  await process_frame
  await process_frame
  await create_timer(.4).timeout
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("user://intro-review-"+str(size.x)+".png")
  var button=app.intro_panel.find_child("SkipIntro",true,false)
  print("INTRO_LAYOUT ",size," panel=",app.intro_panel.get_global_rect()," skip=",button.get_global_rect())
 app._end_intro()
 app.queue_free()
 await process_frame
 quit()
