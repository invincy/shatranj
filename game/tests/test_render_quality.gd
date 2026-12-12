extends SceneTree
func _initialize():call_deferred("run")
func run():
 root.size=Vector2i(390,844)
 var app=load("res://scripts/main.gd").new();app.intro_enabled=false;root.add_child(app);await process_frame
 app._show_home();app._home_play(false);app.display_density=3.0
 for mode in range(3):
  app.graphics_quality=mode;app._refresh_render_resolution();await process_frame
  assert(app.viewport.size.x==[390,585,780][mode])
  var event=InputEventMouseButton.new();event.button_index=MOUSE_BUTTON_LEFT;event.pressed=true
  event.position=app.camera.unproject_position(app._square_pos(12))*app.board_container.size/Vector2(app.viewport.size)
  app._select(-1);app._board_input(event);assert(app.selected==12)
 # Both armies retain their textured materials without self-lit cloth/skin.
 for piece in app.pieces.values():
  for mesh in piece.find_children("*","MeshInstance3D",true,false):
   if mesh.layers!=3:continue
   for surface in mesh.mesh.get_surface_count():
    var material=mesh.get_active_material(surface)
    if material is StandardMaterial3D and mesh.mesh.surface_get_material(surface) is StandardMaterial3D:
     assert(not material.emission_enabled,"court piece must not glow")
     assert(material.albedo_texture==mesh.mesh.surface_get_material(surface).albedo_texture,"original court texture preserved")
 var sizing=load("res://scripts/render_quality.gd")
 var bounded=sizing.target_size(Vector2(2000,3000),3.0,2)
 assert(bounded.x*bounded.y<=3600000)
 app._begin_training("basics",0);await process_frame
 app.training.lesson_serial+=1;app.training.phase="practice";app.training.voice.stop();app.training.stop_camera()
 assert(app.training.panel.size.x-app.training.portrait_space.custom_minimum_size.x>=150,"hero leaves a separate instruction column")
 var portrait=app.training.portrait_view;portrait.refresh_resolution();portrait.frame_model()
 var foot=portrait.camera.unproject_position(Vector3(0,.038,0))*portrait.size/Vector2(portrait.viewport3d.size)
 assert(portrait.position.y+foot.y<=app.training.panel.position.y+app.training.panel.size.y-60+3.0,"portrait feet stay above controls")
 app._show_home();app.queue_free();await process_frame
 print("PASS density-aware resolution, three quality levels, pixel budget, touch projection, portrait foot baseline, lesson exit")
 quit()
