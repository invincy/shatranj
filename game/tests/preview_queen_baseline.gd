extends SceneTree
func _initialize():call_deferred("run")
func run():
 root.size=Vector2i(760,900)
 var app=load("res://scripts/main.gd").new();app.intro_enabled=false;root.add_child(app);await process_frame
 app._show_home();app._home_play(false);app.game_ui.hide();app.home_active=false
 app.board_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);app.board_container.size=root.size
 var doc=GLTFDocument.new();var state=GLTFState.new()
 assert(doc.append_from_file("res://../builds/queen-rework/before-rani.glb",state)==OK)
 var old=doc.generate_scene(state);var packed=PackedScene.new();packed.pack(old);old.free();app.assets["rani"]=packed
 var prefix="before" if "--before" in OS.get_cmdline_user_args() else "after"
 for role in ["Q"]:
  for piece in app.pieces.values():piece.queue_free()
  app.pieces.clear();await process_frame
  var model=app._piece(role,27);app.pieces[27]=model;model.rotation.y=PI
  var look=model.position+Vector3(0,1.0 if role=="R" else .85,0)
  app.camera.position=look+Vector3(.9,.32,-2.7 if role=="R" else -2.15);app.camera.look_at(look)
  app._update_court_visibility()
  await create_timer(.2).timeout;await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("user://queen-baseline-full.png")
 var queen=app.pieces[27]
 for view in ["face","side","draw"]:
  var look=queen.position+Vector3(0,1.18,0)
  app.camera.position=look+Vector3(.12,.025,-.65) if view=="face" else look+Vector3(.65,.03,-.25)
  if view=="draw":
   look=queen.position+Vector3(0,1.03,0);app.camera.position=look+Vector3(1.4,.3,-1.3)
   app._animate(queen,"attack");var player=app._animation_player(queen);player.advance(.15);player.pause();player.seek(.74,true)
  app.camera.look_at(look);await create_timer(.15).timeout;await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("user://queen-baseline-"+view+".png")
 app.queue_free();await process_frame;quit()
