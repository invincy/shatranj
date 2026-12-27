extends SceneTree

var errors:=0
func check(value:bool,reason:String):
 if not value:
  errors+=1
  push_error(reason)

func _initialize():call_deferred("run")

func tap_square(app,sq:int):
 var event=InputEventMouseButton.new()
 event.button_index=MOUSE_BUTTON_LEFT
 event.pressed=true
 event.position=app.camera.unproject_position(app._square_pos(sq))*app.board_container.size/Vector2(app.viewport.size)
 check(Rect2(Vector2.ZERO,app.board_container.size).has_point(event.position),"Square is within the viewport")
 app._board_input(event)

func run():
 var app=load("res://scripts/main.gd").new()
 app.academy.path="user://army-release-%d.cfg"%Time.get_ticks_usec()
 app.intro_enabled=false
 root.add_child(app)
 await process_frame
 var original=app.game
 for lang in ["hi","gu"]:
  root.size=Vector2i(390,844) if lang=="hi" else Vector2i(568,320)
  app.academy.set_language(lang)
  app._show_academy()
  app.home_menu.open_lesson(18)
  var t=app.training
  await process_frame
  check(t.story.language==lang,"Uses Academy language")
  check(t.study.spoken("a1 b1 c1 c3 d1 d8 e1 e8","en")=="A one B one C one C three D one D eight E one E eight","Square spelling")
  check(t.study.spoken("d8",lang)==("डी एट" if lang=="hi" else "ડી એઇટ"),"Speak the rank as well as the file")
  check(t.study.cue==1 and t.study.squares==[0] and not app.pieces[0].visible,"Unobscured a1")
  tap_square(app,0)
  check(t.study.cue==2 and t.study.file==1,"b-file")
  tap_square(app,1)
  for tag in t.study.labels:check(app.Rules.square_name(tag)==t.study.labels[tag],"c1 tag on the correct square")
  check(t.study.cue==3 and t.study.file==2 and t.study.rank==0,"Letter and number meet at c1")
  tap_square(app,2)
  check(t.study.cue==4 and t.study.focus_squares.is_empty() and t.study.file==-1 and t.study.rank==-1,"No answer before hint")
  tap_square(app,10)
  check(t.study.cue==4 and t.study.focus_squares==[18],"Hint on a wrong square")
  tap_square(app,18)
  check(t.study.cue==5 and t.study.focus_squares==[18] and app.game.board[2]=="B" and app.game.board[18]=="","Confirmed c3 without moving bishop")
  t.study.update(t,2.0)
  for tag in t.study.labels:check(app.Rules.square_name(tag)==t.study.labels[tag],"Queen tag on the correct square")
  check(t.study.selected_role=="Q" and t.study.focus_squares==[3] and t.study.opposite==[59],"Queen on own colour")
  tap_square(app,3)
  check(t.study.cue==6 and t.study.squares==[4] and t.study.opposite==[60],"Kings e1 and e8")
  tap_square(app,4)
  check(t.complete and app.academy.completed.has(18) and t.continue_prompt.visible,"Setup complete")
  t.advance()
  check(t.index==16 and t.study.cue==7,"Meet your army follows setup")
  tap_square(app,4)
  check(t.study.step==0 and not t.complete,"Wrong piece does not advance")
  var i=0
  for sq in [15,6,5,7,3,4]:
   var role:String=app.game.board[sq]
   var count:int=[8,2,2,2,1,1][i]
   var points=[1,3,3,5,9,null][i]
   check(t.study.PIECES[role][3]==points and (points==null or str(points) in t.feedback.text),"Teaching value matches piece")
   check(t.study.cue==7+i and t.study.selected_role==role,"Step matches piece")
   check(t.study.focus_squares.size()==count and t.study.opposite.size()==count,"Counts match both armies")
   check(t.portrait_view.visible and is_instance_valid(t.portrait_view.model),"Matching 3D portrait")
   check(t.instruction_stage.text==t.study.name_for(role) and not t.study.reader_text.is_empty() and not t.study.reader_en.is_empty(),"Name and reader available")
   for white in t.study.squares:
    check(app.game.board[white]==role and app.game.board[white^56]==role.to_lower(),"Correct squares for both colours")
   for label in t.study.labels:check(t.study.labels[label]==app.Rules.square_name(label),"Tag names its own square")
   t.replay_lesson()
   t.voice_mute.button_pressed=true
   t.voice_mute.button_pressed=false
   check(t.study.step==i and t.study.cue==7+i,"Replay and mute keep step")
   tap_square(app,sq)
   i+=1
  check(t.study.cue==13 and t.study.focus_squares==[1,8,9],"Clue shows knight and two pawns")
  tap_square(app,1)
  check(t.study.cue==13 and not t.complete,"Knight is not worth five")
  tap_square(app,7 if lang=="hi" else 0)
  check(t.complete and t.study.cue==14 and app.academy.completed.has(16),"Rook answer")
  t.advance()
  check(t.index==17 and t.study.cue==15,"Opening")
  tap_square(app,6)
  check(t.study.route==[26,53] and app.game.board[26]=="B" and app.game.board[53]=="p","c4 bishop attacks f7")
  tap_square(app,26)
  check(t.study.cue==17 and t.study.squares==[27],"Endgame")
  tap_square(app,27)
  check(t.complete and app.academy.completed.has(17),"Stages complete")
  t.advance()
  check(app.game==original and app.home_menu.screen=="learn","Match restored")
  await process_frame
 check(app.academy.xp()==75,"No duplicate rewards")
 app.queue_free()
 await create_timer(.2).timeout
 print("ARMY_STUDY both languages, three lessons, 17 cues, failures=",errors)
 quit(errors)
