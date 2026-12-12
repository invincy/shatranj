extends SceneTree
var failures:=0
func _initialize():call_deferred("run")
func check(ok:bool,message:String):
 if not ok:failures+=1;push_error(message)
func run():
 var app=load("res://scripts/main.gd").new();app.intro_enabled=false;root.add_child(app);await process_frame
 for role in ["P","p","Q","q","K","k","B","b","R","r","N","n"]:
  var piece=app._piece(role,27);var originals=[]
  for mesh in piece.find_children("*","MeshInstance3D",true,false):
   if mesh.skin and mesh.visible:originals.append([mesh,mesh.material_overlay])
  var transform=piece.transform;var fen=app.game.fen()
  app._victim_hit(piece);app._victim_hit(piece)
  var effect=piece.get_node_or_null("HitResponse")
  check(is_instance_valid(effect),role+" gets one enemy contact response")
  check(effect.overlays.size()==originals.size(),role+" flashes the figure, not the plinth")
  check(piece.find_children("HitResponse","",false,false).size()==1,role+" repeated hit cannot stack flashes")
  for item in originals:check(item[0].material_overlay==effect.material,role+" contact glint attached")
  check(piece.transform==transform and app.game.fen()==fen,role+" effect does not move pieces or change chess state")
  effect._process(.25);await process_frame
  for item in originals:check(item[0].material_overlay==item[1],role+" restores original materials after glint")
  piece.remove_meta("hit_call_played");app._victim_hit(piece);app._clear_effects();await process_frame
  for item in originals:check(item[0].material_overlay==item[1],role+" skip/undo clears the effect")
  piece.queue_free();await process_frame
 app.queue_free();await process_frame
 print("HIT_RESPONSE failures=",failures);quit(failures)
