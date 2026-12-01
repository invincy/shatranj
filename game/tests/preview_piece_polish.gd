extends SceneTree
func _initialize():call_deferred("run")
func run():
 root.size=Vector2i(760,900)
 var app=load("res://scripts/main.gd").new();app.intro_enabled=false;root.add_child(app);await process_frame
 app._show_home();app._home_play(false);app.game_ui.hide();app.home_active=false
 app.board_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);app.board_container.size=root.size
 var prefix="before" if "--before" in OS.get_cmdline_user_args() else "after"
 for role in ["P","R","B","N","Q","K","k"]:
  for piece in app.pieces.values():piece.queue_free()
  app.pieces.clear();await process_frame
  var model=app._piece(role,27);app.pieces[27]=model;model.rotation.y=PI
  var look=model.position+Vector3(0,1.0 if role=="R" else .85,0)
  app.camera.position=look+Vector3(.9,.32,-2.7 if role=="R" else -2.15);app.camera.look_at(look)
  app._update_court_visibility()
  await create_timer(.2).timeout;await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("user://piece-polish-"+prefix+"-"+("mughal" if role=="k" else role)+".png")
 app.queue_free();await process_frame;quit()
