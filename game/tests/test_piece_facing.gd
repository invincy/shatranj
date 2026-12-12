extends SceneTree
const Facing=preload("res://scripts/piece_facing.gd")
var failures:=0
func _initialize():call_deferred("run")
func check(ok:bool,message:String):
 if not ok:failures+=1;push_error(message)
func run():
 for role in ["P","p","R","r","B","b","N","n","Q","q","K","k"]:
  for square in range(64):
   for king in range(64):
    var yaw=Facing.yaw(role,square,king);var actual=Vector2(sin(yaw),cos(yaw));var best=-INF;var allowed=false
    var toward=Vector2(king%8-square%8,square/8-king/8).normalized()
    for option in Facing.directions(role):
     var d:Vector2=option.normalized();allowed=allowed or actual.distance_to(d)<.001;best=maxf(best,d.dot(toward))
    check(allowed,role+" facing obeys its movement pattern")
    if king!=square:check(actual.dot(toward)>=best-.001,role+" chooses the closest permitted heading toward the king")
 var rook=Facing.yaw("R",0,63);check(absf(sin(rook)*cos(rook))<.001,"corner-to-corner rook never faces diagonally")
 check(absf(wrapf(Facing.yaw("P",48,4)-PI,-PI,PI))<.001,"white pawn cannot turn backward toward the king")
 check(absf(Facing.yaw("p",15,60))<.001,"black pawn keeps its forward direction")
 var app=load("res://scripts/main.gd").new();app.intro_enabled=false;root.add_child(app);await process_frame
 for entry in [["4k3/8/8/8/8/8/4P3/4K3 w - - 0 1",12,28],["4k3/8/8/8/8/8/8/4K2R w K - 0 1",4,6]]:
  app.game=app.Rules.new(entry[0]);app._sync_pieces();app._make_move(entry[1],entry[2]);await create_timer(.15).timeout;app._skip()
  for s in app.pieces:
   var node=app.pieces[s];var role=str(node.get_meta("piece"));var king=app.game.board.find("k" if app.Rules.side(role)=="w" else "K")
   check(absf(wrapf(node.rotation.y-Facing.yaw(role,s,king),-PI,PI))<.001,"move/skip/castling use movement-constrained facing")
 app.queue_free();await process_frame
 print("PIECE_FACING failures=",failures);quit(failures)
