extends SceneTree
const Repair=preload("court_rig_repair.gd")
func _initialize():call_deferred("run")

func test_capture(app,fen:String,from:int,to:int,piece:String,cinematic:bool)->void:
	app.game=load("res://scripts/chess_rules.gd").new(fen)
	app._sync_pieces()
	app._update_ui()
	var started=Time.get_ticks_usec()
	for node in app.pieces.values():
		var role: String=str(node.get_meta("piece","")).to_lower()
		if role in ["r","p"]:Repair.apply(node,"haathi" if role=="r" else "pyada")
	print("Repair sweep (incl. mesh cache): ",(Time.get_ticks_usec()-started)/1000.0," ms")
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
	print("PASS archived legal ",piece," capture, cinema=",cinematic,", board and camera restored")

func run():
	var app=load("res://main.tscn").instantiate()
	get_root().add_child(app)
	await process_frame
	app._home_play(false)
	await test_capture(app,"4k3/8/8/3p4/4P3/8/8/4K3 w - - 0 1",28,35,"P",true)
	await test_capture(app,"4k3/8/8/3p4/4P3/8/8/4K3 w - - 0 1",28,35,"P",false)
	await test_capture(app,"4k3/8/8/8/8/8/3R2p1/4K3 w - - 0 1",11,14,"R",true)
	app.queue_free()
	await process_frame
	Repair.cache.clear()
	quit()
