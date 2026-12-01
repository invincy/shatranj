extends SceneTree
var app
var captured:Dictionary={}
var dust_peak:=0
func _initialize():call_deferred("run")
func _process(_delta):
 if not is_instance_valid(app):return false
 dust_peak=maxi(dust_peak,get_nodes_in_group("dust_bursts").size())
 return false
func run():
 app=load("res://scripts/main.gd").new();app.intro_enabled=false;root.add_child(app);await process_frame
 app.cinematic=true;app._new_game(true);app.game_ui.hide();app.home_active=false
 app.board_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 app.board_container.size=root.size;app._set_view(0,40,11)
 await create_timer(.8).timeout
 var attacker=app.pieces[11]
 app._make_move(11,14)
 while app.busy:
  var phase=str(attacker.get_meta("capture_phase",attacker.get_meta("motion_phase","start"))) if is_instance_valid(attacker) else "done"
  if phase in ["walk","hold","release"] and not captured.has(phase):
   captured[phase]=true
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_png("res://../builds/elephant-review-v1/"+phase+".png")
  await process_frame
 assert(app.game.board[14]=="R" and app.game.history.size()==1)
 print("ELEPHANT_PREVIEW dust_peak=",dust_peak," phases=",captured.keys())
 await create_timer(1.0).timeout
 app.queue_free();await process_frame
 quit()
