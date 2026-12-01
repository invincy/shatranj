extends SceneTree
const Main=preload("res://scripts/main.gd")
const Rules=preload("res://scripts/chess_rules.gd")
var failures:=0
func check(ok:bool,label:String):
 if ok:print("PASS ",label)
 else:failures+=1;push_error(label)
func _initialize():call_deferred("run")
func setup(app,attacker:String,cinematic:bool):
 app._new_game();app.game=Rules.new("7k/8/8/8/3r4/8/3"+attacker+"4/K7 w - - 0 1");app._sync_pieces();app._update_ui();app.cinematic=cinematic;app.sound.muted=false;app.sound.volume=.2;app.sound.events.clear()
func run():
 var app=Main.new();app.intro_enabled=false;root.add_child(app);await process_frame
 setup(app,"Q",true);var victim=app.pieces[27];app._make_move(11,27)
 await create_timer(.25).timeout
 check(not app.sound.events.has("elephant_hurt"),"defender is silent before arrow contact")
 for i in range(500):
  if app.sound.events.has("elephant_hurt"):break
  await create_timer(.02).timeout
 check(app.sound.events.has("bow") and app.sound.events.count("elephant_hurt")==1,"queen arrow triggers one elephant reaction call")
 check(app.sound.events.find("bow")<app.sound.events.find("elephant_hurt"),"reaction follows bow release")
 check(app._capture_target(victim).y>victim.position.y+1,"arrow targets elephant body height")
 app._skip();check(not app.sound.reaction_voice.playing and not app.sound.call_voice.playing,"skip stops both animal voices")
 check(app.game.history.size()==1,"skip keeps exactly one capture");app._undo();check(app.game.board[27]=="r","undo restores captured elephant")
 setup(app,"R",true);app._make_move(11,27)
 for i in range(500):
  if app.sound.events.has("elephant_hurt"):break
  await create_timer(.02).timeout
 check(app.sound.events.has("elephant_attack") and app.sound.events.count("elephant_hurt")==1,"elephant shove has attack and defender calls")
 check(app.sound.call_voice!=app.sound.reaction_voice,"attack and reaction use separate playback channels")
 app._skip()
 setup(app,"Q",false);app._make_move(11,27);await create_timer(.15).timeout
 check(not app.sound.events.has("elephant_hurt"),"fast capture does not react before contact")
 for i in range(500):
  if app.sound.events.has("elephant_hurt"):break
  await create_timer(.02).timeout
 check(app.sound.events.count("elephant_hurt")==1,"fast capture also has one reaction")
 app._new_game();app.sound.events.clear();app.sound.muted=true;app.sound.animal("r","hurt")
 check(app.sound.events.is_empty(),"mute suppresses animal reactions")
 app.sound.muted=false;app.sound.volume=0;app.sound.animal("r","attack")
 check(app.sound.events.is_empty(),"zero effects volume suppresses charge calls")
 app.queue_free();await create_timer(.2).timeout
 print("ANIMAL_REACTION_TESTS_COMPLETE failures=",failures);quit(failures)
