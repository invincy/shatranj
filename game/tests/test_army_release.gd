extends SceneTree

var errors:=0
func check(value:bool,reason:String):
 if not value:
  errors+=1
  push_error(reason)

func _initialize():call_deferred("run")

func check_recording(t,lang:String,cue:int):
 var path="res://assets/audio/army/%s/%02d.mp3"%[lang,cue]
 var voice=t.voice
 check(t.study.cue==cue and t.story.language==lang,"Step and language for "+path)
 check(voice.player.playing and voice.player.stream!=null and voice.player.stream.resource_path==path,"Correct recording plays "+path)
 check(voice.player.pitch_scale==1.0 and voice.source_tempo==1.0,"Playback at unity speed and pitch "+path)
 check(not voice.reader_pending() and not voice.reading,"No overlapping device voice "+path)
 check(t.app.sound.music_voice.stream_paused,"Music pauses during "+path)
 if not voice.player.stream:return
 var duration=voice.player.stream.get_length()
 var narration=t.study.Narration
 var prompt=narration.ASK[lang][cue]
 check(prompt<duration and (prompt>0 or cue==14),"Prompt falls inside the clip "+path)
 var previous=-1.0
 for beat in narration.BEATS.get(cue,[]):
  var at=beat[1 if lang=="gu" else 0]
  check(at>previous and at<duration,"Ordered board highlights within the clip "+path)
  check(narration.emphasis(cue,lang,at)==beat[2],"Highlight follows this language's recorded cue "+path)
  for square in beat[2]:check(square in range(64),"Valid highlighted square "+path)
  previous=at
 if cue==5:check(narration.emphasis(5,lang,narration.QUEENS_AT[lang])==[3,59],"Both queens appear at the recorded transition")
 if cue==4:check(narration.emphasis(4,lang,prompt).is_empty(),"The c3 question does not reveal the answer")


func hear_step(t,lang:String,cue:int):
 check_recording(t,lang,cue)
 await create_timer(.2).timeout
 check(t.voice.player.playing,"Recording remains active for cue "+str(cue))

func check_silent(app,voice):
 check(not voice.player.playing and not voice.reader_pending(),"No recorded or device narration remains")
 check(not app.sound.music_voice.stream_paused,"Music resumes")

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
 app.sound.muted=false;app.sound.music_enabled=true;app.sound.music_volume=.45
 app.sound._update_music()
 for lang in ["hi","gu"]:
  root.size=Vector2i(390,844) if lang=="hi" else Vector2i(568,320)
  app.academy.set_language(lang)
  app._show_academy()
  app.home_menu.open_lesson(18)
  var t=app.training
  await process_frame
  check(t.story.language==lang,"Uses Academy language")
  await hear_step(t,lang,1)
  check(t.study.spoken("a1 b1 c1 c3 d1 d8 e1 e8","en")=="A one B one C one C three D one D eight E one E eight","Square spelling")
  check(t.study.spoken("d8",lang)==("डी एट" if lang=="hi" else "ડી એઇટ"),"Speak the rank as well as the file")
  check(t.study.cue==1 and t.study.squares==[0] and not app.pieces[0].visible,"Unobscured a1")
  tap_square(app,0)
  await hear_step(t,lang,2)
  check(t.study.cue==2 and t.study.file==1,"b-file")
  tap_square(app,1)
  for tag in t.study.labels:check(app.Rules.square_name(tag)==t.study.labels[tag],"c1 tag on the correct square")
  check(t.study.cue==3 and t.study.file==2 and t.study.rank==0,"Letter and number meet at c1")
  await hear_step(t,lang,3)
  tap_square(app,2)
  await hear_step(t,lang,4)
  check(t.study.cue==4 and t.study.focus_squares.is_empty() and t.study.file==-1 and t.study.rank==-1,"No answer before hint")
  tap_square(app,10)
  check(t.study.cue==4 and t.study.focus_squares==[18],"Hint on a wrong square")
  t.replay_lesson()
  check(not t.study.hinted and t.study.focus_squares.is_empty() and t.study.file==-1,"Replay restores the unaided c3 puzzle")
  tap_square(app,18)
  await hear_step(t,lang,5)
  check(t.study.cue==5 and t.study.focus_squares==[18] and app.game.board[2]=="B" and app.game.board[18]=="","Confirmed c3 without moving bishop")
  # The c3 confirmation and queen explanation share one continuous recording.
  var elapsed=t.voice.player.get_playback_position()
  var queen=t.portrait_view.model
  check(is_instance_valid(queen) and not t.portrait_view.visible,"Prepare queen off screen before her cue")
  t.study.queens(t)
  check(queen==t.portrait_view.model and t.portrait_view.visible,"Reuse portrait at the spoken reveal")
  check_recording(t,lang,5)
  check(t.voice.player.get_playback_position()>=elapsed,"Revealing the queens does not restart cue 5")
  for tag in t.study.labels:check(app.Rules.square_name(tag)==t.study.labels[tag],"Queen tag on the correct square")
  check(t.study.selected_role=="Q" and t.study.focus_squares==[3] and t.study.opposite==[59],"Queen on own colour")
  tap_square(app,3)
  await hear_step(t,lang,6)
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
   await hear_step(t,lang,7+i)
   check(t.study.focus_squares.size()==count and t.study.opposite.size()==count,"Counts match both armies")
   check(t.portrait_view.visible and is_instance_valid(t.portrait_view.model),"Matching 3D portrait")
   check(t.instruction_stage.text==t.study.name_for(role) and not t.study.reader_text.is_empty() and not t.study.reader_en.is_empty(),"Name and reader available")
   for white in t.study.squares:
    check(app.game.board[white]==role and app.game.board[white^56]==role.to_lower(),"Correct squares for both colours")
   for label in t.study.labels:check(t.study.labels[label]==app.Rules.square_name(label),"Tag names its own square")
   t.replay_lesson()
   check(t.voice.player.get_playback_position()<.2,"Replay starts from the beginning")
   await hear_step(t,lang,7+i)
   t.voice_mute.button_pressed=true
   check_silent(app,t.voice)
   t.replay_lesson()
   check_silent(app,t.voice)
   t.voice_mute.button_pressed=false
   await hear_step(t,lang,7+i)
   check(t.study.step==i and t.study.cue==7+i,"Replay and mute keep step")
   tap_square(app,sq)
   i+=1
  check(t.study.cue==13 and t.study.focus_squares==[1,8,9],"Clue shows knight and two pawns")
  await hear_step(t,lang,13)
  tap_square(app,1)
  check(t.study.cue==13 and not t.complete,"Knight is not worth five")
  t.replay_lesson()
  check(not t.study.hinted and t.study.focus_squares==[1,8,9],"Replay removes rook hint")
  tap_square(app,7 if lang=="hi" else 0)
  check(t.complete and t.study.cue==14 and app.academy.completed.has(16),"Rook answer")
  await hear_step(t,lang,14)
  t.advance()
  check(t.index==17 and t.study.cue==15,"Opening")
  await hear_step(t,lang,15)
  tap_square(app,6)
  await hear_step(t,lang,16)
  check(t.study.route==[26,53] and app.game.board[26]=="B" and app.game.board[53]=="p","c4 bishop attacks f7")
  tap_square(app,26)
  await hear_step(t,lang,17)
  check(t.study.cue==17 and t.study.squares==[27],"Endgame")
  tap_square(app,27)
  check(t.complete and app.academy.completed.has(17),"Stages complete")
  t.advance()
  check(app.game==original and app.home_menu.screen=="learn","Match restored")
  await process_frame
  # Leaving before the recording has finished must cancel it immediately.
  app.home_menu.open_lesson(17)
  var old_voice=app.training.voice
  await hear_step(app.training,lang,15)
  app._show_academy()
  check_silent(app,old_voice)
  check(app.game==original,"Exit during narration restores the match")
  await process_frame
 check(app.academy.xp()==75,"No duplicate rewards")
 app.queue_free()
 await create_timer(1.25).timeout
 print("ARMY_STUDY both languages, three lessons, 17 cues, failures=",errors)
 quit(errors)
