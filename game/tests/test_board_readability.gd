extends SceneTree
var failures:=0
func _initialize():call_deferred("run")
func check(ok:bool,message:String):
 if not ok:failures+=1;push_error(message)
func frames():
 await process_frame;await process_frame;await process_frame
func run():
 var app=load("res://scripts/main.gd").new();app.intro_enabled=false;app.academy.path="user://readability-qa.cfg";root.add_child(app);await frames()
 var original=app.game;var original_offset=app.camera.v_offset
 for dimensions in [Vector2i(320,640),Vector2i(414,896),Vector2i(896,414),Vector2i(1280,800)]:
  root.size=dimensions;await frames();app._begin_training("basics",1)
  var t=app.training;t.lesson_serial+=1;t.voice.stop();t.stop_camera();t.phase="practice";t.fit_board(54.0)
  app.game=app.Rules.new(t.Lessons.LESSONS[1].fen);app.game.board[51]="p";app._sync_pieces();t.tap(27);await frames()
  var legal=app.game.legal_moves(27);var expected_moves=0;var expected_captures=0
  for move in legal:
   if move.captured=="":expected_moves+=1
   else:expected_captures+=1
  var dots=0;var captures=0;var selected=0
  for marker in t.guidance.ink.markers:
   if marker.kind=="move":dots+=1;check(marker.color==t.guidance.Ink.MOVE,"Move pips use the promised emerald")
   if marker.kind=="capture":captures+=1;check(marker.color==t.guidance.Ink.DANGER,"Captures use coral")
   if marker.kind=="selected":selected+=1;check(marker.square==27,"Gold selection sits under d4")
  check(dots==expected_moves and captures==expected_captures and selected==1,"Markers exactly match legal moves and captures")
  check(not app.piece_badges.enabled and not t.tutorial_badges.enabled,"No pasted icon discs on the board")
  for piece in app.pieces.values():
   check(piece.has_node("CourtPedestal") and piece.has_node("ContactShadow"),"Pieces have real plinths and contact shadows")
   for mesh in piece.find_children("*","MeshInstance3D",true,false):
    for surface in mesh.mesh.get_surface_count():
     var mat=mesh.get_active_material(surface)
     if mat is ShaderMaterial and mat.shader==load("res://scripts/team_palette.gdshader"):
      check(mat.get_shader_parameter("source_map")==mesh.mesh.surface_get_material(surface).albedo_texture,"Emerald team retains its original painted texture")
  if dimensions.y>dimensions.x:
   var low=Vector2(INF,INF);var high=Vector2(-INF,-INF)
   for x in [-4.69,4.69]:
    for z in [-4.69,4.69]:
     var at=app.camera.unproject_position(Vector3(x,0,z))*app.board_container.size/Vector2(app.viewport.size)+app.board_container.position
     low=low.min(at);high=high.max(at)
   var ratio=(high.x-low.x)/dimensions.x
   check(ratio>.90 and ratio<.98,"Board fills phone width without clipping its corners: "+str(ratio))
   check(high.y<t.panel.position.y-12,"Board clears the lesson card without a large empty strip")
  t.tap(35)
  var deadline=Time.get_ticks_msec()+10000
  while app.busy and Time.get_ticks_msec()<deadline:await process_frame
  await frames()
  check(t.complete and t.continue_prompt.visible,"A successful move presents the next step")
  check(t.next_button==t.continue_prompt,"Only one Next action exists")
  var cta=t.continue_prompt.get_global_rect();var card=t.panel.get_global_rect()
  check(card.encloses(cta) and cta.position.y>=card.position.y,"Next is inside the bottom lesson card")
  check(cta.end.y<=dimensions.y-30 and cta.size.y>=44,"Next is fully visible and touch sized")
  check(cta.size.x>card.size.x*.80,"Next is a prominent full-width action")
  check(t.toolbar.get_global_rect().end.y<=dimensions.y,"Labeled toolbar stays on screen")
  t.continue_prompt.pressed.emit();check(t.index==2 and not t.continue_prompt.visible,"Next opens the next lesson and resets completion")
  app._show_home();check(app.game==original and is_equal_approx(app.camera.v_offset,original_offset),"Exit restores the match and original lens framing")
  print("PASS board readability and bottom completion ",dimensions)
 app.game=app.Rules.new("7k/8/4p3/8/3N4/8/8/K7 w - - 0 1");app._sync_pieces()
 var knight=app.pieces[27];app._make_move(27,44)
 var deadline=Time.get_ticks_msec()+6000
 while app.busy and knight.get_meta("motion_phase","")!="airborne" and Time.get_ticks_msec()<deadline:await process_frame
 await frames()
 check(is_equal_approx(knight.get_node("ContactShadow").global_position.y,.089),"Contact shadow stays on the board during a knight leap")
 app._skip()
 var fires=app.battlefield.find_children("LivingBrazierFire*","Node3D",true,false)
 check(fires.size()==2,"Two layered camp fires light the board corners")
 for fire in fires:
  check(fire.has_node("FlameCore") and fire.has_node("FlameEnvelope") and fire.has_node("BrazierEmbers"),"Fire has volume, a warm core and rising embers")
 app.queue_free();await frames();print("BOARD_READABILITY failures=",failures);quit(failures)
