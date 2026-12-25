extends SceneTree
const Main=preload("res://scripts/main.gd")
var failures=0
var app
func check(ok:bool,label:String):
 if ok:print("PASS ",label)
 else:failures+=1;push_error(label)
func _initialize():call_deferred("run")
func wait_move():
 var deadline=Time.get_ticks_msec()+30000
 while app.busy and Time.get_ticks_msec()<deadline:await process_frame
 check(not app.busy,"animation completes within 30 seconds")
 if app.busy:app._skip()
func run():
 app=Main.new();app.intro_enabled=false;root.add_child(app);await process_frame
 for role in ["P","R","B","N","Q","K"]:
  app._new_game(true)
  app.game=Main.Rules.new("7k/8/8/8/8/4r3/3"+role+"4/"+("8" if role=="K" else "K7")+" w - - 0 1")
  if role=="R":app.game=Main.Rules.new("7k/8/8/8/8/3r4/3R4/K7 w - - 0 1")
  if role=="N":app.game=Main.Rules.new("7k/8/8/8/4r3/8/3N4/K7 w - - 0 1")
  app._sync_pieces();app.cinematic=false;app.sound.muted=false;app.sound.events.clear()
  var target=19 if role=="R" else (28 if role=="N" else 20)
  var attacker=app.pieces[11];var victim=app.pieces[target]
  var player=app._animation_player(attacker)
  for clip in ["idle","walk","attack","defeat","victory","threat"]:
   var found=false
   for name in player.get_animation_list():
    if str(name).to_lower().ends_with(clip):found=true
   check(found,role+" has "+clip+" clip")
  var camera_position=app.camera.position
  app._make_move(11,target)
  check(app.busy,role+" capture starts")
  await create_timer(.15).timeout
  check(not victim.get_meta("hit_call_played",false),role+" reaction waits for contact")
  check(app.camera.position.is_equal_approx(camera_position),role+" board-view capture keeps camera steady")
  if role in ["B","N"]:
   var deadline=Time.get_ticks_msec()+20000
   while not attacker.has_meta("capture_state") and app.busy and Time.get_ticks_msec()<deadline:await process_frame
   if attacker.has_meta("capture_state"):
    var strike=attacker.get_meta("capture_state")
    while not strike.impact and app.busy and Time.get_ticks_msec()<deadline:await process_frame
    check(strike.impact and strike.contact_error<.025,role+" actual played capture reaches defender with rigid blade")
    if role=="N":
     while app.busy and is_instance_valid(victim) and victim.get_meta("capture_reaction",0.0)<.5 and Time.get_ticks_msec()<deadline:await process_frame
     check(is_instance_valid(victim) and victim.get_meta("capture_reaction",0.0)>=.5,"Knight cut drives defender recoil")
   else:check(false,role+" entered attack state")
  await wait_move()
  check(app.game.history.size()==1 and app.game.board[target]==role,role+" capture commits exactly once")
  check(app.pieces[target].position.is_equal_approx(app._square_pos(target)),role+" settles on destination")
  check(app.sound.events.count("elephant_hurt")==1,role+" impact triggers exactly one defender call")
  if role=="Q":check(app.sound.events.has("bow"),"Queen retains arrow attack in board view")
  app._undo();check(app.game.board[target]=="r",role+" undo restores defender")
  app._make_move(11,target);await create_timer(.2).timeout;app._skip()
  check(not app.busy and app.game.history.size()==1 and app.game.board[target]==role,role+" skip preserves one committed move")
  await create_timer(.25).timeout
  check(app.game.history.size()==1,role+" cancelled animation cannot commit again")
 app.queue_free();await process_frame
 print("ANIMATION_COVERAGE failures=",failures);quit(failures)
