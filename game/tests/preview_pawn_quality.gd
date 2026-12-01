extends SceneTree
func _initialize():call_deferred("run")
func snap(name:String):
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("user://pawn-quality-"+name+".png")
func run():
 var app=load("res://scripts/main.gd").new();app.intro_enabled=false;root.add_child(app);await process_frame
 root.size=Vector2i(900,900);app._show_home();app._home_play(false);app.game_ui.hide();app.board_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 app._pyada_study();var pawn=app.pieces[11]
 app.board_look=pawn.position+Vector3(0,.85,0);app._set_view(-16,8,2.8);await create_timer(.2).timeout;await snap("close")
 pawn.rotation.y=0;await snap("front");pawn.rotation.y=PI
 var player=app._animation_player(pawn)
 for clip in player.get_animation_list():
  if str(clip).ends_with("attack"):
   player.play(clip,0);player.pause();player.seek(.44,true);break
 await snap("thrust")
 app._show_home();root.size=Vector2i(414,896);await process_frame;app._begin_training("basics",0)
 app.training.lesson_serial+=1;app.training.stop_camera();app.training.voice.stop();app.training.phase="practice"
 await create_timer(.3).timeout;await snap("phone")
 app._show_home();app._home_play(false);app._new_game();await create_timer(.2).timeout;await snap("board")
 app.queue_free();await process_frame;quit()
