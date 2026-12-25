extends Node
var app
var compact:=false
var drawer:=false
var bar:HBoxContainer
var status:Label
var capture_skip:Button
var controls:Button
var home_button:Button
const Hud=preload("res://scripts/royal_hud.gd")
func _ready():
 bar=HBoxContainer.new();bar.add_theme_constant_override("separation",4);app.game_ui.add_child(bar)
 bar.draw.connect(Hud.rail.bind(bar));bar.sort_children.connect(bar.queue_redraw)
 for item in [["Home","home",app._show_home],["Menu","menu",toggle],["Flip","flip",app._flip],["Zoom out","out",zoom.bind(1.5)],["Zoom in","in",zoom.bind(-1.5)]]:
  var button=Button.new()
  button.pressed.connect(item[2]);button.tooltip_text=item[0];button.accessibility_name=item[0]
  button.custom_minimum_size=Vector2(48,52);button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  Hud.tool(button);button.draw.connect(Hud.match_icon.bind(button,item[1]));bar.add_child(button)
  var caption=app._label(item[0],11,Hud.IVORY)
  button.add_child(caption);caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE);caption.offset_top=-23;caption.offset_bottom=-5
  if item[1]=="menu":controls=button
  if item[1]=="home":home_button=button
 status=app._label("",17,app.GOLD)
 status.add_theme_font_override("font",preload("res://scripts/bilingual_labels.gd").FONT)
 status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;status.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;status.draw.connect(Hud.turn_band.bind(status))
 app.game_ui.add_child(status)
 capture_skip=app._button("Skip animation",app._skip)
 capture_skip.name="SkipCapture"
 capture_skip.add_theme_stylebox_override("normal",Hud.surface(Hud.INK,Hud.GOLD))
 capture_skip.add_theme_color_override("font_color",Hud.IVORY)
 capture_skip.hide();app.game_ui.add_child(capture_skip)
 layout()
func toggle():drawer=not drawer;layout()
func zoom(amount:float):app._set_view(app.view_yaw,app.view_tilt,app.view_distance+amount)
func rect(control:Control,position:Vector2,size:Vector2):
 control.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT);control.position=position;control.size=size
func motion_caption()->String:
 var move:Dictionary=app.last_move
 if move.is_empty():return ""
 var role:String=app.NAMES[str(move.piece).to_lower()].get_slice(" (",0)
 var separator:=" × " if move.captured!="" else " → "
 return role+"   "+app.Rules.square_name(move.from)+separator+app.Rules.square_name(move.to)

func refresh():
 if not status:return
 # ChessRules commits before the first tween. During the move, read the
 # moving side from the record and reveal the outcome only on landing.
 var moving:bool=app.busy and not app.last_move.is_empty()
 var match_active:bool=compact and not app.intro_active and not app.home_active and not is_instance_valid(app.training)
 capture_skip.visible=match_active and not drawer and moving and app.last_move.captured!=""
 bar.visible=match_active and not capture_skip.visible
 status.visible=match_active
 var saffron:bool=app.game.turn=="w"
 var draw:=false
 if moving:
  saffron=app.Rules.side(app.last_move.piece)=="w"
  status.text=motion_caption()
 else:
  var outcome:String=app.game.outcome()
  if outcome=="checkmate":
   saffron=not saffron
   status.text=("Saffron" if saffron else "Emerald")+" wins · Checkmate"
  elif outcome!="":
   draw=true
   var reason:String={"insufficient":"Insufficient material","fivefold":"Fivefold repetition","seventy_five_move":"75-move rule"}.get(outcome,outcome.capitalize())
   status.text="Draw · "+reason
  elif app.selected>=0 and app.game.board[app.selected]!="":
   status.text=app.NAMES[str(app.game.board[app.selected]).to_lower()]+" · "+app.Rules.square_name(app.selected)+" · Choose a square"
  else:
   status.text=("Saffron" if saffron else "Emerald")+" to move"+(" · CHECK" if app.game.in_check() else "")
 status.add_theme_color_override("font_color",Hud.IVORY if draw else (Color("ffbc68") if saffron else Hud.JADE))
 status.queue_redraw()
func layout():
 if not is_instance_valid(app.ui_side):return
 var size:Vector2=app.get_viewport().get_visible_rect().size
 compact=size.x<1000 or size.y<600 or OS.has_feature("android")
 var safe_top:=0.0;var safe_bottom:=0.0
 if OS.has_feature("android"):
  var safe:=DisplayServer.get_display_safe_area();var physical:=DisplayServer.screen_get_size()
  if physical.y>0 and safe.size.y>0:
   safe_top=maxf(0,safe.position.y)*size.y/physical.y
   safe_bottom=maxf(0,physical.y-safe.end.y)*size.y/physical.y
 var portrait:=size.y>size.x
 app.camera.keep_aspect=Camera3D.KEEP_WIDTH if portrait and not app.home_active else Camera3D.KEEP_HEIGHT
 app.ui_top.visible=not compact;app.ui_bottom.visible=not compact
 app.ui_side.visible=not compact or drawer
 if compact:
  rect(status,Vector2(10,safe_top),Vector2(size.x-20,54))
  status.add_theme_font_size_override("font_size",14 if size.x<380 or (app.online and app.online.enabled) else 17)
  controls.get_child(0).text="Close" if drawer else "Menu"
  controls.tooltip_text="Close controls" if drawer else "Game controls"
  rect(bar,Vector2(10,size.y-66-safe_bottom),Vector2(size.x-20,54))
  var skip_width:=minf(size.x-20,206)
  rect(capture_skip,Vector2((size.x-skip_width)*.5,size.y-65-safe_bottom),Vector2(skip_width,52))
  var sheet_width:float=size.x-20 if portrait else minf(460,size.x*.6)
  rect(app.ui_side,Vector2(size.x-sheet_width-10,58+safe_top),Vector2(sheet_width,size.y-134-safe_top-safe_bottom))
  if not app.home_active and not is_instance_valid(app.training):rect(app.board_container,Vector2(0,55+safe_top),Vector2(size.x,size.y-127-safe_top-safe_bottom))
  app.mode_selector.visible=false
 else:
  app.mode_selector.visible=true
  app.ui_side.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);app.ui_side.anchor_left=.755;app.ui_side.offset_right=-26;app.ui_side.offset_top=108;app.ui_side.offset_bottom=-42
  if not app.home_active and not is_instance_valid(app.training):
   app.board_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);app.board_container.anchor_right=.76;app.board_container.anchor_top=.09;app.board_container.anchor_bottom=.96
 if app.home_active:app.board_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 app.piece_badges.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT);app.piece_badges.position=app.board_container.position;app.piece_badges.size=app.board_container.size
 var intro_width:=minf(size.x-24,560.0)
 rect(app.intro_panel,Vector2(12,size.y-190-safe_bottom),Vector2(intro_width,0))
 refresh()
