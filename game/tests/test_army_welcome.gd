extends SceneTree
func _initialize():call_deferred("run")
func run():
 var app=load("res://scripts/main.gd").new()
 app.language_path="user://test-welcome-%d.cfg"%Time.get_ticks_usec()
 app.academy.path="user://test-welcome-progress.cfg"
 app.intro_enabled=false
 root.add_child(app);await process_frame
 app._show_home()
 var menu=app.home_menu
 assert(menu.screen=="language")
 for code in ["gu","hi"]:
  menu.select_language(code)
  assert(menu.screen=="home" and app.lesson_language==code)
  var stored=ConfigFile.new()
  assert(stored.load(app.language_path)==OK and stored.get_value("game","language")==code)
  app._begin_training("basics",12)
  var t=app.training
  assert(t.voice.player.playing and t.phase=="army_intro")
  assert(t.voice.player.stream.resource_path.contains("gujarati" if code=="gu" else "hindi"))
  for square in [0,4,7]:t.tap(square)
  assert(not t.complete and app.game.history.is_empty())
  t.voice.stop()
  t.lesson_elapsed=40;t.opening.update(t)
  t.tap(4);assert(not t.complete)
  t.tap(60);assert(t.complete and app.game.history.is_empty())
  app._show_home();assert(menu.screen=="home")
  app._begin_training("basics",9)
  assert(app.training.story.language==code and app.training.voice.player.playing)
  app._show_home()
 app.queue_free();await process_frame
 print("ARMY_WELCOME_PASS");quit()
