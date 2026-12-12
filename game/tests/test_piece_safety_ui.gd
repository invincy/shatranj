extends SceneTree
var failures:=0
var app
func _initialize():call_deferred("run")
func check(ok:bool,message:String):
 if not ok:failures+=1;push_error(message)
func frames(count:=5):
 for i in range(count):await process_frame
func run():
 app=load("res://scripts/main.gd").new();app.intro_enabled=false;app.academy.path="user://piece-safety-ui.cfg";root.add_child(app);await frames()
 var original=app.game;var old_fen=original.fen()
 app.academy.completed.clear()
 for size in [Vector2i(320,640),Vector2i(390,844),Vector2i(844,390),Vector2i(1280,800)]:
  root.size=size;app._show_academy();await frames();app.home_menu.toggle_academy("Stop Losing Pieces");await frames()
  check(app.home_menu.scroll.get_global_rect().end.y<=size.y,"Academy stays on screen")
  for language in ["hi","gu"]:
   app._begin_training("safety",10);await frames();var t=app.training
   if language=="gu":t.language_button.pressed.emit();await frames()
   t.layout();await frames()
   check(t.voice.player.playing,"Recorded audio playing: "+language)
   check(t.voice.player.pitch_scale==1.0,"Final 1.1x audio is not sped up again")
   check(t.voice.player.stream.get_length()>20,"Real complete narration loaded")
   if language=="hi":
    var routes:Array=[];var markers:Array=[];t.safety.describe(t,routes,markers)
    check(routes.size()==1 and markers.size()==1 and markers[0][2]=="threat","Threat arrow and visible coral ring")
   check(not t.portrait_view.visible and not t.portrait_space.visible,"Chapter card uses full width for teaching")
   for control in [t.panel,t.top_bar,t.next_button,t.language_button,t.voice_mute]:
    var rect=control.get_global_rect()
    check(rect.position.x>=0 and rect.position.y>=0 and rect.end.x<=size.x+1 and rect.end.y<=size.y+1,"Controls fit viewport "+str(size)+" "+str(control.name))
   check(t.language_button.size.x>=44 and t.voice_mute.size.x>=44,"Touch targets at least 44px")
   if DisplayServer.get_name()!="headless" and language=="hi":
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png("/workspace/scratch/7fe454e344af/safety-%dx%d.png"%[size.x,size.y])
   t.voice_mute.button_pressed=true;await frames()
   check(not t.voice.player.playing,"Mute stops narration")
   t.voice_mute.button_pressed=false;t.load_lesson(10);await frames()
   check(t.voice.player.playing and t.safety.stage=="explain","Replay restarts narration and lesson together")
   t.next_button.pressed.emit();await process_frame
   app._show_academy();await frames()
   check(not is_instance_valid(app.training) and app.game==original and app.game.fen()==old_fen,"Exit restores exact match and cancels audio")
  print("PASS safety UI ",size)
 # Verify an actual final MP3 ended event advances the demo in each language.
 if "--audio-endings" in OS.get_cmdline_user_args():
  for language in ["hi","gu"]:
   app._begin_training("safety",10);await frames();var t=app.training
   if language=="gu":t.language_button.pressed.emit()
   var deadline=Time.get_ticks_msec()+45000
   while t.safety.stage=="explain" and Time.get_ticks_msec()<deadline:await process_frame
   check(t.safety.stage!="explain","Actual MP3 ending advances "+language)
   check(not t.complete,"Audio ending awards no XP")
   app._show_academy();await frames()
 app.queue_free();await frames()
 if FileAccess.file_exists("user://piece-safety-ui.cfg"):DirAccess.remove_absolute("user://piece-safety-ui.cfg")
 print("PIECE_SAFETY_UI failures=",failures);quit(failures)
