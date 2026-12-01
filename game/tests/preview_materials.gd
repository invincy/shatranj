extends SceneTree
const Main=preload("res://scripts/main.gd")
var app

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	app=Main.new(); app.intro_enabled=false; root.add_child(app)
	await process_frame
	app.game=app.Rules.new("7k/8/8/8/8/8/3P1p2/K7 w - - 0 1")
	app._sync_pieces(); app._update_ui()
	app.pieces[11].rotation.y=-.2; app.pieces[13].rotation.y=.2
	app.camera.position=Vector3(.5,2.3,6.1)
	app.camera.look_at(Vector3(.5,.8,2.5)); app._update_court_visibility()
	app.sub_label.text="Cloth and armour study · Saffron and Indigo infantry"
	await create_timer(2.0).timeout
	root.get_texture().get_image().save_png("user://living-infantry.png")
	print("LIVING_INFANTRY_PREVIEW_COMPLETE")
	quit()
