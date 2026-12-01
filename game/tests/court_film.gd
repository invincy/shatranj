extends SceneTree
const Main=preload("res://scripts/main.gd")
var app
var frames=0
var dirname="E:/Codex/2026-12-01/new-chat-3/work/court-frames/"
func _initialize():
	call_deferred("run")
func snap():
	await RenderingServer.frame_post_draw
	var img=app.viewport.get_texture().get_image()
	if frames==0: print("PREVIEW_NATIVE ",img.get_size())
	img.save_jpg(dirname+"frame%04d.jpg"%frames,.96)
	frames+=1
func run():
	root.size=Vector2i(1280,720)
	app=Main.new()
	app.intro_enabled=false
	root.add_child(app)
	await process_frame
	app._new_game(true)
	app.game=Main.Rules.new()
	app._sync_pieces()
	app.cinematic=false
	app.game_ui.hide()
	app.home_active=false
	app.board_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	app.board_container.size=root.size
	app.viewport.size=Vector2i(1280,720)
	app._set_view(0,48,11.8)
	for i in range(8):await snap()
	for role in ["N","B"]:
		app._new_game(true)
		var target=28 if role=="N" else 20
		app.game=Main.Rules.new("7k/8/8/8/4p3/8/3N4/K7 w - - 0 1" if role=="N" else "7k/8/8/8/8/4p3/3B4/K7 w - - 0 1")
		app._sync_pieces()
		app.home_active=false
		app.game_ui.hide()
		app.cinematic=false
		app.board_look=(app._square_pos(11)+app._square_pos(target))*.5+Vector3.UP*.79
		app._set_view(115 if role=="N" else 90,21,5.4)
		for i in range(6):await snap()
		app._make_move(11,target)
		var limit=frames+210
		while app.busy and frames<limit:await snap()
		for i in range(7):await snap()
		print("FILM_MOVE ",role," ",app.game.board[target])
	print("COURT_FILM ",frames)
	quit()
