extends SceneTree
const Main=preload("res://scripts/main.gd")
var failures:=0
func check(ok: bool,label: String):
	if ok: print("PASS ",label)
	else: failures+=1; push_error(label)
func _initialize(): call_deferred("run")
func run():
	var app=Main.new(); app.intro_enabled=false; root.add_child(app); await process_frame
	var board=app.game.board.duplicate()
	app._change_theme(1)
	check(app.battlefield.visible and not app.court.visible,"battlefield replaces palace")
	app._change_theme(0)
	check(app.court.visible and not app.battlefield.visible,"palace remains available")
	check(app.game.board==board and app.game.history.is_empty(),"theme switching preserves match")
	app._select(1); app._focus_selected()
	check(app.view_distance<5 and app.board_look.x<0,"close camera focuses selected piece")
	app._set_view(0,32,1)
	check(is_equal_approx(app.view_distance,2.8),"close zoom safely clamped")
	app._view_preset("front")
	check(app.board_look.is_equal_approx(Vector3(0,.65,0)),"full board preset restores center")
	app._knight_study(); app._change_theme(1); app._set_view(0,43,17.5); await process_frame
	check(not app.busy and app.game.history.size()==1 and app.pieces.has(18),"theme and camera changes during move keep one legal move")
	app._undo(); await process_frame
	check(app.game.history.is_empty() and app.pieces.has(1),"undo still restores knight")
	app.queue_free(); await process_frame; await process_frame
	print("THEME_TESTS_COMPLETE failures=",failures); quit(failures)
