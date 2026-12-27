extends SceneTree
const Main=preload("res://scripts/main.gd")
var failures:=0
func check(ok:bool,label:String):
 if ok:print("PASS ",label)
 else:failures+=1;push_error(label)
func _initialize():call_deferred("run")
func run():
 var app=Main.new();app.intro_enabled=false
 app.academy.path="user://home-academy-%d.cfg"%Time.get_ticks_usec()
 root.add_child(app);await process_frame
 check(app.theme_index==1 and app.battlefield.visible,"battlefield default")
 app.startup_intro=true;app._start_intro();await process_frame;app._end_intro()
 check(app.home_active and app.home_menu.visible and not app.game_ui.visible,"startup intro ends at home")
 var saved:String=app.game.fen()
 app.home_menu.show_learn();check(app.home_menu.screen=="learn","learning category menu")
 check(app.academy.next_lesson()==18 and app.academy.lesson_count()==19,"New learners start with board setup")
 var choices=app.home_menu.content.get_node("Narration/Choices")
 check(choices.get_node("hi").button_pressed,"Hindi narration selected by default")
 choices.get_node("gu").button_pressed=true
 choices.get_node("gu").pressed.emit()
 app.academy.load_progress()
 check(app.academy.language=="gu" and app.academy.completed.is_empty(),"Choosing Gujarati saves without awarding progress")
 app.home_menu.action_buttons[0].pressed.emit()
 check(app.training.index==18,"Start learning enters board setup")
 app._show_academy()
 check(app.home_menu.content.get_node("Narration/Choices/gu").button_pressed,"Academy keeps the selected language")
 for section in [["Know your army", [18,16,17]], ["Basics", [0,1,2,3,4,5]], ["Intermediate", [6,7,8,9]], ["Stop Losing Pieces", [10,11,12,13,14,15]]]:
  var group=app.home_menu.academy_groups[section[0]]
  check(group.get_child_count()==section[1].size(),"Academy count for "+section[0])
  group.get_child(0).pressed.emit()
  check(app.training.available==section[1],"Picker matches "+section[0])
  check(app.training.index==section[1][0],"Correct first lesson for "+section[0])
  app._show_academy()
 for index in [18,16,17,0]:
  check(app.academy.next_lesson()==index,"Guided lesson order "+str(index))
  app.academy.finish(index)
 app.academy.load_progress()
 check(app.academy.language=="gu" and app.academy.xp()==100,"Lesson completion retains the language")
 for count in [10,18]:
  var legacy=ConfigFile.new()
  legacy.set_value("academy","completed",range(count))
  legacy.save(app.academy.path)
  app.academy.load_progress()
  check(app.academy.language=="hi" and app.academy.next_lesson()==18,"Older saves offer new board setup first")
  app.academy.set_language("gu")
  app.academy.load_progress()
  check(app.academy.count(range(count))==count and app.academy.language=="gu","Language changes keep all old completions")
  app.academy.finish(18);app.academy.finish(18)
  check(app.academy.xp()==25*(count+1),"Replaying setup never duplicates XP")
  if count==10:check(app.academy.next_lesson()==16,"Older profiles resume at Meet your army")
 DirAccess.remove_absolute(app.academy.path)
 app._home_play();check(not app.home_active and app.game_ui.visible and not app.home_menu.visible,"Play enters match")
 check(app.game.fen()==saved,"learning preserves match")
 app._show_home();app._home_settings();check(app.sidebar_tabs.current_tab==1 and not app.home_active,"Settings opens view controls")
 app._show_home();app.home_menu.confirm_new();check(app.game.fen()==saved,"new match waits for confirmation")
 app.queue_free();await create_timer(.2).timeout
 print("HOME_TESTS_COMPLETE failures=",failures);quit(failures)
