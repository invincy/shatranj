extends SceneTree
func _initialize():call_deferred("run")
func run():
 var app=load("res://scripts/main.gd").new();app.intro_enabled=false;root.add_child(app);await process_frame
 app.computer.set_process(false)
 var o=app.online
 o.begin({"side":"w","status":"playing","moves":[],"friendOnline":true})
 assert(o.enabled and not o.blocked())
 app._make_move(12,28);assert(app.game.history.is_empty())
 o.accept({"side":"w","status":"playing","moves":["e2e4"]});assert(app.game.history.size()==1 and app.busy)
 o.accept({"side":"w","status":"playing","moves":["e2e4","e7e5"]});assert(not o.queued.is_empty())
 app._skip();o.accept(o.queued);app._skip();assert(app.game.history.size()==2)
 o.accept({"side":"w","status":"playing","moves":["e2e4","e7e5"]});assert(app.game.history.size()==2)
 app._undo();app._new_game();assert(app.game.history.size()==2)
 o.begin({"side":"b","status":"playing","moves":["e2e4","e7e5","g1f3"]})
 assert(app.flipped and app.game.history.size()==3 and not o.blocked())
 o.accept({"side":"b","status":"white_wins","moves":["e2e4","e7e5","g1f3"]});assert(app.ended and o.blocked())
 app._show_home();assert(not o.enabled)
 app.queue_free();await process_frame
 print("PASS online confirmation, queued moves, replay, reconnect, black seat, local controls, terminal state, home exit")
 quit()
