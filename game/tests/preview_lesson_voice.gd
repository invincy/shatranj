extends SceneTree
func _initialize(): call_deferred("run")
func run():
 var app = load("res://scripts/main.gd").new()
 app.intro_enabled = false
 root.add_child(app)
 await process_frame
 app._begin_training("basics",0)
 for size in [Vector2i(1280, 800), Vector2i(414, 896), Vector2i(896, 414), Vector2i(320, 640)]:
  root.size = size
  await process_frame
  await process_frame
  await create_timer(0.5).timeout
  await RenderingServer.frame_post_draw
  var image = root.get_texture().get_image()
  image.save_png("res://../audio/hindi/integration-backup/lesson-" + str(size.x) + "x" + str(size.y) + ".png")
 app.queue_free()
 await process_frame
 quit()
