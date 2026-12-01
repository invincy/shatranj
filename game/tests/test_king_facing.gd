extends SceneTree
func _initialize():call_deferred("run")
func verify(app):
 for square in app.pieces:
  var piece=app.pieces[square]
  var expected=app._opponent_king_yaw(str(piece.get_meta("piece")),square)
  assert(absf(wrapf(piece.rotation.y-expected,-PI,PI))<.001)
func run():
 var app=load("res://scripts/main.gd").new();app.intro_enabled=false;root.add_child(app);await process_frame
 verify(app);app.cinematic=false
 for entry in [["4k3/8/8/8/8/8/4P3/4K3 w - - 0 1",12,28],["4k3/8/8/8/3p4/8/4P3/4K3 w - - 0 1",12,20],["4k3/8/8/8/3p4/2P5/8/4K3 w - - 0 1",18,27],["4k3/8/8/8/8/8/8/4K2R w K - 0 1",4,6],["4k3/8/8/8/8/8/8/4K3 w - - 0 1",4,5]]:
  app.game=app.Rules.new(entry[0]);app.last_move={};app._sync_pieces();app._make_move(entry[1],entry[2])
  while app.busy:await process_frame
  verify(app);app._undo();verify(app)
 app._new_game();app._make_move(12,28);await create_timer(.15).timeout;app._skip();verify(app)
 app.queue_free();await process_frame
 print("PASS initial facing, moves, capture, castling, king relocation, undo and skip")
 quit()
