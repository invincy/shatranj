extends SceneTree
func _initialize():call_deferred("run")
func run():
 var app=load("res://scripts/main.gd").new()
 app.intro_enabled=false
 app.academy.path="user://elephant-opening-test.cfg"
 root.add_child(app)
 await process_frame
 var original=app.game
 app.academy.completed.clear()
 assert(app.academy.next_lesson()==12)
 app._begin_training("basics")
 var t=app.training
 for lang in [0,1]:
  t.load_lesson(12)
  assert(t.phase=="choose_language" and not t.voice.player.playing)
  assert(t.opening.choices.visible and app.game.board.count("R")==2)
  t.opening.choices.get_child(lang).pressed.emit()
  assert(t.phase=="meet_army" and t.voice.player.playing)
  t.tap(7)
  assert(t.phase=="meet_army")
  t.voice.stop();t.opening.remaining=0
  await process_frame;await process_frame
  assert(t.phase=="meet_demo")
  t.opening.remaining=t.opening.demo_move_at
  await process_frame;await process_frame
  assert(app.game.board[24]=="R")
  while app.busy:await process_frame
  t.voice.stop();t.opening.remaining=0
  await process_frame;await process_frame
  assert(t.phase=="meet_select" and app.game.turn=="w")
  for square in [5,23]:
   t.tap(24);assert(t.phase=="meet_select")
   t.tap(7);assert(t.phase=="meet_move" and t.voice.player.playing)
   t.tap(14);assert(t.phase=="meet_move")
   t.tap(square)
   while app.busy:await process_frame
   assert(t.complete and app.pieces.has(square))
   assert(t.feedback.text==t.opening.LINES[lang][4 if square==5 else 5])
   assert(t.voice.player.playing and t.next_button.visible and t.opening.again.visible)
   if square==5:t.opening.again.pressed.emit()
  assert(app.academy.xp()==25)
 t.advance()
 assert(t.index==0 and not t.opening.again.visible)
 app._show_home();assert(app.game==original)
 print("BILINGUAL_ELEPHANT_PASS")
 app.queue_free();await process_frame;quit()
