extends CanvasLayer
var app
var content: VBoxContainer
var scroll: ScrollContainer
var titles:Array[Label]=[]
var screen:="home"
var hero:Control
var hero_title:Label
var hero_subtitle:Label
var hero_controls:VBoxContainer
var veil:TextureRect
var entrance:Tween
var title_font:=FontVariation.new()
var top_back:Button
var home_wide:=false
func reveal(target:Control):
 if entrance and entrance.is_running():entrance.kill()
 content.modulate.a=1.0
 if reduced_motion:return
 target.modulate.a=.15
 entrance=create_tween()
 entrance.tween_property(target,"modulate:a",1.0,.32).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

var drift:=0.0
var reduced_motion:=false
var settings:Button
var action_buttons:Array[Button]=[]
var academy_groups:Dictionary={}
var academy_headers:Dictionary={}
var academy_open:="Know your army"
func _ready():
 layer=12
 visibility_changed.connect(sync_install_control)
 title_font.base_font=preload("res://assets/fonts/Cinzel.ttf")
 title_font.variation_opentype={"wght":700};title_font.variation_embolden=.85
 if OS.has_feature("web"):reduced_motion=bool(JavaScriptBridge.eval("window.matchMedia('(prefers-reduced-motion: reduce)').matches"))
 var root:=Control.new();root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(root)
 veil=TextureRect.new();veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);root.add_child(veil)
 var gradient:=Gradient.new();gradient.set_color(0,Color(.02,.04,.045,.97));gradient.set_color(1,Color(.02,.04,.045,0));gradient.add_point(.42,Color(.02,.04,.045,.75))
 var texture:=GradientTexture2D.new();texture.gradient=gradient;texture.fill_from=Vector2.ZERO;texture.fill_to=Vector2(1,0);veil.texture=texture
 scroll=ScrollContainer.new();scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;scroll.follow_focus=true;scroll.scroll_deadzone=8;root.add_child(scroll)
 content=VBoxContainer.new();content.size_flags_horizontal=Control.SIZE_EXPAND_FILL;content.add_theme_constant_override("separation",18);scroll.add_child(content)
 settings=corner_button("Settings",preload("res://assets/ui/settings.svg"),app._home_settings)
 top_back=corner_button("Back",preload("res://assets/ui/back.svg"),go_back)
 root.add_child(settings)
 root.add_child(top_back)
 var rail=scroll.get_v_scroll_bar()
 var channel=StyleBoxFlat.new();channel.bg_color=Color("1d32293d");channel.content_margin_left=2;channel.content_margin_right=2
 rail.add_theme_stylebox_override("scroll",channel)
 for state in ["grabber","grabber_highlight","grabber_pressed"]:
  var handle=channel.duplicate();handle.bg_color=Color("c5a161ad");handle.set_corner_radius_all(2);rail.add_theme_stylebox_override(state,handle)
 get_viewport().size_changed.connect(layout);layout();show_home()
func corner_button(label:String,icon:Texture2D,callback:Callable)->Button:
 var button=app._button("",callback)
 button.accessibility_name=label
 button.tooltip_text=label
 button.custom_minimum_size=Vector2(48,48)
 button.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
 button.icon=icon
 button.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 button.add_theme_constant_override("icon_max_width",28)
 button.draw.connect(func():
  button.draw_arc(button.size*.5,20.5,0,TAU,64,Color("ddad606b"),1,true)
 )
 for state in ["normal","hover","pressed","focus"]:
  var frame:=StyleBoxFlat.new()
  frame.set_corner_radius_all(24)
  frame.set_border_width_all(2 if state=="focus" else 1)
  frame.set_content_margin_all(0)
  frame.bg_color=Color("173e33")
  frame.border_color=Color("deb46a")
  frame.shadow_color=Color("00000088")
  frame.shadow_size=4
  frame.shadow_offset=Vector2(0,2)
  if state=="hover":
   frame.bg_color=Color("27594b");frame.border_color=Color("ffdc92")
  elif state=="pressed":
   frame.bg_color=Color("08241e");frame.shadow_size=0
  elif state=="focus":
   frame.bg_color=Color.TRANSPARENT;frame.border_color=Color("fff0b9");frame.shadow_size=0
  button.add_theme_stylebox_override(state,frame)
 return button

func sync_install_control():
 if OS.has_feature("web"):
  var in_game:=not visible or screen!="home"
  JavaScriptBridge.eval("document.body.classList.toggle('on-battlefield',"+str(in_game)+")")
func go_back():
 if screen=="computer":show_play()
 else:show_home()
func layout():
 if is_instance_valid(hero):layout_hero()
 var size:=get_viewport().get_visible_rect().size
 var narrow:=size.x<600
 for action_button in action_buttons:
  if is_instance_valid(action_button) and action_button.has_meta("action_tile"):action_button.custom_minimum_size.y=104 if size.x<380 else 88
 if is_instance_valid(settings):settings.position=Vector2(size.x-60,10)
 top_back.visible=screen!="home";top_back.position=Vector2(12,10)
 var gradient=veil.texture.gradient
 gradient.set_color(1,Color(.02,.06,.055,.87 if narrow else .74))
 gradient.set_color(2,Color(.02,.06,.055,.66 if narrow else .02))
 scroll.position=Vector2(16 if narrow else size.x*.055, maxf(68,size.y*.075))
 scroll.size=Vector2(size.x-32 if narrow else minf(490,size.x*.60),maxf(100,size.y-scroll.position.y-20))
 content.add_theme_constant_override("separation",10 if size.y<700 else 14)
 for title in titles:
  if is_instance_valid(title):title.add_theme_font_size_override("font_size",(25 if size.x<375 else 30) if narrow else 36)
func clear():
 sync_install_control()
 titles.clear();action_buttons.clear();academy_groups.clear();academy_headers.clear();scroll.scroll_vertical=0
 if is_instance_valid(hero):hero.hide()
 scroll.show();veil.show()
 if screen!="home":reveal(content)
 for child in content.get_children():content.remove_child(child);child.queue_free()
func text(value:String,size:int=18):
 var label=preload("res://scripts/bilingual_labels.gd").label(value,size) if value.contains(" (") else app._label(value,size,app.LIGHT);label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 if size>=32:
  titles.append(label)
  var font:=title_font;label.add_theme_font_override("font",font);label.add_theme_color_override("font_color",app.GOLD)
 content.add_child(label);layout()
func button(label:String,callback:Callable,icon_name:String=""):
 if icon_name=="":
  icon_name="basics"
 var b=app._button(label,callback);b.alignment=HORIZONTAL_ALIGNMENT_LEFT;b.custom_minimum_size.y=54;b.add_theme_font_size_override("font_size",17)
 b.icon=load("res://assets/ui/"+icon_name+".svg");b.add_theme_constant_override("h_separation",20);b.add_theme_constant_override("icon_max_width",30)
 b.add_theme_stylebox_override("normal",StyleBoxEmpty.new());b.add_theme_color_override("font_color",app.LIGHT);b.add_theme_color_override("font_hover_color",app.GOLD);content.add_child(b)
func show_home():
 screen="home";clear();scroll.hide();veil.hide()
 if is_instance_valid(hero):hero.queue_free()
 hero=Control.new();hero.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);get_child(0).add_child(hero);hero.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var shade=TextureRect.new();shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);shade.mouse_filter=Control.MOUSE_FILTER_IGNORE;hero.add_child(shade)
 var g=Gradient.new();g.set_color(0,Color(.012,.027,.025,.95));g.set_color(1,Color(.01,.018,.016,.96));g.add_point(.17,Color(.01,.03,.026,.64));g.add_point(.30,Color(.01,.02,.018,0));g.add_point(.67,Color(.01,.02,.018,0));g.add_point(.82,Color(.01,.02,.018,.6))
 var tex=GradientTexture2D.new();tex.gradient=g;tex.fill_from=Vector2(.5,0);tex.fill_to=Vector2(.5,1);shade.texture=tex
 hero_title=app._label("SHATRANJ",48,Color("f4d78c"));hero_title.add_theme_font_override("font",title_font);hero_title.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;hero_title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 hero_title.add_theme_color_override("font_shadow_color",Color("21190c"));hero_title.add_theme_constant_override("shadow_offset_y",3);hero_title.add_theme_constant_override("outline_size",2);hero_title.add_theme_color_override("font_outline_color",Color("38200e"));hero.add_child(hero_title)
 hero_subtitle=app._label("THE ROYAL BATTLEFIELD",15,Color("e3c991"));hero_subtitle.add_theme_font_override("font",preload("res://assets/fonts/Cinzel.ttf"));hero_subtitle.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;hero.add_child(hero_subtitle)
 hero_subtitle.add_theme_color_override("font_shadow_color",Color.BLACK)
 hero_subtitle.add_theme_constant_override("shadow_offset_y",2)
 hero_subtitle.draw.connect(draw_filigree)
 hero_controls=VBoxContainer.new();hero_controls.add_theme_constant_override("separation",12);hero.add_child(hero_controls)
 var learn=royal_button("LEARN CHESS",show_learn,"res://assets/ui/learn.svg",true);hero_controls.add_child(learn)
 var row=HBoxContainer.new();row.add_theme_constant_override("separation",12);hero_controls.add_child(row)
 row.add_child(royal_button("PLAY",show_play,"res://assets/ui/swords.svg"))
 row.add_child(royal_button("CHALLENGES",show_challenges,"res://assets/ui/target.svg"))
 get_child(0).move_child(settings,-1)
 reveal(hero)
 layout()
func royal_button(caption:String,callback:Callable,icon:String,primary:=false)->Button:
 var b=preload("res://scripts/royal_menu_button.gd").new();b.caption=caption;b.primary=primary;b.progress_count=app.academy.completed.size();b.emblem=load(icon);b.custom_minimum_size.y=94 if primary else 64;b.size_flags_horizontal=Control.SIZE_EXPAND_FILL;b.tooltip_text="Choose a lesson or continue learning" if primary else caption.capitalize();b.pressed.connect(callback);action_buttons.append(b);return b
func draw_filigree():
 var middle=Vector2(hero_subtitle.size.x*.5,hero_subtitle.size.y+8)
 var length=minf(hero_subtitle.size.x*.33,150)
 var gold=Color("f3c876")
 for side in [-1,1]:
  var start=middle+Vector2(12*side,0)
  var end=middle+Vector2(length*side,0)
  hero_subtitle.draw_polyline_colors([start,end],[gold,Color(gold,0)],1.4,true)
  hero_subtitle.draw_circle(start,1.8,gold)
 for i in 8:
  var axis=Vector2.from_angle(TAU*i/8)
  var wing=axis.orthogonal()*2.4
  hero_subtitle.draw_colored_polygon([middle,middle+axis*4-wing,middle+axis*(8 if i%2==0 else 6),middle+axis*4+wing],gold)
 hero_subtitle.draw_circle(middle,2.6,Color("125542"))

func layout_hero():
 if not is_instance_valid(hero_title):return
 var size=get_viewport().get_visible_rect().size
 home_wide=size.x>size.y*1.2
 var short_view=size.y<440
 var width=minf(size.x-28,540)
 if home_wide:width=clampf(size.x*.46,280,490)
 var center=width*.5+clampf(size.x*.055,15,98) if home_wide else size.x*.5
 var title_y=clampf(size.y*.115,12,120) if home_wide else maxf(64,size.y*.078)
 var font_size=clampi(int(width*.143),30,68)
 if short_view:
  font_size=mini(font_size,40)
  if home_wide and size.x>=510:title_y=19
  else:title_y=60
 hero_title.add_theme_font_size_override("font_size",font_size)
 hero_title.position=Vector2(center-width*.5,title_y);hero_title.size=Vector2(width,font_size*1.27)
 hero_subtitle.add_theme_font_size_override("font_size",clampi(int(width*.044),12,17))
 hero_subtitle.position=Vector2(center-width*.5,title_y+hero_title.size.y-2);hero_subtitle.size=Vector2(width,23)
 hero_subtitle.queue_redraw()
 # On phones stack the icon above its label. Short landscape screens
 # get the same layout when too narrow for the full word Challenges.
 var gap=7 if short_view else 10
 var first=72 if short_view else (84 if size.y<665 else 92)
 var stacked=not home_wide or width<380
 var secondary=(65 if stacked else 58) if short_view else (78 if stacked else 68)
 var height=first+gap+secondary
 hero_controls.add_theme_constant_override("separation",gap)
 hero_controls.get_child(0).custom_minimum_size.y=first
 var row=hero_controls.get_child(1)
 row.add_theme_constant_override("separation",gap)
 for item in row.get_children():
  item.stacked=stacked
  item.custom_minimum_size.y=secondary
  item.queue_redraw()
 var baseline=size.y-clampf(size.y*.04,12,40)
 if home_wide and size.y>550:baseline=size.y*.81
 hero_controls.position=Vector2(center-width*.5,baseline-height)
 hero_controls.size=Vector2(width,height)

func _process(delta:float):
 if not app.home_active or not visible:return
 if not reduced_motion:drift+=minf(.06,delta)
 # The orbit and lens shift are confined to the title backdrop.
 var from_center=app.board_camera-app.board_look
 var orbit=from_center.rotated(Vector3.UP,.13*sin(drift*.16))
 var eye=app.board_look+orbit*(.83 if home_wide else 1.0)
 var pan=Vector3(orbit.z,0,-orbit.x).normalized()*(-clampf(4.2*get_viewport().get_visible_rect().size.aspect()/1.9,2.8,5) if home_wide else 0.0)
 app.camera.position=eye+pan+Vector3.UP*.27*sin(drift*.19)
 app.camera.look_at(app.board_look+pan+Vector3.UP*.27)

func action(title:String,subtitle:String,callback:Callable,icon:String,primary:=false):
 var b=app._button("",callback);b.custom_minimum_size.y=110 if get_viewport().get_visible_rect().size.x<380 else 88;b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 b.add_theme_stylebox_override("normal",app._style(Color("23483ee8") if primary else Color("102326a0"),app.GOLD if primary else Color("4a5b50"),8))
 var row=HBoxContainer.new();row.mouse_filter=Control.MOUSE_FILTER_IGNORE;row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);row.offset_left=14;row.offset_right=-14;row.offset_top=10;row.offset_bottom=-10;b.add_child(row);row.add_theme_constant_override("separation",14)
 var image=TextureRect.new();image.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS;image.texture=load("res://assets/icons/"+icon.trim_prefix("piece:")+".svg" if icon.begins_with("piece:") else "res://assets/ui/"+icon+".svg");image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;image.custom_minimum_size=Vector2(32,32);image.mouse_filter=Control.MOUSE_FILTER_IGNORE;row.add_child(image)
 var words=VBoxContainer.new();words.size_flags_horizontal=Control.SIZE_EXPAND_FILL;words.mouse_filter=Control.MOUSE_FILTER_IGNORE;row.add_child(words)
 words.alignment=BoxContainer.ALIGNMENT_CENTER
 for item in [[title,21],[subtitle,14]]:
  var label:Control
  if item[1]==21:
   label=preload("res://scripts/bilingual_labels.gd").label(item[0],21)
  else:
   label=app._label(item[0],item[1],app.LIGHT);label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
  label.mouse_filter=Control.MOUSE_FILTER_IGNORE;words.add_child(label)
 b.accessibility_name=title;b.set_meta("action_tile",true);content.add_child(b);action_buttons.append(b);layout();return b
func continue_learning():
 var index:int=app.academy.next_lesson()
 app._begin_training("study" if index>=16 else "safety" if index>=10 else ("basics" if index<6 else "tactics"),index)
func confirm_new():
 var dialog:=ConfirmationDialog.new();dialog.dialog_text="Start a new match? Your current match will be replaced.";dialog.confirmed.connect(func():app._new_game();app._home_play());dialog.canceled.connect(dialog.queue_free);dialog.confirmed.connect(dialog.queue_free);add_child(dialog);dialog.popup_centered()
func show_learn():
 screen="learn";clear();text("Royal Academy",38)
 text(str(app.academy.completed.size())+" of "+str(app.academy.lesson_count())+" lessons completed",14)
 narration_selector()
 var next:int=app.academy.next_lesson()
 if app.academy.completed.size()<app.academy.lesson_count():
  var resume=academy_row("Continue learning" if not app.academy.completed.is_empty() else "Start learning",continue_learning,"learn",content)
  resume.tooltip_text=preload("res://scripts/chess_lessons.gd").LESSONS[next].title
 academy_section("Know your army","Board setup, values and stages",app.academy.STUDY_ORDER,"basics")
 academy_section("Basics","How pieces move",[0,1,2,3,4,5],"basics")
 academy_section("Intermediate","Castling, tactics and mate",[6,7,8,9],"tactics")
 academy_section("Stop Losing Pieces","Five lessons + challenge",[10,11,12,13,14,15],"tactics")
 academy_section("Advanced","Strategy & endgames",[],"opening")
 layout()
func narration_selector():
 var hud=preload("res://scripts/royal_hud.gd")
 var panel=VBoxContainer.new();panel.name="Narration";content.add_child(panel)
 var row=HBoxContainer.new();row.name="Choices";panel.add_child(row)
 row.add_theme_constant_override("separation",7)
 row.add_child(app._label("Narration",14,hud.GOLD))
 var group=ButtonGroup.new()
 for code in ["hi","gu"]:
  var choice=Button.new()
  choice.name=code
  choice.text="Hindi" if code=="hi" else "Gujarati"
  choice.accessibility_name=choice.text+" narration"
  choice.toggle_mode=true
  choice.button_group=group
  choice.button_pressed=app.academy.language==code
  choice.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
  choice.mouse_filter=Control.MOUSE_FILTER_PASS
  choice.custom_minimum_size.y=44
  choice.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  choice.add_theme_font_size_override("font_size",15)
  choice.add_theme_stylebox_override("normal",hud.surface(hud.INK,Color("947545")))
  choice.add_theme_stylebox_override("hover",hud.surface(Color("285046"),hud.GOLD))
  choice.add_theme_stylebox_override("focus",hud.surface(Color.TRANSPARENT,hud.IVORY))
  choice.add_theme_color_override("font_color",hud.IVORY)
  for state in ["pressed","hover_pressed"]:
   choice.add_theme_stylebox_override(state,hud.surface(hud.GOLD,hud.IVORY))
   choice.add_theme_color_override("font_"+state+"_color",hud.INK)
  choice.pressed.connect(app.academy.set_language.bind(code))
  row.add_child(choice)
 var note=app._label("Know your army uses your device voice. Moves, castling, pins and forks use Hinglish.",12,Color("b9ccc4"))
 note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 panel.add_child(note)
func academy_row(caption:String,callback:Callable,icon:String,parent:VBoxContainer)->Button:
 var row=Button.new();row.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS;row.text=caption;row.alignment=HORIZONTAL_ALIGNMENT_LEFT
 row.custom_minimum_size.y=52;row.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 row.mouse_filter=Control.MOUSE_FILTER_PASS;row.clip_text=true
 row.icon=load("res://assets/icons/"+icon.trim_prefix("piece:")+".svg" if icon.begins_with("piece:") else "res://assets/ui/"+icon+".svg")
 row.add_theme_constant_override("icon_max_width",22);row.add_theme_constant_override("h_separation",12)
 row.add_theme_font_override("font",preload("res://scripts/bilingual_labels.gd").FONT)
 row.add_theme_font_size_override("font_size",16)
 row.add_theme_color_override("icon_normal_color",Color("f0ce88"));row.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
 for state in ["normal","hover","pressed","focus"]:
  var style=StyleBoxFlat.new();style.bg_color=Color("285046ee") if state!="normal" else Color("102623c9")
  style.border_color=app.GOLD if state!="normal" else Color("947545")
  if icon=="learn":
   style.bg_color=Color("275f4a") if state=="normal" else Color("39785d")
   style.set_border_width_all(1);style.border_width_left=4
  elif icon.begins_with("piece:"):
   style.bg_color=Color("0b1c1ae0") if state=="normal" else Color("254637")
   style.border_width_bottom=1;style.border_color=Color("ab93613d")
  else:
   style.border_width_top=1;style.border_color=Color("b19155a6")
   if state=="normal":style.bg_color=Color("1c3832ee")
  style.content_margin_left=19 if icon.begins_with("piece:") else 10;style.content_margin_right=10;style.content_margin_top=6;style.content_margin_bottom=6
  style.set_corner_radius_all(0 if icon.begins_with("piece:") else 5);row.add_theme_stylebox_override(state,style)
 row.add_theme_color_override("font_color",app.LIGHT);row.add_theme_color_override("font_hover_color",app.GOLD)
 row.pressed.connect(callback);parent.add_child(row);action_buttons.append(row);return row
func academy_section(title:String,subtitle:String,indices:Array,icon:String):
 var group=VBoxContainer.new();group.add_theme_constant_override("separation",0);content.add_child(group)
 var header=academy_row(title,func():toggle_academy(title),icon,group)
 header.custom_minimum_size.y=64;header.text="";header.icon=null
 header.set_meta("academy_section",title);header.set_meta("subtitle",subtitle)
 var line=HBoxContainer.new();line.mouse_filter=Control.MOUSE_FILTER_IGNORE;line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 line.offset_left=10;line.offset_right=-10;line.offset_top=8;line.offset_bottom=-8;header.add_child(line)
 var words=VBoxContainer.new();words.mouse_filter=Control.MOUSE_FILTER_IGNORE;words.size_flags_horizontal=Control.SIZE_EXPAND_FILL;line.add_child(words)
 var name_label=app._label(title,18,Color("ffe6ab"));name_label.mouse_filter=Control.MOUSE_FILTER_IGNORE;words.add_child(name_label)
 var detail=app._label(subtitle+(" · Coming later" if indices.is_empty() else " · "+str(app.academy.count(indices))+"/"+str(indices.size())),12,Color("acbbb5"))
 detail.clip_text=true;detail.mouse_filter=Control.MOUSE_FILTER_IGNORE;words.add_child(detail)
 var arrow=app._label("−" if title==academy_open else "+",24,app.GOLD);arrow.mouse_filter=Control.MOUSE_FILTER_IGNORE;line.add_child(arrow)
 var divider=HSeparator.new();divider.modulate.a=.2;group.add_child(divider)
 var lessons_box=VBoxContainer.new();lessons_box.add_theme_constant_override("separation",0);group.add_child(lessons_box)
 academy_groups[title]=lessons_box;academy_headers[title]=header;header.set_meta("arrow",arrow)
 var lessons=preload("res://scripts/chess_lessons.gd")
 for index in indices:
  var role=lessons.ROLES[index]
  var caption=lessons.LESSONS[index].title.split(" · ")[1]
  var lesson_row=academy_row(caption+("  ✓" if app.academy.completed.has(index) else ""),open_lesson.bind(index),"piece:"+role,lessons_box)
  lesson_row.set_meta("lesson_index",index);lesson_row.tooltip_text=caption
 if indices.is_empty():
  var message=app._label("New lessons are coming. Practise the current lessons in Basics and Intermediate.",14,app.LIGHT)
  message.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;message.mouse_filter=Control.MOUSE_FILTER_IGNORE;lessons_box.add_child(message)
 lessons_box.visible=title==academy_open;header.set_meta("expanded",lessons_box.visible)
func toggle_academy(title:String):
 academy_open="" if academy_open==title else title
 for key in academy_groups:
  academy_groups[key].visible=key==academy_open
  academy_headers[key].get_meta("arrow").text="−" if key==academy_open else "+"
  academy_headers[key].set_meta("expanded",key==academy_open)
 # Recalculate the scroll range after nested lesson groups change visibility.
 scroll.queue_sort()
 # Keep the section just opened reachable after a long Basics list collapses.
 scroll.ensure_control_visible.call_deferred(academy_headers[title])
func open_lesson(index:int):
 app._begin_training("study" if index>=16 else "safety" if index>=10 else ("basics" if index<6 else "tactics"),index)
func stage(title:String,subtitle:String,indices:Array,first:int):
 var done:int=app.academy.count(indices)
 var next:=first
 for index in indices:
  if not app.academy.completed.has(index):next=index;break
 action(title,subtitle+" · "+str(done)+"/"+str(indices.size()),func():app._begin_training("basics" if next<6 else "tactics",next),"learn" if first==0 else "tactics")
func show_challenges():
 screen="challenges";clear();text("Tactical challenges",38);text("Keep your king safe. Find the double attack.",17)
 action("Break the pin","Free your Haathi without exposing your Raja",func():app._begin_training("tactics",7),"target")
 action("Find the fork","Attack two targets with your Ghoda",func():app._begin_training("tactics",8),"tactics")
func show_progress():
 screen="progress";clear();text("Your academy record",38)
 text(str(app.academy.xp())+" XP · "+str(app.academy.completed.size())+" of "+str(app.academy.lesson_count())+" exercises",22)
 var meter=ProgressBar.new();meter.max_value=app.academy.lesson_count();meter.value=app.academy.completed.size();meter.show_percentage=false;meter.custom_minimum_size.y=8;content.add_child(meter)
 for row in [["Recruit (पदाति) · movement",[0,1,2,3,4,5]],["Cavalry (अश्वारोही) · castling",[6]],["Warrior (योद्धा) · tactics",[7,8]],["Winning the game",[9]],["Know your army",app.academy.STUDY_ORDER],["Stop Losing Pieces",[10,11,12,13,14,15]]]:
  var count:int=app.academy.count(row[1]);text(row[0]+"  "+str(count)+"/"+str(row[1].size()),18)
 text("Achievements",22)
 for item in [["First command",app.academy.completed.size()>0],["Know your army",app.academy.count([0,1,2,3,4,5])==6],["Tactical eye",app.academy.count([7,8])==2]]:
  text(("Earned · " if item[1] else "Not yet · ")+item[0],15)
 text("Saved on this device/browser. Replaying a lesson does not duplicate XP. Clearing app data removes this record.",12)
 action("Review lessons" if app.academy.completed.size()==app.academy.lesson_count() else "Continue Learning","Return to your training ground",continue_learning,"learn",true)
func show_openings():show_learn()
func open_lessons(_category:String):show_learn()


func show_play():
 screen="play";clear();text("Play Chess",38)
 if OS.has_feature("web"):action("Play with friends","Direct invitations · private room codes",func():confirm_start(app.online.open_lobby),"swords",true)
 action("Play Computer","Choose your army and difficulty",show_computer,"engine",true)
 action("Local two-player","Share this screen with a friend",func():confirm_start(app._start_local),"players")
 if not app.game.history.is_empty():button("Continue battle",app._home_play,"play")
func confirm_start(start:Callable):
 if app.game.history.is_empty():start.call();return
 var dialog:=ConfirmationDialog.new();dialog.dialog_text="Start a new battle? This replaces your current match."
 dialog.confirmed.connect(start);dialog.confirmed.connect(dialog.queue_free);dialog.canceled.connect(dialog.queue_free);add_child(dialog);dialog.popup_centered()
func army_picker()->OptionButton:
 var choice:=OptionButton.new()
 for state in ["normal","hover","pressed","focus"]:
  var frame=app._style(Color("102923") if state=="normal" else Color("20473a"),Color("947545"))
  frame.content_margin_top=7;frame.content_margin_bottom=7
  choice.add_theme_stylebox_override(state,frame)
 choice.add_theme_color_override("font_color",Color("fff1cf"))
 choice.get_popup().add_theme_constant_override("v_separation",16)
 choice.get_popup().add_theme_stylebox_override("panel",app._style(Color("102923"),Color("ad905c")))
 return choice
func show_computer():
 screen="computer";clear();text("Play Computer",38);text("Command your army against Stockfish.",17)
 if not OS.has_feature("web"):
  text("Available on our browser app for phones and computers.",16)
  button("Open browser game",func():OS.shell_open("https://invincy.github.io/shatranj/"),"play");return
 text("Difficulty",18)
 var difficulty:=army_picker();difficulty.custom_minimum_size.y=48;difficulty.add_theme_font_size_override("font_size",20)
 for n in range(1,11):difficulty.add_item("Level "+str(n)+(" · Gentle" if n==1 else (" · Strongest" if n==10 else "")))
 difficulty.select(app.computer.level-1);content.add_child(difficulty)
 text("Your army",18)
 var side:=army_picker();side.custom_minimum_size.y=48;side.add_theme_font_size_override("font_size",18)
 side.add_item("Saffron · White · first");side.add_item("Emerald · Black · second");content.add_child(side)
 side.select(0 if app.computer.human_side=="w" else 1)
 text("Levels 1–10 adjust strength and thinking time. These are not Elo ratings. Undo returns to your turn.",14)
 action("Begin battle","Your pieces, the same cinematic battlefield",func():confirm_start(func():app._start_computer(difficulty.selected+1,"w" if side.selected==0 else "b")),"play",true)
 button("Stockfish credits",func():OS.shell_open("https://invincy.github.io/shatranj/stockfish/credits.html"),"settings")
