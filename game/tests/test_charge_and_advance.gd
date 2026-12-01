extends SceneTree
const Main=preload("res://scripts/main.gd")
const Elephant=preload("res://scripts/haathi_motion.gd")
const Royal=preload("res://scripts/royal_motion.gd")
var failures=0
func check(ok:bool,label:String):
 if ok:print("PASS ",label)
 else:failures+=1;push_error(label)
func _initialize():call_deferred("run")
func run():
 var previous=0.0
 for i in range(101):
  var p=Elephant.charge_progress(i/100.0)
  check(p>=previous-.00001 and p<=1.00001,"charge monotonic "+str(i));previous=p
 check(is_equal_approx(previous,1.0),"charge ends exactly at target")
 check(Elephant.charge_progress(.01)<.001 and 1-Elephant.charge_progress(.99)<.001,"charge accelerates and brakes to near-zero endpoint speed")
 var app=Main.new();app.intro_enabled=false;root.add_child(app);await process_frame
 app._new_game(true);app.game=Main.Rules.new("7k/8/8/8/8/8/3Q4/K7 w - - 0 1");app._sync_pieces()
 var queen=app.pieces[11];var target=app._square_pos(43)
 var normal=app._travel_time(queen,target,.4);queen.set_meta("post_shot_advance",true)
 var brisk=app._travel_time(queen,target,.4)
 check(brisk<normal*.60,"queen post-shot advance is substantially faster than ceremonial walk")
 var state=Royal.travel_state(queen,target,brisk)
 for i in range(201):Royal.travel_frame(state.duration*i/200.0,queen,state)
 check(queen.position.is_equal_approx(target),"brisk royal stride settles exactly")
 print("BRISK_REACH_EXCESS ",state.max_reach_excess)
 check(state.max_reach_excess<.0005,"brisk stride remains within leg IK reach tolerance")
 app._new_game(true);app.game=Main.Rules.new("7k/8/8/8/8/8/3R4/K7 w - - 0 1");app._sync_pieces()
 var elephant=app.pieces[11];target=app._square_pos(59)
 check(app._travel_time(elephant,target,.4)<4.0,"long elephant charge has purposeful travel speed")
 var travel=Elephant.travel_state(elephant,target,app._travel_time(elephant,target,.4))
 for i in range(201):Elephant.travel_frame(travel.duration*i/200.0,elephant,travel)
 check(elephant.position.is_equal_approx(target) and elephant.get_meta("motion_phase")=="standing","charge brakes into grounded final stance")
 app.queue_free();await process_frame;print("CHARGE_ADVANCE failures=",failures);quit(failures)
