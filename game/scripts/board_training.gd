extends CanvasLayer
const Lessons=preload("res://scripts/chess_lessons.gd")
const LessonVoice=preload("res://scripts/lesson_voice.gd")
var voice
const Mate=preload("res://scripts/checkmate_story.gd")
var story=Mate.new()
const Safety=preload("res://scripts/piece_safety.gd")
var safety=Safety.new()
var hint_button:Button
var voice_status:Label
var study_action:Label
var voice_mute:Button
var app
const LessonCard=preload("res://scripts/lesson_card.gd")
var panel:LessonCard
var category:="basics"
var study=preload("res://scripts/army_study.gd").new()
var available:Array=[]
var index:=0
var start_index:=-1
var complete:=false
var selected:=false
var saved:Dictionary={}
var feedback:Label
const Hud=preload("res://scripts/royal_hud.gd")
var instruction_stage:Label
var lesson_scroll:ScrollContainer
var previous_feedback:=""
var picker_caption:RichTextLabel
const Labels=preload("res://scripts/bilingual_labels.gd")
var picker:OptionButton
var next_button:Button
var continue_prompt:Button
var progress:Label
var completed:Dictionary={}
var phase:="demo"
var lesson_serial:=0
# Clip-local instruction onsets from V2 measured transcription; pin uses an approximate onset because that passage lacks reliable word alignment.
const PRACTICE_CUES=[12.12,12.68,15.60,14.19,12.02,12.99,21.26,17.0,10.17]
const DEMO_TARGETS=[19,51,54,44,30,26,6,60,35]
# Demonstration-only defenders. Practice always restores the narrated original FEN.
const DEMO_DEFENDERS={1:51,2:54,3:44,4:30,5:26}
const DEMO_CAPTIONS=["Pawn captures one square diagonally: e2 to d3.","Rook travels straight to d7 and captures on arrival.","Bishop follows the diagonal to g7 and captures there.","Knight jumps in an L, landing on e6 to capture.","Queen aims along a clear rank and captures on g4.","King captures on c4: one square, safely away from attack.","King moves two squares; the rook escorts it to f1.","Capture the pinning rook while keeping the king protected.","Knight lands on d5, attacking the king and rook together."]
var portrait_space:Control
var top_bar:HBoxContainer
var tutorial_badges:Control
var motion_started:=0.0
var motion_elapsed:=0.0
var lesson_elapsed:=0.0
var guidance:Control
var portrait_view:TextureRect
const VisualCues=preload("res://scripts/tutorial_cues.gd")
var visual_caption:=""
var practice_target:=-1
var pin_stage:=""
var pin_tween:Tween
var camera_tween:Tween
var shot_active:=false
var camera_stage:="board"
var shot_history:Array[String]=[]
var progress_meter:ProgressBar
var progress_caption:Label
var toolbar:HBoxContainer
var saved_camera_offset:=0.0
var board_v_offset:=0.0
func _ready():
 layer=13
 saved_camera_offset=app.camera.v_offset
 completed=app.academy.completed.duplicate()
 for key in ["game","notation","last_move","facing_by_square","cinematic","flipped","board_look","view_yaw","view_tilt","view_distance","ended"]:saved[key]=app.get(key)
 var empty_notation:Array[String]=[]
 app.notation=empty_notation;app.last_move={};app.facing_by_square={};app.cinematic=false;app.flipped=false
 available=[0,1,2,3,4,5] if category=="basics" and start_index!=6 else ([10,11,12,13,14,15] if category=="safety" else [6,7,8,9])
 story.language=app.academy.language
 if category=="study":available=app.academy.STUDY_ORDER.duplicate()
 panel=LessonCard.new();panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);panel.anchor_left=.72;panel.offset_left=10;panel.offset_right=-12;panel.offset_top=24;panel.offset_bottom=-24;add_child(panel)
 panel.add_theme_stylebox_override("panel",app._style(Color("0e2724fa"),Color("9b804f"),10))
 var outer:=VBoxContainer.new();outer.add_theme_constant_override("separation",8);panel.add_child(outer)
 var body:=HBoxContainer.new();body.add_theme_constant_override("separation",8);body.size_flags_vertical=Control.SIZE_EXPAND_FILL;outer.add_child(body)
 var scroll:=ScrollContainer.new();lesson_scroll=scroll;scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL;body.add_child(scroll)
 portrait_view=preload("res://scripts/tutorial_portrait.gd").new();portrait_view.app=app;add_child(portrait_view)
 portrait_space=Control.new();portrait_space.mouse_filter=Control.MOUSE_FILTER_IGNORE;body.add_child(portrait_space)
 var box:=VBoxContainer.new();box.size_flags_horizontal=Control.SIZE_EXPAND_FILL;box.add_theme_constant_override("separation",4);scroll.add_child(box)
 picker=OptionButton.new();picker.custom_minimum_size.y=44;picker.clip_text=true;picker.fit_to_longest_item=false;picker.clip_contents=true
 for state in ["normal","hover","pressed"]:
  picker.add_theme_stylebox_override(state,Hud.surface(Hud.INK,Hud.GOLD if state!="normal" else Color("86693e")))
 picker.add_theme_color_override("font_color",Hud.GOLD)
 picker.get_popup().add_theme_stylebox_override("panel",Hud.surface(Color("102724"),Color("99794a")))
 picker.get_popup().add_theme_constant_override("v_separation",18)
 picker.add_theme_font_override("font",Labels.FONT);picker.get_popup().add_theme_font_override("font",Labels.FONT)
 for i in available:
  var role=Lessons.ROLES[i]
  picker.add_icon_item(load("res://assets/icons/"+role+".svg"),Lessons.LESSONS[i].title,i)
 picker.add_theme_constant_override("icon_max_width",22)
 picker.item_selected.connect(func(item):load_lesson(picker.get_item_id(item)));top_bar=HBoxContainer.new();top_bar.add_theme_constant_override("separation",8);add_child(top_bar)
 hint_button=app._button("Hint",func():
  if index>=16:study.hint(self)
  elif index>=10:safety.hint(self)
  else:story.hint=true;feedback.text="Try b7. Your king guards that square.")
 top_bar.add_child(hint_button)
 picker.size_flags_horizontal=Control.SIZE_EXPAND_FILL;top_bar.add_child(picker)
 picker_caption=Labels.label("",20);picker_caption.add_theme_font_override("normal_font",Labels.display_font());picker_caption.add_theme_font_override("bold_font",Labels.display_font());picker_caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);picker_caption.offset_left=12;picker_caption.offset_right=-30;picker_caption.offset_top=7;picker.add_child(picker_caption)
 picker_caption.add_theme_color_override("default_color",Hud.IVORY)
 picker.resized.connect(fit_picker)
 instruction_stage=label("",13);instruction_stage.add_theme_font_override("font",Labels.display_font())
 instruction_stage.add_theme_color_override("font_color",Hud.GOLD);box.add_child(instruction_stage)
 feedback=label("",16);box.add_child(feedback)
 study_action=label("",15);study_action.add_theme_color_override("font_color",Hud.JADE);study_action.hide();box.add_child(study_action)
 progress=label("",12);progress.visible=false;box.add_child(progress)
 voice=LessonVoice.new();voice.sound=app.sound;add_child(voice)
 voice_status=label("Hinglish narration",12);voice_status.modulate.a=.7;voice_status.visible=false;box.add_child(voice_status)
 var meter_row=HBoxContainer.new();meter_row.add_theme_constant_override("separation",10);outer.add_child(meter_row)
 progress_caption=label("",12);progress_caption.autowrap_mode=TextServer.AUTOWRAP_OFF;progress_caption.custom_minimum_size.x=78;progress_caption.modulate.a=.91;meter_row.add_child(progress_caption)
 progress_meter=ProgressBar.new();progress_meter.show_percentage=false;progress_meter.size_flags_horizontal=Control.SIZE_EXPAND_FILL;progress_meter.custom_minimum_size.y=5;progress_meter.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 var track=StyleBoxFlat.new();track.bg_color=Color("355347");track.set_corner_radius_all(3);progress_meter.add_theme_stylebox_override("background",track)
 var fill=track.duplicate();fill.bg_color=Color("d5b36d");progress_meter.add_theme_stylebox_override("fill",fill);meter_row.add_child(progress_meter)
 continue_prompt=app._button("Next lesson →",advance);continue_prompt.tooltip_text="Move completed. Continue to the next lesson.";continue_prompt.visible=false;continue_prompt.custom_minimum_size.y=48;continue_prompt.size_flags_horizontal=Control.SIZE_EXPAND_FILL;continue_prompt.add_theme_font_size_override("font_size",18)
 for state in ["normal","hover","pressed"]:
  var tint:Color={"normal":Color("e1ba71"),"hover":Color("f3d495"),"pressed":Color("c29a59")}[state]
  continue_prompt.add_theme_stylebox_override(state,Hud.surface(tint,Color("f9dea1"),6))
  continue_prompt.add_theme_color_override("font_color" if state=="normal" else "font_"+state+"_color",Color("14201c"))
 outer.add_child(continue_prompt)
 next_button=continue_prompt
 toolbar=HBoxContainer.new();toolbar.add_theme_constant_override("separation",2);outer.add_child(toolbar)
 toolbar.add_child(toolbar_button("list","Lessons","Choose another lesson",app._show_academy))
 toolbar.add_child(toolbar_button("replay","Replay","Replay this step" if category=="study" else "Replay this lesson",replay_lesson))
 voice_mute=toolbar_button("sound","Voice","Mute narration",func():pass);voice_mute.toggle_mode=true;voice_mute.button_pressed=LessonVoice.muted;toolbar.add_child(voice_mute)
 voice_mute.toggled.connect(func(value):voice.set_muted(value);voice_mute.get_meta("image").texture=load("res://assets/ui/tutorial-"+("muted" if value else "sound")+".svg");voice_mute.tooltip_text="Unmute narration" if value else "Mute narration")
 voice_mute.toggled.connect(func(value):
  if not value and index>=16:study.replay(self))
 voice_mute.get_meta("image").texture=load("res://assets/ui/tutorial-"+("muted" if LessonVoice.muted else "sound")+".svg")
 var more=MenuButton.new();style_tool(more,"view","View");more.tooltip_text="Board view and zoom";toolbar.add_child(more)
 more.get_popup().add_item("Zoom in",0);more.get_popup().add_item("Zoom out",1)
 more.get_popup().id_pressed.connect(func(id):app.mobile_layout.zoom(-1.0 if id==0 else 1.0))
 tutorial_badges=preload("res://scripts/piece_badges.gd").new();tutorial_badges.game_view=app;tutorial_badges.tutorial=true;tutorial_badges.enabled=false;tutorial_badges.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(tutorial_badges)
 guidance=preload("res://scripts/tutorial_guidance.gd").new();guidance.training=self;add_child(guidance)
 load_lesson(start_index if start_index in available else (7 if category=="tactics" else available[0]))
func replay_lesson():
 if index>=16 and (not complete or study.cue==14):study.replay(self)
 else:load_lesson(index)

func layout():
 if not panel:return
 var size:=get_viewport().get_visible_rect().size
 var portrait:=size.y>size.x
 if top_bar:app.mobile_layout.rect(top_bar,Vector2(10,10),Vector2(size.x-20,48))
 app.camera.keep_aspect=Camera3D.KEEP_WIDTH if portrait else Camera3D.KEEP_HEIGHT
 var text_size:=15 if size.x<370 or size.y<370 else (17 if size.x>=1000 else 16)
 if index>=16:
  text_size=14 if minf(size.x,size.y)<365 else (17 if size.x>1000 else 15)
  instruction_stage.add_theme_font_size_override("font_size",text_size+3)
  study_action.add_theme_font_size_override("font_size",text_size)
 feedback.add_theme_font_size_override("font_size",text_size)
 feedback.add_theme_constant_override("line_spacing",0)
 fit_picker()
 if portrait:
  var panel_height:float=clampf(size.y*.28,222 if size.x<370 and size.y>=635 and index<10 else 200,256)+(52 if complete or index in range(10,16) else 0)
  if index>=16:panel_height=clampf(size.y*.31,241,275)+(48 if complete else 0)
  var panel_top:float=size.y-panel_height-10
  app.mobile_layout.rect(app.board_container,Vector2(0,66),Vector2(size.x,panel_top-60))
  app.mobile_layout.rect(panel,Vector2(10,panel_top),Vector2(size.x-20,panel_height))
 else:
  # Leave enough width for both the instructions and the hero on rotated phones.
  var card_width:=clampf(size.x*.36, minf(344.0,size.x*.51),450.0)
  app.mobile_layout.rect(app.board_container,Vector2(0,66),Vector2(size.x-card_width-18.0,size.y-66))
  var left:float=app.board_container.size.x+8
  app.mobile_layout.rect(panel,Vector2(left,66),Vector2(size.x-left-10,size.y-76))
 panel.portrait_width=0.0
 panel.queue_redraw()
 lesson_scroll.size_flags_vertical=Control.SIZE_FILL
 lesson_scroll.custom_minimum_size.y=0
 if portrait_view and (index<10 or (index>=16 and portrait_view.visible)):
  # A tall, wide sidebar can stack the sculpt below the text. On phones,
  # keep the text and character side by side to leave room for the board.
  var stacked:bool=not portrait and panel.size.y>=492
  var portrait_width:float=minf(panel.size.x-44.0,334.0) if stacked else clampf(panel.size.x*.46,138,190)
  if index>=16 and not stacked:portrait_width=clampf(panel.size.x*.38,96,190)
  var controls_height:=146 if complete else 94
  var ceiling:=0.0
  if stacked:
   lesson_scroll.size_flags_vertical=Control.SIZE_SHRINK_BEGIN
   lesson_scroll.custom_minimum_size.y=clampf(panel.size.y*.245,124.0,180.0)
   ceiling=lesson_scroll.custom_minimum_size.y+28
  var portrait_height:float=minf(portrait_width*2.2,panel.size.y-controls_height-ceiling+(58 if portrait else 0))
  if index>=16 and portrait:portrait_height=minf(portrait_height,panel.size.y-controls_height+clampf((app.board_container.size.y-size.x)*.5,0,34))
  var left:float=(panel.size.x-portrait_width)*.5 if stacked else panel.size.x-portrait_width-4
  panel.portrait_width=portrait_width
  panel.portrait_floor=panel.size.y-controls_height
  panel.portrait_center=Vector2(left+portrait_width*.5,panel.portrait_floor-portrait_height*.46)
  portrait_space.custom_minimum_size.x=0 if stacked else portrait_width-12
  portrait_view.foot_anchor_y=panel.position.y+panel.size.y-controls_height
  portrait_view.head_ceiling=panel.position.y-32 if portrait and index<16 else INF
  app.mobile_layout.rect(portrait_view,Vector2(panel.position.x+left,portrait_view.foot_anchor_y-portrait_height*.96),Vector2(portrait_width,portrait_height))
  portrait_view.frame_model()
  ground_portrait()
 if tutorial_badges:app.mobile_layout.rect(tutorial_badges,app.board_container.position,app.board_container.size)
 if not app.busy and not shot_active and phase in ["practice","complete","explore"]:fit_board(83.0 if index>=16 else (74.0 if index>=10 else 78.0))
func ground_portrait():
 # Wide animals sometimes lift higher in the frame. Ground their base where
 # the portrait camera projects it, independently of the instruction text.
 if not is_instance_valid(portrait_view.model):return
 var foot:Vector2=portrait_view.camera.unproject_position(Vector3(0,.038,0))
 panel.portrait_foot=portrait_view.position-panel.position+foot*portrait_view.size/Vector2(portrait_view.viewport3d.size)
 panel.queue_redraw()

func fit_picker():
 # A visible Hint action narrows the picker mid-lesson. Fit the title again.
 var title_size:=20
 if index>=9:
  var text:String=Lessons.LESSONS[index].title.split(" · ")[1]
  var font:=picker_caption.get_theme_font("bold_font")
  while title_size>12 and font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,title_size).x>picker.size.x-48:
   title_size-=1
 for key in ["normal_font_size","bold_font_size"]:picker_caption.add_theme_font_size_override(key,title_size)
 picker_caption.offset_top=8+(20-title_size)*.5

func label(value:String,size:int)->Label:
 var result=app._label(value,size,app.LIGHT);result.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;return result
func load_lesson(value:int):
 if app.busy:picker.select(available.find(index));return
 for connection in voice.player.finished.get_connections():
  if connection.callable.get_method()=="narration_finished":voice.player.finished.disconnect(connection.callable)
 voice.stop()
 lesson_serial+=1;phase="demo";lesson_elapsed=0.0;motion_elapsed=0.0;pin_stage=""
 stop_camera()
 continue_prompt.hide()
 hint_button.hide()
 index=value;complete=false;selected=false;practice_target=-1;visual_caption="";picker.select(available.find(index));next_button.disabled=true;next_button.visible=false
 var lesson:Dictionary=Lessons.LESSONS[index]
 layout()
 if index>=10:
  picker_caption.text="[b]"+lesson.title.split(" · ")[1]+"[/b]";picker.text="";picker.icon=null
  if index>=16:study.start(self)
  else:safety.start(self)
  return
 portrait_view.show();portrait_space.show()
 app.game=app.Rules.new(lesson.fen)
 if DEMO_DEFENDERS.has(index) and phase=="demo":app.game.board[DEMO_DEFENDERS[index]]="p"
 app.notation.clear();app.last_move={};app.facing_by_square={};app.selected=-1;app._clear_markers();app._sync_pieces();app._update_ui();app.ended=false
 app.board_look=Vector3(0,.1,0);fit_board(88.0)
 shot_history.clear()
 app._marker(lesson.from,app.GOLD,false)
 var display:String=lesson.title.split(" · ")[1]
 var role=Lessons.ROLES[index]
 var title:String="[img=20x20]res://assets/icons/"+role+".svg[/img] "+Labels.format_name(display)
 picker_caption.text=title;picker.text="";picker.icon=null
 portrait_view.show_piece(str(app.game.board[lesson.from]),lesson.from)
 ground_portrait()
 if index==9:
  progress.text=str(app.academy.count(available))+" / "+str(available.size())+" completed"
  story.start(self);return
 feedback.text=DEMO_CAPTIONS[index]
 if index==7:feedback.text="Your rook is a shield\nEnemy e8 → your rook e2 → king e1."
 progress.text=str(app.academy.count(available))+" / "+str(available.size())+" completed"
 play_narration()
 demonstrate(lesson_serial)
func play_narration():
 var playing:bool=voice.play_lesson(index)
 if LessonVoice.muted or app.sound.muted:
  voice_status.text="Voice muted";return
 voice_status.visible=not playing
 voice_status.text="Hinglish narration" if playing else "Audio unavailable — follow the written lesson"
func tap(square:int):
 if index>=10:
  if index>=16:
   if phase=="explore":study.tap(self,square)
  else:safety.tap(self,square)
  return
 if phase!="practice" or app.busy or complete:return
 var lesson:Dictionary=Lessons.LESSONS[index]
 if square==lesson.from:
  selected=true;app._select(square)
  if index==9:
   feedback.text="Which queen move gives checkmate?";return
  feedback.text="Choose a square.\nGreen: move\nCoral: capture";return
 if not selected:
  feedback.text="First tap the gold-marked piece on "+app.Rules.square_name(lesson.from)+".";return
 var legal:=false
 for move in app.game.legal_moves(lesson.from):
  if move.to==square:legal=true
 if not legal:
  feedback.text="That square is not legal. "+("Moving sideways would expose your Raja to the rook." if index==7 else "Choose one of the highlighted squares.");return
 if not lesson.targets.is_empty() and square not in lesson.targets:
  feedback.text="That move is legal, but this challenge is: "+lesson.task;return
 practice_target=square
 feedback.text="Watch your piece move…";app._make_move(lesson.from,square)
func move_finished():
 if phase=="leaving":return
 if index>=10:
  safety.move_finished(self);return
 if phase=="demo" and index==9:return
 if phase=="demo":
  finish_demonstration(lesson_serial);return
 if app.game.history.is_empty():return
 stop_camera();set_camera_stage("board")
 app.camera.position=app.board_camera;app.camera.look_at(app.board_look)
 finish_exercise()

func finish_exercise():
 app.academy.finish(index)
 phase="complete";complete=true;selected=false;completed[index]=true;next_button.disabled=false;next_button.visible=true
 next_button.text="Back to Academy ✓" if index==available.back() else "Next lesson →"
 continue_prompt.text=next_button.text
 continue_prompt.show()
 hint_button.hide()
 var result="Double attack!" if index==8 else ("King protected." if index==7 else ("Castling complete." if index==6 else "Move complete."))
 feedback.text=result+"\nTap "+("Back to Academy" if index==available.back() else "Next lesson")+" below."
 progress.text=str(app.academy.count(available))+" / "+str(available.size())+" completed"
 if index==9:feedback.text="Checkmate!\nTap Back to Academy below."
 if app.academy.save_failed:progress.text+=" · Could not save on this device"
 if index==8:
  app._marker(50,app.GOLD,false);app._marker(45,app.GOLD,false)
 layout()
func leave():
 phase="leaving";lesson_serial+=1
 stop_camera()
 voice.stop()
 if app.busy:app._skip()
 app.training=null
 for key in saved:app.set(key,saved[key])
 app.selected=-1;app._clear_markers();app._sync_pieces();app._update_ui();app._set_view(app.view_yaw,app.view_tilt,app.view_distance)
 app.camera.v_offset=saved_camera_offset
 queue_free()

func icon_button(symbol:String,tip:String,action:Callable)->Button:
 var button=Button.new();button.icon=load("res://assets/ui/tutorial-"+symbol+".svg");button.tooltip_text=tip;button.custom_minimum_size=Vector2(44,44);button.flat=true;button.pressed.connect(action);return button
func advance():
 if index in range(10,16):
  safety.advance(self);return
 if not complete:return
 if index==available.back():app._show_academy()
 else:load_lesson(available[available.find(index)+1])
func set_camera_stage(value:String):
 camera_stage=value;shot_history.append(value)
func demonstrate(serial:int):
 shot_active=true
 if index==7:
  set_camera_stage("movement");demonstrate_pin(serial);return
 var lesson:Dictionary=Lessons.LESSONS[index]
 var start:Vector3=app._square_pos(lesson.from)
 var role:String=str(app.game.board[lesson.from]).to_lower()
 var intro=preload("res://scripts/capture_camera.gd").shot(app.camera,start,start,role,role,app.viewport.size)
 set_camera_stage("introduction")
 await camera_shot(intro.position,intro.focus,.55)
 if serial!=lesson_serial or phase!="demo":return
 await get_tree().create_timer(.6).timeout
 if serial!=lesson_serial or phase!="demo":return
 set_camera_stage("movement")
 await camera_shot(app.board_camera,app.board_look,.5)
 if serial!=lesson_serial or phase!="demo":return
 # Keep the narrated movement/capture onsets from the existing recordings.
 # Short introductions fit before them; no speed or audio edits are needed.
 while narration_time()<maxf(1.8,VisualCues.STARTS[index]-.8):
  await get_tree().process_frame
  if serial!=lesson_serial or phase!="demo":return
 set_camera_stage("travel");app.cinematic=true;motion_started=lesson_elapsed
 app._make_move(lesson.from,DEMO_TARGETS[index])
func capture_shot(attacker:Node3D,victim:Node3D,record:Dictionary):
 shot_active=true;set_camera_stage("capture")
 var others=app.pieces.values()
 others.erase(attacker);others.erase(victim)
 var shot=preload("res://scripts/capture_camera.gd").shot(app.camera,attacker.position,victim.position,str(record.piece).to_lower(),str(record.captured).to_lower(),app.viewport.size,others)
 await camera_shot(shot.position,shot.focus,.42)
func stop_camera():
 if pin_tween and pin_tween.is_running():pin_tween.kill()
 pin_stage=""
 if camera_tween and camera_tween.is_running():camera_tween.custom_step(1000.0)
 shot_active=false;camera_stage="board"
func camera_shot(position:Vector3,target:Vector3,duration:float):
 camera_tween=create_tween().set_parallel(true)
 camera_tween.tween_method(app._camera_blend.bind(app.camera.position,position,app.camera.quaternion,app._look_quat(position,target)),0.0,1.0,duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
 camera_tween.tween_property(app.camera,"v_offset",0.0 if camera_stage in ["introduction","capture"] else board_v_offset,duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
 await camera_tween.finished
func finish_demonstration(serial:int):
 motion_elapsed=lesson_elapsed-motion_started
 phase="demo_reset";pin_stage="";set_camera_stage("return")
 # Let the capture/arrival read before returning to the full board.
 await get_tree().create_timer(.35).timeout
 if serial!=lesson_serial or phase!="demo_reset":return
 await camera_shot(app.board_camera,app.board_look,.5)
 if serial!=lesson_serial or phase!="demo_reset":return
 shot_active=false;app.cinematic=false;set_camera_stage("board")
 var lesson:Dictionary=Lessons.LESSONS[index]
 app.game=app.Rules.new(lesson.fen);app.notation.clear();app.last_move={};app.facing_by_square={};app.selected=-1;app._clear_markers();app._sync_pieces();app._update_ui();app.ended=false
 selected=false;phase="waiting_cue"

func narration_time()->float:
 return voice.timeline_time(lesson_elapsed) if voice else lesson_elapsed
func _process(delta:float):
 lesson_elapsed+=delta
 if index>=16:
  if phase in ["explore","complete"]:study.update(self,delta)
  progress.visible=app.academy.save_failed
  return
 if previous_feedback!=feedback.text:
  previous_feedback=feedback.text
  lesson_scroll.scroll_vertical=0
  instruction_stage.visible=index<10
  var stage:="Complete" if complete else ("Your turn" if phase=="practice" and not app.busy else "Watch")
  if instruction_stage.text!=stage:
   instruction_stage.text=stage
   instruction_stage.modulate.a=.55
   create_tween().tween_property(instruction_stage,"modulate:a",1.0,.22)
  instruction_stage.add_theme_color_override("font_color",Hud.JADE if complete or phase=="practice" else Hud.GOLD)
 if progress_meter:
  progress_meter.max_value=available.size();progress_meter.value=app.academy.count(available)
  progress_caption.text=str(int(progress_meter.value))+" / "+str(available.size())+" lessons"
  progress.visible=app.academy.save_failed
 if index>=10:return
 if index==9:
  if phase=="demo":story.update(self)
  return
 if phase in ["demo","demo_reset","waiting_cue"] and index!=7:
  var caption:String=VisualCues.cue(index,narration_time())[1]
  if caption!=visual_caption:
   visual_caption=caption;feedback.text=caption
 # Narration is continuous. Visuals finish before the measured invitation cue.
 if phase=="waiting_cue":
  var timeline=narration_time()
  if timeline>=PRACTICE_CUES[index]:
   enter_practice(lesson_serial)

func demonstrate_pin(serial:int):
 # Keep all three pieces visible. Only the model moves in the hypothetical
 # sideways illustration: ChessRules and the practice position never change.
 pin_stage="shield"
 await get_tree().create_timer(voice.wall_seconds(8.0)).timeout
 if serial!=lesson_serial or phase!="demo":return
 var rook:Node3D=app.pieces[12]
 var original:Vector3=rook.position
 feedback.text="What if it moved sideways?\nIllustration: e2 to d2 exposes your king. Illegal!"
 pin_stage="exposed"
 app._animate(rook,"walk",.7)
 pin_tween=create_tween();pin_tween.tween_property(rook,"position",app._square_pos(11),voice.wall_seconds(1.2)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
 await pin_tween.finished
 if serial!=lesson_serial or phase!="demo":return
 app._animate(rook,"idle")
 await get_tree().create_timer(voice.wall_seconds(1.4)).timeout
 if serial!=lesson_serial or phase!="demo":return
 feedback.text="Your king would be in check.\nKeep the rook on the e-file."
 pin_tween=create_tween();pin_tween.tween_property(rook,"position",original,voice.wall_seconds(1.2)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
 await pin_tween.finished
 if serial!=lesson_serial or phase!="demo":return
 pin_stage="shield"
 await get_tree().create_timer(voice.wall_seconds(1.8)).timeout
 if serial!=lesson_serial or phase!="demo":return
 pin_stage="capture"
 feedback.text="A legal escape\nCapture e8 along the e-file. Your king stays safe."
 phase="waiting_cue"
 app._animate(rook,"idle")

func style_tool(button:Button,symbol:String,caption:String):
 button.custom_minimum_size=Vector2(44,50);button.size_flags_horizontal=Control.SIZE_EXPAND_FILL;button.accessibility_name=caption;Hud.tool(button)
 var box=VBoxContainer.new();box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);box.offset_top=5;box.offset_bottom=-3;box.mouse_filter=Control.MOUSE_FILTER_IGNORE;box.add_theme_constant_override("separation",2);button.add_child(box)
 var image=TextureRect.new();image.texture=load("res://assets/ui/tutorial-"+symbol+".svg");image.custom_minimum_size=Vector2(22,22);image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;image.size_flags_horizontal=Control.SIZE_SHRINK_CENTER;image.mouse_filter=Control.MOUSE_FILTER_IGNORE;box.add_child(image);button.set_meta("image",image)
 var name=label(caption,11);name.autowrap_mode=TextServer.AUTOWRAP_OFF;name.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;name.mouse_filter=Control.MOUSE_FILTER_IGNORE;box.add_child(name);button.set_meta("caption",name)
func toolbar_button(symbol:String,caption:String,tip:String,callback:Callable)->Button:
 var button=Button.new();style_tool(button,symbol,caption);button.tooltip_text=tip;button.pressed.connect(callback);return button
func fit_board(tilt:float):
 app._refresh_render_resolution()
 var portrait=get_viewport().get_visible_rect().size.y>get_viewport().get_visible_rect().size.x
 var tangent=tan(deg_to_rad(app.camera.fov*.5))
 var d=4.69/(tangent*.94)+4.69*cos(deg_to_rad(tilt))
 if index>=16:
  var area:Vector2=app.board_container.size
  var aspect=area.y/maxf(area.x,1.0) if portrait else area.x/maxf(area.y,1.0)
  d/=clampf(aspect,.25,1.0)
 elif not portrait:d=maxf(d,13.0)
 app.camera.v_offset=0;app._set_view(0,tilt,d)
 board_v_offset=0.0
 if index>=10:return
 if portrait:
  var edge=Vector3(-4.69,0.0,4.69)
  var actual=app.camera.unproject_position(edge)*app.board_container.size/Vector2(app.viewport.size)
  var depth=-(app.camera.global_transform.affine_inverse()*edge).z
  # Reserve space for the portrait above the card without clipping rank 8.
  var far_edge:Vector2=app.camera.unproject_position(Vector3(-4.69,0,-4.69))*app.board_container.size/Vector2(app.viewport.size)
  var free:float=app.board_container.size.y-(actual.y-far_edge.y)
  var margin:=clampf(free-16.0,14.0,80.0)
  board_v_offset=(app.board_container.size.y-margin-actual.y)*2.0*depth*tangent/app.board_container.size.x
  app.camera.v_offset=board_v_offset
func enter_practice(serial:int):
 phase="practice_ready"
 var start=app.camera.position;var rotation=app.camera.quaternion;var offset=app.camera.v_offset
 fit_board(78.0)
 var destination=app.board_camera
 app.camera.position=start;app.camera.quaternion=rotation;app.camera.v_offset=offset
 set_camera_stage("board")
 await camera_shot(destination,app.board_look,.30)
 if serial!=lesson_serial or phase!="practice_ready":return
 phase="practice";shot_active=false
 app._marker(Lessons.LESSONS[index].from,app.GOLD,false)
 feedback.text=Lessons.LESSONS[index].task
