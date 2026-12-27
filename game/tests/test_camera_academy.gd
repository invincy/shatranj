extends SceneTree
var failures:=0
var app
func _initialize():call_deferred("run")
func check(ok:bool,message:String):
 if not ok:
  failures+=1;push_error(message)
func frames(count:=3):
 for i in range(count):await process_frame
func run():
 app=load("res://scripts/main.gd").new();app.intro_enabled=false;app.academy.path="user://camera-academy-regression.cfg";root.add_child(app);await frames()
 app.academy.completed.clear()
 var match_state=app.game
 if "--camera-exit-only" in OS.get_cmdline_user_args():
  await capture_exit_checks(match_state)
  app.queue_free();await frames();print("CAMERA_EXIT failures=",failures);quit(failures);return
 app._show_academy();await frames()
 var menu=app.home_menu
 check(menu.academy_groups["Know your army"].visible,"Board setup starts expanded")
 menu.toggle_academy("Basics")
 for size in [Vector2i(320,640),Vector2i(414,896),Vector2i(896,414),Vector2i(1280,800)]:
  root.size=size;menu.layout();await frames()
  check(menu.scroll.get_global_rect().end.y<=size.y,"Academy scroll viewport stays on screen "+str(size))
  var choices=menu.content.get_node("Narration/Choices")
  check(choices.get_global_rect().end.x<=size.x and choices.size.y>=44,"Narration buttons fit "+str(size))
  check(menu.academy_groups.Basics.visible,"Basics can be expanded")
  check(menu.academy_groups.Basics.get_child_count()==6,"Six Basics lessons")
  check(not menu.academy_groups.Intermediate.visible,"Intermediate starts collapsed")
  for row in menu.academy_groups.Basics.get_children():
   check(row.size.y<=56 and row.size.y>=44,"Compact, touchable lesson rows")
   check(row.get_global_rect().end.x<=size.x,"Lesson fits phone width")
  menu.toggle_academy("Intermediate");await frames()
  check(menu.academy_groups.Intermediate.visible and not menu.academy_groups.Basics.visible,"Opening Intermediate collapses Basics")
  check(menu.academy_groups.Intermediate.get_child_count()==4,"Castling, pin, fork and checkmate available")
  menu.toggle_academy("Advanced");await frames()
  check(menu.academy_groups.Advanced.visible and menu.academy_groups.Advanced.get_child_count()==1,"Advanced accurately marked coming later")
  menu.toggle_academy("Basics");await frames()
  # Native wheel input must reach the ScrollContainer through lesson buttons.
  if size.y<700:
   menu.scroll.scroll_vertical=0
   await frames() # Flush layout before measuring the wheel input target.
   check(menu.scroll.get_v_scroll_bar().max_value>=menu.content.get_combined_minimum_size().y,"Expanded lesson list refreshes its scroll range")
   menu.scroll.ensure_control_visible(menu.academy_headers.Basics)
   await frames()
   var previous_scroll=menu.scroll.scroll_vertical
   var wheel=InputEventMouseButton.new();wheel.button_index=MOUSE_BUTTON_WHEEL_DOWN;wheel.pressed=true;wheel.factor=5.0;wheel.position=menu.academy_headers.Basics.get_global_rect().get_center()
   root.push_input(wheel);await frames()
   check(menu.scroll.scroll_vertical>previous_scroll,"Academy scrolls over lesson rows "+str(size))
  print("PASS Academy layout ",size)
 if "--academy-layout-only" in OS.get_cmdline_user_args():
  app.queue_free();await frames();print("ACADEMY_LAYOUT failures=",failures);quit(failures);return
 root.size=Vector2i(414,896)
 for index in range(9):
  if index in [0,6]:
   app._show_home();app._begin_training("basics" if index==0 else "tactics",index)
  else:app.training.load_lesson(index)
  var t=app.training
  var start=Time.get_ticks_msec();var saw_capture=false;var saw_overhead=false
  while t.phase!="practice" and Time.get_ticks_msec()-start<30000:
   await process_frame
   if t.camera_tween and t.camera_stage in ["movement","travel"] and not t.camera_tween.is_running():
    saw_overhead=true
    check(app.camera.position.is_equal_approx(app.board_camera),"Movement stays overhead "+str(index))
   if t.camera_stage=="capture":
    saw_capture=true
    check(index<6,"Capture close-up only for capture demonstration")
   check(not t.voice.player.stream_paused,"Narration never pauses")
  check(t.phase=="practice","Lesson reaches practice "+str(index))
  check(t.narration_time()<t.PRACTICE_CUES[index]+1,"Demonstration finishes by narration cue "+str(index)+" elapsed="+str(t.lesson_elapsed))
  check(t.voice.player.pitch_scale==1.0,"Retimed recording plays at unity; no duplicate speed adjustment")
  check(app.game.fen()==t.Lessons.LESSONS[index].fen and app.game.history.is_empty(),"Practice FEN restored "+str(index))
  check(app.academy.completed.is_empty(),"Demonstrations award no XP")
  check(app.camera.position.is_equal_approx(app.board_camera) and not t.shot_active,"Practice has stable overhead board")
  if index!=7:
   check(saw_overhead,"Movement overview shown "+str(index))
   check(t.shot_history.slice(0,3)==["introduction","movement","travel"],"Introduction precedes overhead travel")
  if index<6:check(saw_capture,"Capture close-up shown "+str(index))
  if index==3:
   check(t.shot_history.find("travel")<t.shot_history.find("capture"),"Knight L is shown before attack")
  print("PASS lesson ",index," stages=",t.shot_history," elapsed=",snappedf(t.lesson_elapsed,.01))
 var t=app.training
 t.tap(18);t.tap(35)
 while app.busy:await process_frame
 check(t.complete and t.continue_prompt.visible,"Learner can complete a lesson")
 check(app.academy.completed.has(8),"Learner completion saves XP")
 app._show_home();check(app.game==match_state,"Match restored after lesson")
 # Interrupt each asynchronous camera phase: no stale tween may take over home.
 for delay in [.2,1.5,3.5]:
  app._begin_training("basics",0);await create_timer(delay).timeout;app._show_home()
  await create_timer(.8).timeout
  check(app.game==match_state and not app.busy and not is_instance_valid(app.training),"Safe exit at "+str(delay))
 await capture_exit_checks(match_state)
 app.queue_free();await frames()
 if FileAccess.file_exists("user://camera-academy-regression.cfg"):DirAccess.remove_absolute("user://camera-academy-regression.cfg")
 print("CAMERA_ACADEMY failures=",failures);quit(failures)

func capture_exit_checks(match_state):
 # A skip while the camera is still moving must not pull a completed lesson
 # back into its close-up on the next frame.
 app._begin_training("basics",0)
 var t=app.training
 t.lesson_serial+=1;t.stop_camera();t.voice.stop();t.phase="practice"
 t.tap(12);t.tap(19)
 var deadline=Time.get_ticks_msec()+15000
 while t.camera_stage!="capture" and app.busy and Time.get_ticks_msec()<deadline:await process_frame
 check(t.camera_stage=="capture","Practice capture reaches its close-up")
 app._skip();await create_timer(.6).timeout
 check(not app.busy and t.complete and t.camera_stage=="board","Skip finishes capture once")
 check(app.camera.position.is_equal_approx(app.board_camera),"Skipped capture leaves camera overhead")
 app._show_home()
 check(app.game==match_state,"Skipped practice restores match on exit")
 app._begin_training("basics",0);t=app.training
 deadline=Time.get_ticks_msec()+15000
 while t.camera_stage!="capture" and Time.get_ticks_msec()<deadline:await process_frame
 check(t.camera_stage=="capture","Demo reaches its close-up before interruption")
 app._show_home();await create_timer(.6).timeout
 check(app.game==match_state and not app.busy,"Exit during capture restores original match")
 print("PASS practice-capture skip and mid-close-up exit")
