extends SceneTree
const Main=preload("res://scripts/main.gd")
const Lessons=preload("res://scripts/chess_lessons.gd")
var failures:=0
func check(ok:bool,label:String):
 if ok:print("PASS ",label)
 else:failures+=1;push_error(label)
func _initialize():call_deferred("run")
func run():
 var app=Main.new();app.intro_enabled=false;root.add_child(app);await process_frame
 var saved:String=app.game.fen()
 var lesson=Lessons.new();root.add_child(lesson);await process_frame
 for i in range(6):
  lesson.load_lesson(i);var from_square:int=Lessons.LESSONS[i].from
  lesson.tap(from_square)
  var moves=lesson.rules.legal_moves(from_square)
  check(not moves.is_empty(),"basic lesson has legal destinations "+str(i))
  lesson.tap(moves[0].to);check(lesson.complete,"basic exercise accepts legal move "+str(i))
 lesson.load_lesson(5);lesson.tap(27);lesson.tap(28)
 check(not lesson.complete and lesson.rules.history.is_empty(),"king cannot step onto attacked e4")
 for destination in [6,2]:
  lesson.load_lesson(6);lesson.tap(4);lesson.tap(destination)
  check(lesson.complete and lesson.rules.board[5 if destination==6 else 3]=="R","castling moves the rook too")
 lesson.load_lesson(7);lesson.tap(12);lesson.tap(11)
 check(not lesson.complete and lesson.rules.board[12]=="R","absolute pin prevents sideways move")
 lesson.tap(60);check(lesson.complete and lesson.rules.board[60]=="R","pinned rook can capture the pinning piece")
 lesson.load_lesson(8);lesson.tap(18);lesson.tap(35)
 check(lesson.complete and lesson.rules.in_check("b") and lesson.rules._attacks_from(35,45),"fork checks king and attacks rook")
 lesson.load_lesson(0);check(not lesson.complete and lesson.rules.history.is_empty(),"reset restores exercise")
 check(app.game.fen()==saved and app.game.history.is_empty(),"lessons never alter the active match")
 check(not app.sidebar_tabs.is_tab_hidden(3),"Learn is available in Player mode")
 app._new_game();lesson.queue_free();app.queue_free();await create_timer(.2).timeout
 print("LESSON_TESTS_COMPLETE failures=",failures);quit(failures)
