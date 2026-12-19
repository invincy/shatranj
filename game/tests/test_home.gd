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
 for section in [["Basics", [0,1,2,3,4,5]], ["Know your army", [16,17]], ["Intermediate", [6,7,8,9]], ["Stop Losing Pieces", [10,11,12,13,14,15]]]:
  var group=app.home_menu.academy_groups[section[0]]
  check(group.get_child_count()==section[1].size(),"Academy count for "+section[0])
  group.get_child(0).pressed.emit()
  check(app.training.available==section[1],"Picker matches "+section[0])
  check(app.training.index==section[1][0],"Correct first lesson for "+section[0])
  app._show_academy()
 app._home_play();check(not app.home_active and app.game_ui.visible and not app.home_menu.visible,"Play enters match")
 check(app.game.fen()==saved,"learning preserves match")
 app._show_home();app._home_settings();check(app.sidebar_tabs.current_tab==1 and not app.home_active,"Settings opens view controls")
 app._show_home();app.home_menu.confirm_new();check(app.game.fen()==saved,"new match waits for confirmation")
 app.queue_free();await create_timer(.2).timeout
 print("HOME_TESTS_COMPLETE failures=",failures);quit(failures)
