extends SceneTree
func _initialize():call_deferred("run")
func run():
 var app=load("res://scripts/main.gd").new()
 app.intro_enabled=false
 app.academy.path="user://test-army-study.cfg"
 root.add_child(app)
 await process_frame
 var original=app.game
 app.academy.completed.clear()
 app.academy.completed[12]=true
 for i in range(6):app.academy.completed[i]=true
 assert(app.academy.next_lesson()==10)
 app._begin_training("tactics",10)
 var t=app.training
 assert(app.game.board.count("P")==8 and app.game.board.count("p")==8)
 for square in [8,1,2,7,3,4]:t.tap(square)
 t.tap(1)
 assert(not t.complete)
 t.tap(0)
 assert(t.complete and app.academy.next_lesson()==9)
 t.advance()
 assert(t.index==9 and t.phase=="demo")
 t.load_lesson(11)
 t.tap(6);t.tap(2)
 assert(t.study.step==1)
 t.tap(26);t.tap(27)
 assert(t.complete and app.academy.completed.has(11))
 app._show_home()
 assert(app.game==original)
 print("ARMY_AND_STAGES_PASS")
 app.queue_free()
 await process_frame
 quit()
