extends SceneTree
func _initialize():call_deferred("run")
func run():
 var app=load("res://scripts/main.gd").new()
 app.academy.path="user://army-release-test.cfg"
 app.intro_enabled=false
 root.add_child(app)
 await process_frame
 app.academy.completed.clear()
 var original=app.game
 app._show_academy()
 app.home_menu.open_lesson(16)
 var t=app.training
 await process_frame
 t.tap(4)
 assert(t.study.step==0 and not t.complete)
 for sq in [8,1,2,0,3,4,7]:t.tap(sq)
 assert(t.complete and app.academy.completed.has(16))
 t.advance()
 assert(t.index==17)
 for sq in [6,26,27]:t.tap(sq)
 assert(t.complete and app.academy.completed.has(17))
 t.advance()
 assert(app.game==original and app.home_menu.screen=="learn")
 print("PASS both army lessons and match restoration")
 quit()
