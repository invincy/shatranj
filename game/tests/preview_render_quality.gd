extends SceneTree
func _initialize():call_deferred("run")
func run():
 root.size=Vector2i(780,1400);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS;root.content_scale_size=Vector2i(390,700)
 var app=load("res://scripts/main.gd").new();app.intro_enabled=false;root.add_child(app);await process_frame
 app._show_home();app._home_play(false);app.display_density=2.0
 for mode in range(3):
  app.graphics_quality=mode;app._refresh_render_resolution()
  await create_timer(.3).timeout;await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("user://mobile-quality-%d.png" % mode)
 app.queue_free();await process_frame;quit()
