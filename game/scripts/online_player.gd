extends Node
var app
var bridge
var enabled:=false
var applying:=false
var pending:=false
var connected:=false
var human_side:="w"
var state:Dictionary={}
var queued:Dictionary={}
var applied:=0
var elapsed:=0.0
var checked_invite:=false
var room_button:Button
var notice:=""
func _ready():
 if OS.has_feature("web"):bridge=JavaScriptBridge.get_interface("shatranjOnline")
 room_button=app._button("Friends",open_lobby);room_button.custom_minimum_size=Vector2(82,40);room_button.visible=false;app.game_ui.add_child(room_button)
func open_lobby():
 if bridge:bridge.open()
 else:app.hint_label.text="Private rooms are available in the browser game."
func stop():
 enabled=false;pending=false;connected=false;queued={};state={};notice=""
 if bridge:bridge.stop()
 if room_button:room_button.hide()
 if app.mode_selector:app.mode_selector.disabled=false
 if app.match_badge:app.match_badge.text="CHESS"
func blocked()->bool:
 return enabled and (pending or not connected or state.get("status","")!="playing" or app.game.turn!=human_side)
func submit(a:int,b:int,promotion:String):
 if blocked():return
 var suffix=""
 for move in app.game.legal_moves(a):
  if move.to==b and move.has("promotion"):suffix=promotion
 if bridge and bridge.submit(app.Rules.square_name(a)+app.Rules.square_name(b)+suffix,applied):
  pending=true;notice="Sending move…"
 else:notice="Synchronizing… tap your destination again."
func command(action:String):
 if bridge and enabled and not pending and not app.busy:
  if bridge.command(action):pending=true
func begin(snapshot:Dictionary):
 if app.busy:app._skip()
 if is_instance_valid(app.training):app.training.leave()
 app.computer.cancel();app.computer.enabled=false
 enabled=true;connected=true;pending=false;human_side=snapshot.side;state=snapshot;applied=0
 app.flipped=human_side=="b";app.game=app.Rules.new();app.last_move={};app.notation.clear();app.facing_by_square.clear();app.selected=-1;app.ended=false
 if not is_instance_valid(app.home_menu):
  enabled=false;app._show_home();enabled=true
 app._sync_pieces();app._home_play(false);app.mode_selector.disabled=true;room_button.show()
 accept(snapshot,true)
func accept(snapshot:Dictionary,instant:=false):
 if not enabled:return
 connected=true;pending=false;notice="";state=snapshot
 var moves:Array=snapshot.get("moves",[])
 if app.busy:queued=snapshot;return
 queued={}
 if moves.size()<applied:notice="Room position is out of date. Reconnecting…";connected=false;return
 if moves.size()>applied:
  if not instant and moves.size()==applied+1:
   var u:String=moves[applied];var a=app.Rules.square_index(u.substr(0,2));var b=app.Rules.square_index(u.substr(2,2))
   var valid=false
   for move in app.game.legal_moves(a):
    if move.to==b and str(move.get("promotion",""))==u.substr(4):valid=true
   if not valid:notice="Could not synchronize this move. Reopen Room to reconnect.";connected=false;return
   applying=true;app._make_move(a,b,u.substr(4) if u.length()==5 else "q");applying=false;applied+=1
  else:
   var restored=app.Rules.new()
   for item in moves:
    var u:String=item
    if restored.play(app.Rules.square_index(u.substr(0,2)),app.Rules.square_index(u.substr(2,2)),u.substr(4) if u.length()==5 else "q").is_empty():
     notice="Could not restore the room. Reconnect from Room.";connected=false;return
   app.game=restored;applied=moves.size();app.last_move={};app.selected=-1;app._clear_markers();app._sync_pieces();app._update_ui()
 if snapshot.status not in ["waiting","playing"]:app.ended=true
func status_text()->String:
 if notice!="":return notice
 if not connected:return "Reconnecting…"
 var status:String=state.get("status","waiting")
 if status=="waiting":return "Waiting for friend · open Room to share"
 if status!="playing":return status.replace("_"," ").capitalize()
 if not state.get("friendOnline",true):return "Friend disconnected · room stays open"
 return "Your turn · "+("Saffron" if human_side=="w" else "Emerald") if app.game.turn==human_side else "Friend’s turn"
func _process(delta):
 if not bridge:return
 elapsed+=delta
 if elapsed<.1:return
 elapsed=0
 if not checked_invite and app.home_active:
  checked_invite=true
  if bridge.hasInvite():open_lobby()
 var event=JSON.parse_string(str(bridge.poll()))
 if event is Dictionary:
  match str(event.get("type","")):
   "start":begin(event.state)
   "state":accept(event.state)
   "connection":connected=false;notice=event.message
   "error":pending=false;notice=event.message
 if enabled:
  if not app.busy and not queued.is_empty():accept(queued)
  room_button.position=Vector2(app.get_viewport().get_visible_rect().size.x-96,58 if not app.mobile_layout.compact else 7)
  app.match_badge.text="PRIVATE MATCH"
  app.mobile_layout.status.size.x=app.get_viewport().get_visible_rect().size.x-120
  # Keep the moving piece visible until it lands. Connectivity warnings
  # and the room controls remain available even during a capture.
  if not app.busy or not connected or notice!="":
   app.mobile_layout.status.text=status_text();app.status_label.text=status_text()
