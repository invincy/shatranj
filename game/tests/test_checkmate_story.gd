extends SceneTree
var failures:=0
func check(ok:bool,title:String):
 if ok:print("PASS ",title)
 else:failures+=1;push_error(title)
func _initialize():call_deferred("run")
func run():
 var app=load("res://scripts/main.gd").new()
 app.intro_enabled=false
 app.academy.path="user://checkmate-lesson-test.cfg"
 root.add_child(app)
 await process_frame
 var original=app.game
 app._begin_training("tactics",9)
 var t=app.training
 t.set_process(false)
 for language in ["hi","gu"]:
  if language=="gu":t.language_button.pressed.emit()
  check(t.story.language==language and t.voice.player.playing,"recording starts: "+language)
  t.voice.stop()
  for i in range(9):
   t.lesson_elapsed=t.voice.wall_seconds(40.0)
   t.story.update(t)
   while app.busy:await process_frame
   if i==2:check(app.game.board[59]=="k" and not app.game.in_check("b"),"king escaped")
   if i==7:check(app.game.outcome()=="checkmate","queen demo checkmates")
   if i<8:check(not t.complete,"demonstration cannot award progress")
  check(t.phase=="practice" and app.game.history.is_empty(),"fresh mirrored practice")
  t.tap(41);t.tap(33)
  check(app.game.history.is_empty(),"reject a legal non-mate")
  t.tap(49)
  while app.busy:await process_frame
  check(t.complete and t.continue_prompt.visible and app.game.outcome()=="checkmate","solve and finish")
 app._show_home()
 check(app.game==original,"restore match")
 app.queue_free();await process_frame
 quit(failures)
