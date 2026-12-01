extends SceneTree
const Main=preload("res://scripts/main.gd")
var failures:=0
func check(ok:bool,label:String):
 if ok:print("PASS ",label)
 else:failures+=1;push_error(label)
func _initialize():call_deferred("run")
func run():
 var app=Main.new();app.intro_enabled=false;root.add_child(app);await process_frame
 check(app.theme_index==1 and app.battlefield.visible,"battlefield default")
 app.startup_intro=true;app._start_intro();await process_frame;app._end_intro()
 check(app.home_active and app.home_menu.visible and not app.game_ui.visible,"startup intro ends at home")
 var saved:String=app.game.fen()
 app.home_menu.show_learn();check(app.home_menu.screen=="learn","learning category menu")
 app.home_menu.open_lessons("basics");check(app.training.available==[0,1,2,3,4,5,6],"basics launches 3D training")
 app._show_home();app.home_menu.open_lessons("tactics");check(app.training.available==[7,8],"tactics launches 3D training")
 app._show_home();app.home_menu.show_openings();check(app.home_menu.screen=="openings","future openings screen")
 app._home_play();check(not app.home_active and app.game_ui.visible and not app.home_menu.visible,"Play enters match")
 check(app.game.fen()==saved,"learning preserves match")
 app._show_home();app._home_settings();check(app.sidebar_tabs.current_tab==1 and not app.home_active,"Settings opens view controls")
 app._show_home();app.home_menu.confirm_new();check(app.game.fen()==saved,"new match waits for confirmation")
 app.queue_free();await create_timer(.2).timeout
 print("HOME_TESTS_COMPLETE failures=",failures);quit(failures)
