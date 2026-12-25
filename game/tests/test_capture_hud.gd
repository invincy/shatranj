extends SceneTree
var failures:=0
var app
var hud

class QuietRoom:
 func poll():return "null"

func _initialize():call_deferred("run")
func check(ok:bool,title:String):
 if ok:print("PASS ",title)
 else:failures+=1;push_error(title)
func position(fen:String):
 app.game=app.Rules.new(fen)
 app.last_move={};app.notation.clear();app._sync_pieces();app._update_ui()

func run():
 root.size=Vector2i(320,640)
 app=load("res://scripts/main.gd").new();app.intro_enabled=false;root.add_child(app)
 await process_frame;await process_frame
 app._show_home();app._home_play(false);hud=app.mobile_layout
 app._make_move(12,28)
 check(app.busy and hud.status.text=="Pawn   e2 → e4","Quiet move names the moving piece")
 check(hud.bar.visible and not hud.capture_skip.visible,"Normal controls stay available outside captures")
 app._skip()
 check(hud.status.text=="Emerald to move","Next side appears after landing")
 position("7k/8/8/8/8/8/3Q2p1/K7 w - - 0 1")
 app._make_move(11,14);await process_frame
 check(app.busy and hud.status.text=="Queen   d2 × g2","Capture shows origin, destination and attacker")
 check(hud.status.get_theme_color("font_color")==Color("ffbc68"),"The attacker owns the turn indicator")
 check(hud.capture_skip.is_visible_in_tree() and not hud.bar.visible,"One skip action replaces the toolbar")
 # Poll a local stub so a friend turn update cannot hide the attack.
 app.online.bridge=QuietRoom.new();app.online.enabled=true;app.online.connected=true
 app.online.state={"status":"playing"};app.online.room_button.show()
 app.online._process(.2)
 check(hud.status.text=="Queen   d2 × g2" and not hud.status.get_global_rect().intersects(app.online.room_button.get_global_rect()),"Room polling preserves the move without covering Friends")
 app.online.connected=false;app.online._process(.2)
 check(hud.status.text=="Reconnecting…","Connection warnings remain visible")
 app.online.bridge=null;app.online.stop();hud.layout()
 for dimensions in [Vector2i(320,640),Vector2i(844,390)]:
  root.size=dimensions;await process_frame;await process_frame
  var button:Rect2=hud.capture_skip.get_global_rect()
  check(button.size.y>=44 and button.end.y<=dimensions.y and absf(button.get_center().x-dimensions.x*.5)<=1,"Skip fits and stays centered on "+str(dimensions))
 hud.toggle()
 check(not hud.capture_skip.visible and hud.bar.visible and app.ui_side.visible,"Drawer keeps its own controls")
 hud.toggle()
 hud.capture_skip.pressed.emit()
 check(not app.busy and app.game.board[14]=="Q" and app.game.history.size()==1,"Skip completes the capture once")
 check(not hud.capture_skip.visible and hud.bar.visible and hud.status.text.begins_with("Emerald to move"),"Skip restores controls and next side")
 check(app.world.has_node("LandingCorners"),"Golden corners mark the destination after a skip")
 check(app.camera.position.is_equal_approx(app.board_camera),"Skip restores board camera")
 position("7K/8/8/8/8/5P2/3n4/k7 b - - 0 1")
 app._make_move(11,21)
 check(app.game.outcome()=="insufficient" and hud.status.text=="Knight   d2 × f3","The pending draw stays hidden during capture")
 check(hud.status.get_theme_color("font_color")==hud.Hud.JADE,"Emerald owns its capture")
 var deadline:=Time.get_ticks_msec()+12000
 while app.busy and Time.get_ticks_msec()<deadline:await process_frame
 check(not app.busy and hud.status.text=="Draw · Insufficient material" and hud.bar.visible and not hud.capture_skip.visible,"Natural finish restores controls and explains the draw")
 app.queue_free();await process_frame;await process_frame
 print("CAPTURE_HUD failures=",failures);quit(failures)
