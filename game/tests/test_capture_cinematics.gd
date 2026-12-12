extends SceneTree
const Repair=preload("res://scripts/court_rig_repair.gd")
func _initialize():call_deferred("run")

func test_capture(app,fen:String,from:int,to:int,piece:String,cinematic:bool)->void:
	app.game=load("res://scripts/chess_rules.gd").new(fen)
	app._sync_pieces()
	app._update_ui()
	app.cinematic=cinematic
	var start=Time.get_ticks_msec()
	var camera_moved:=false
	app._make_move(from,to)
	while app.busy and Time.get_ticks_msec()-start<20000:
		await process_frame
		camera_moved=camera_moved or not app.camera.position.is_equal_approx(app.board_camera)
	assert(not app.busy)
	assert(app.game.board[to]==piece and app.game.board[from]=="")
	assert(app.camera.position.is_equal_approx(app.board_camera))
	assert(camera_moved==cinematic,"camera toggle")
	print("PASS integrated legal ",piece," capture, cinema=",cinematic,", board and camera restored")

func run():
	var app=load("res://main.tscn").instantiate()
	get_root().add_child(app)
	await process_frame
	app._home_play(false)
	await test_capture(app,"4k3/8/8/3p4/4P3/8/8/4K3 w - - 0 1",28,35,"P",true)
	await test_capture(app,"4k3/8/8/3p4/4P3/8/8/4K3 w - - 0 1",28,35,"P",false)
	await test_capture(app,"4k3/8/8/8/8/8/3R2p1/4K3 w - - 0 1",11,14,"R",true)
	await test_capture(app,"4k3/8/8/8/8/8/3Q2p1/4K3 w - - 0 1",11,14,"Q",true)
	await test_capture(app,"4k3/3q2P1/8/8/8/8/8/4K3 b - - 0 1",51,54,"q",false)
	await test_capture(app,"4k3/8/8/8/3p4/1N6/8/4K3 w - - 0 1",17,27,"N",true)
	await test_capture(app,"4k3/8/8/8/3p4/2B5/8/4K3 w - - 0 1",18,27,"B",true)
	await test_capture(app,"4k3/8/8/8/8/8/3p4/4K3 w - - 0 1",4,11,"K",true)
	await test_capture(app,"4k3/8/8/3pP3/8/8/8/4K3 w - d6 0 2",36,43,"P",true)
	app.game=app.Rules.new()
	app._sync_pieces();app._update_ui()
	app._set_view(24,57,13.5)
	var before=app.camera.transform
	app._make_move(12,28)
	while app.busy:
		assert(app.camera.transform.is_equal_approx(before) and not app.capture_shot_active and not app.skip_button.visible)
		await process_frame
	app.game=app.Rules.new("4k3/8/8/3p4/4P3/8/8/4K3 w - - 0 1")
	app._sync_pieces();app._update_ui()
	app._make_move(28,35)
	await create_timer(.25).timeout
	app._skip()
	assert(not app.busy and not app.capture_shot_active and app.obscuring_pieces.is_empty())
	assert(app.camera.transform.is_equal_approx(before) and app.game.board[35]=="P")
	print("PASS quiet move, skip and custom board view")
	app.queue_free()
	await process_frame
	Repair.cache.clear()
	quit()
