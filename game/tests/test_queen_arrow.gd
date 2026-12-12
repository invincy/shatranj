extends SceneTree
func _initialize():call_deferred("run")
func run():
 var app=load("res://scripts/main.gd").new();app.intro_enabled=false;root.add_child(app);await process_frame
 for role in ["Q","q"]:
  var piece=app._piece(role,27);var arrow=piece.get_node("QueenArrow")
  assert(not arrow.visible)
  var target=piece.position+Vector3(3,1,-2);piece.set_meta("arrow_target",target)
  app._animate(piece,"attack");await process_frame
  arrow.align_arrow()
  assert(arrow.visible)
  assert(arrow.nock_position.distance_to(app._bow_release_point(piece))<.001)
  var expected=target-arrow.nock_position;expected.y=0.0
  assert(arrow.global_basis.y.dot(expected.normalized())>.999)
  for old in piece.find_children("RoyalHeldArrow*","MeshInstance3D",true,false):assert(not old.visible)
  app._held_arrow(piece,false);assert(not arrow.visible)
  app._freeze_piece(piece);assert(not arrow.visible)
  piece.queue_free()
 app.queue_free();await process_frame
 print("PASS both queens: attached aimed arrow, matching release point, old prop hidden, idle cleanup")
 quit()
