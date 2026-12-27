extends SceneTree
const Rules=preload("res://scripts/chess_rules.gd")
const Data=preload("res://scripts/piece_safety_data.gd")
const Safety=preload("res://scripts/piece_safety.gd")
var failures:=0
var app
func _initialize():call_deferred("run")
func check(ok:bool,message:String):
 if not ok:failures+=1;push_error(message)
func frames(count:=4):
 for i in range(count):await process_frame
func select_language(language:String):
 var choice=app.home_menu.content.get_node("Narration/Choices/"+language)
 choice.button_pressed=true;choice.pressed.emit()
func check_recording(t,language:String):
 var expected="res://assets/audio/narration-1_1/stop-losing-pieces/%02d_%s.mp3"%[t.index-9,language]
 check(t.story.language==language and t.voice.player.playing and t.voice.player.stream.resource_path==expected,"Academy choice starts "+expected)
func settle():
 for i in range(80):
  if app.busy:app._skip()
  await process_frame
  if i>8 and not app.busy and app.training.safety.stage not in ["moving","reply","demonstrating"]:return
 check(false,"Animation/reply completed within bound")
func play_uci(move:String):
 app.training.tap(Rules.square_index(move.substr(0,2)));app.training.tap(Rules.square_index(move.substr(2,2)))
 await settle()
func solve():
 var controller=app.training.safety
 await play_uci(controller.position.moves[0])
 if controller.waiting_follow:await play_uci(controller.position.follow)
func material(game):
 var sum:=0
 for p in game.board:
  if p!="":sum+=int({"p":1,"n":3,"b":3,"r":5,"q":9,"k":0}[p.to_lower()])*(1 if Rules.side(p)=="w" else -1)
 return sum
func validate(p:Dictionary,topic:int):
 var initial=Rules.new(p.fen)
 check(initial.board.count("K")==1 and initial.board.count("k")==1,"Both kings in position")
 check(not initial.in_check("w") and not initial.in_check("b"),"Legal start, neither king accidentally in check")
 var seen:Array=[]
 for move in p.moves:
  var game=Rules.new(p.fen);var before=material(game)
  check(not game.play(Rules.square_index(move.substr(0,2)),Rules.square_index(move.substr(2,2))).is_empty(),"Accepted move legal: "+move)
  if p.reply!="":
   check(not game.play(Rules.square_index(p.reply.substr(0,2)),Rules.square_index(p.reply.substr(2,2))).is_empty(),"Opponent reply legal")
   check(not game.play(Rules.square_index(p.follow.substr(0,2)),Rules.square_index(p.follow.substr(2,2))).is_empty(),"Final recapture legal")
   check(material(game)==before+1,"Exchange wins one pawn and preserves rook")
  var target=Rules.square_index(p.target)
  var source=Rules.square_index(p.source)
  if topic==0:
   check(initial._attacks_from(Rules.square_index(p.attacker),target),"Pawn threatens knight")
   check(not game.attacked(Rules.square_index(move.substr(2,2)),"b"),"Every accepted knight destination is safe")
   seen.append(move)
  if topic==1:
   check(game.attacked(target,"w") and game.board[target]=="B","Added pawn defends unmoved bishop")
  if topic==3:check(game.board[target]=="N" and not game.attacked(target,"b"),"Attacker removed; knight safe")
  if topic==4:check(game.attacked(target,"w"),"Defender retained")
 if topic==0:
  for m in initial.legal_moves(Rules.square_index(p.source)):
   var uci=Rules.square_name(m.from)+Rules.square_name(m.to)
   var g=Rules.new(p.fen);g.play(m.from,m.to)
   if not g.attacked(m.to,"b"):check(uci in seen,"Alternative safe move accepted: "+uci)
 if topic==2:
  var g=Rules.new(p.fen)
  var first=p.follow.substr(0,2)+p.moves[0].substr(2,2)
  g.play(Rules.square_index(first.substr(0,2)),Rules.square_index(first.substr(2,2)))
  var old=material(initial)
  g.play(Rules.square_index(p.reply.substr(0,2)),Rules.square_index(p.reply.substr(2,2)))
  check(material(g)==old-4,"Tempting rook capture loses four points")
func run():
 for i in range(5):
  for p in Data.LEVELS[i].positions:validate(p,i)
 var safety=Safety.new()
 for round_id in [0,1]:
  safety.round_number=round_id
  for i in range(5):
   var p=safety.assessment_position(i);validate(p,i)
   for old in Data.LEVELS[i].positions:check(p.fen!=old.fen,"Assessment position differs from teaching positions")
 print("PASS all 20 positions, legal solutions, alternate knight moves and exchange economics")
 app=load("res://scripts/main.gd").new();app.intro_enabled=false;app.academy.path="user://piece-safety-test.cfg";root.add_child(app);await frames()
 app.academy.completed.clear();var original=app.game
 check(app.academy.lesson_count()==19,"Safety and army lessons coexist")
 app._show_academy();await frames()
 check(app.home_menu.academy_groups.has("Stop Losing Pieces"),"Chapter in Academy")
 select_language("hi")
 app.home_menu.toggle_academy("Stop Losing Pieces")
 check(app.home_menu.academy_groups["Stop Losing Pieces"].get_child_count()==6,"Five lessons and assessment rows")
 for index in range(10,15):
  app.home_menu.open_lesson(index);await frames();var t=app.training
  check_recording(t,"hi")
  check(t.index==index and t.available==[10,11,12,13,14,15],"Correct chapter routing")
  check(app.academy.count([10,11,12,13,14,15])==index-10,"No demonstration XP")
  t.advance();await settle()
  check(t.safety.stage=="demonstrated","Safe move demonstration finishes")
  check(not t.complete,"Watching cannot complete lesson")
  t.advance();await frames()
  # Incorrect legal move: every teaching position permits Kg1-f1 except the last.
  if index==12:
   var fen=app.game.fen();await play_uci("d1d5")
   check(app.game.fen()==fen and "five" not in t.feedback.text and not t.safety.clean,"Poisoned rook capture rejected with explanation")
  await solve()
  check(t.safety.stage=="solved" and not t.complete,"Guided success alone awards no XP")
  t.advance();await frames()
  var routes:Array=[];var markers:Array=[];t.safety.describe(t,routes,markers)
  check(routes.is_empty() and markers.is_empty(),"No answer highlights in new position")
  await solve()
  check(t.complete and app.academy.completed.has(index),"Transfer exercise completes and saves lesson")
  app._show_academy();await frames()
  check(app.game==original,"Original match restored after lesson")
 print("PASS five complete lessons with interactive independent practice")
 app.home_menu.open_lesson(15);await frames();var t=app.training
 check_recording(t,"hi")
 t.advance();await frames()
 for item in range(5):
  if item<2:t.safety.hint(t)
  await solve()
  if item<4:t.advance();await frames()
 check(t.safety.score==3 and not t.complete and not app.academy.completed.has(15),"3/5 cannot pass, hinted points excluded")
 var old_fen=t.safety.position.fen;t.advance();await frames()
 check(t.safety.round_number==1 and t.safety.score==0,"Retry resets independent score")
 for item in range(5):
  if item==4:t.safety.hint(t)
  await solve()
  if item<4:t.advance();await frames()
 check(t.complete and t.safety.score==4 and app.academy.completed.has(15),"Exactly 4/5 independent challenge passes")
 var reload=load("res://scripts/academy_progress.gd").new();reload.path=app.academy.path;reload.load_progress()
 check(reload.count([10,11,12,13,14,15])==6 and reload.xp()==150,"Completion survives reload, XP once per lesson")
 var previous_xp=app.academy.xp();app.academy.finish(15);check(app.academy.xp()==previous_xp,"Replay cannot duplicate XP")
 app._show_academy();await frames();check(app.game==original,"Assessment restores match")
 # Choose Gujarati once in the Academy. Switching lessons keeps the same voice.
 select_language("gu")
 app.home_menu.open_lesson(10);await frames();t=app.training
 check_recording(t,"gu")
 t.load_lesson(11);await frames();check(t.safety.level==1 and not t.complete,"Changing lesson resets chapter state")
 check_recording(t,"gu")
 t.advance();await process_frame;app._show_academy();await frames(20)
 check(app.game==original and not app.busy and not is_instance_valid(app.training),"Exit during demonstration preserves match")
 app.queue_free();await frames()
 if FileAccess.file_exists("user://piece-safety-test.cfg"):DirAccess.remove_absolute("user://piece-safety-test.cfg")
 print("PIECE_SAFETY failures=",failures);quit(failures)
