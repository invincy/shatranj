extends Node3D

const Rules = preload("res://scripts/chess_rules.gd")
const OUTLINE = preload("res://scripts/outline.gdshader")
const STONE = preload("res://scripts/stone.gdshader")
const LIVING_SURFACE = preload("res://scripts/living_surface.gdshader")
const COURT = preload("res://scripts/stone_court.gd")
const HaathiMotion = preload("res://scripts/haathi_motion.gd")
const CourtRigRepair = preload("res://scripts/court_rig_repair.gd")
const PawnPoseBridge = preload("res://scripts/pawn_pose_bridge.gd")
const CaptureCamera = preload("res://scripts/capture_camera.gd")
const PyadaMotion = preload("res://scripts/pyada_motion.gd")
const RoyalMotion = preload("res://scripts/royal_motion.gd")
const KnightMotion = preload("res://scripts/knight_motion.gd")
const DustEffects = preload("res://scripts/dust_effects.gd")
const InfantryCapture = preload("res://scripts/infantry_capture.gd")
const BattleAudio = preload("res://scripts/battle_audio.gd")
const MountedMotion = preload("res://scripts/mounted_motion.gd")
const ROLES = {"r":"haathi","b":"oont","n":"ghoda","p":"pyada","q":"rani","k":"raja"}
const NAMES = {"r":"Rook (हाथी)","b":"Bishop (ऊँट)","n":"Knight (घोड़ा)","p":"Pawn (प्यादा)","q":"Queen (रानी)","k":"King (राजा)"}
const GOLD = Color("d8ad64")
const INK = Color("0b171b")
const LIGHT = Color("ece4cf")
const MUTED = Color("94aaa9")
const JADE = Color("66c8b2")

var dust_enabled := true
var ambient_dust: Node3D
var sound: Node
var game = Rules.new()
var computer
var online
var match_badge:Label
var world: Node3D
var court: Node3D
var battlefield: Node3D
var tiles: Array[MeshInstance3D] = []
var board_frame: Array[MeshInstance3D] = []
var scene_environment: Environment
var piece_badges: Control
var theme_index := 1
var training
var academy=preload("res://scripts/academy_progress.gd").new()
var mobile_layout
var graphics_quality:=2
var display_density:=1.0
var ui_top:Control
var ui_side:Control
var ui_bottom:Control
var home_active := false
var home_menu: CanvasLayer
var game_ui: Control
var startup_intro := false
var developer_mode := false
var sidebar_tabs: TabContainer
var mode_selector: OptionButton
var badge_opacity_slider: HSlider
var theme_selector: OptionButton
var camera: Camera3D
var viewport: SubViewport
var board_container: TextureRect
var pieces: Dictionary = {}
var facing_by_square: Dictionary = {}
var assets: Dictionary = {}
var material_cache: Dictionary = {}
var stone_roles: Array[String] = []
var surface_maps: Dictionary = {}
var markers: Array = []
var selected := -1
var busy := false
var cinematic := true
var flipped := false
var ended := false
var animation_serial := 0
var active_tween: Tween
var board_camera := Vector3(0,12.0,12.85)
var board_look := Vector3(0,.65,0)
var view_yaw := 0.0
var view_tilt := 22.0
var view_distance := 14.5
var rotate_slider: HSlider
var tilt_slider: HSlider
var zoom_slider: HSlider
var orbit_dragging := false
var pan_dragging := false
var status_label: Label
var sub_label: Label
var selection_label: Label
var hint_label: Label
var move_list: RichTextLabel
var turn_label: Label
var capture_label: Label
var check_label: Label
var skip_button: Button
var promotion_panel: PanelContainer
var move_count := 0
var notation: Array[String] = []
var last_move: Dictionary = {}
var qa := false
var intro_enabled := true
var intro_active := false
var intro_serial := 0
var intro_tween: Tween
var intro_panel: PanelContainer
var intro_title: Label
var intro_subtitle: Label
var intro_progress: ProgressBar

func _ready() -> void:
	var graphics_config:=ConfigFile.new()
	if graphics_config.load("user://graphics.cfg")==OK:graphics_quality=clampi(int(graphics_config.get_value("graphics","quality",2)),0,2)
	var cinema_config:=ConfigFile.new()
	if cinema_config.load("user://cinematic.cfg")==OK:cinematic=bool(cinema_config.get_value("capture","enabled",true))
	academy.load_progress()
	ThemeDB.get_default_theme().default_font.fallbacks=[preload("res://assets/fonts/NotoSansDevanagari.ttf")]
	_configure_display()
	Engine.max_fps=30
	qa=OS.get_cmdline_user_args().has("--qa")
	sound=BattleAudio.new(); add_child(sound)
	_load_assets()
	_build_world()
	_build_ui()
	computer=preload("res://scripts/computer_player.gd").new();computer.app=self;add_child(computer)
	online=preload("res://scripts/online_player.gd").new();online.app=self;add_child(online)
	_sync_pieces()
	_update_ui()
	_change_theme(1)
	if OS.get_cmdline_user_args().has("--qa-intro"): _qa_intro_sequence()
	elif qa: _qa_sequence()
	elif OS.get_cmdline_user_args().has("--qa-walk"): _qa_walk_sequence()
	elif OS.get_cmdline_user_args().has("--qa-pyada"): _qa_pyada_sequence()
	elif OS.get_cmdline_user_args().has("--qa-portrait"): _qa_portrait_sequence()
	elif OS.get_cmdline_user_args().has("--qa-mounts"): _qa_mount_sequence()
	elif OS.get_cmdline_user_args().has("--qa-encounters"): _qa_encounters_sequence()
	elif OS.get_cmdline_user_args().has("--qa-refined-mounts"): _qa_refined_mounts_sequence()
	elif OS.get_cmdline_user_args().has("--qa-royal-arms"): _qa_royal_arms_sequence()
	elif OS.get_cmdline_user_args().has("--qa-armour"): _qa_armour_sequence()
	elif OS.get_cmdline_user_args().has("--qa-haathi-head"): _qa_haathi_head_sequence()
	elif OS.get_cmdline_user_args().has("--qa-haathi-body"): _qa_haathi_body_sequence()
	elif intro_enabled:call_deferred("_show_home")

func _show_home() -> void:
	if online and online.enabled:online.stop()
	if computer:computer.cancel()
	if intro_active:startup_intro=false;_end_intro()
	if is_instance_valid(training): training.leave()
	if busy:_skip()
	home_active=true;game_ui.hide();_clear_markers();selected=-1
	board_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_view_preset("angled")
	_responsive()
	if not is_instance_valid(home_menu):
		home_menu=preload("res://scripts/home_menu.gd").new();home_menu.app=self;add_child(home_menu)
	else:home_menu.show();home_menu.show_home()

func _home_play(play_intro := true) -> void:
	home_active=false;home_menu.hide();game_ui.show()
	board_container.anchor_right=.76;board_container.anchor_top=.09;board_container.anchor_bottom=.96
	_view_preset("front")
	mobile_layout.drawer=false;_responsive()
	if play_intro and intro_enabled and game.history.is_empty():_start_intro()

func _show_academy() -> void:
	_show_home()
	home_menu.show_learn()

func _begin_training(category:String,lesson_index := -1) -> void:
	if online and online.enabled:online.stop()
	if computer:computer.cancel()
	if busy:_skip()
	if not is_instance_valid(home_menu):_show_home()
	home_active=false;home_menu.hide();game_ui.hide()
	board_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);board_container.anchor_right=.72
	training=preload("res://scripts/board_training.gd").new();training.app=self;training.category=category;training.start_index=lesson_index;add_child(training)

func _home_settings() -> void:
	_home_play(false);sidebar_tabs.current_tab=1
	mobile_layout.drawer=true;_responsive()

func _start_intro() -> void:
	if busy or intro_active or pieces.size()!=32 or not game.history.is_empty(): return
	intro_serial+=1; var serial=intro_serial
	intro_active=true; selected=-1; _clear_markers()
	intro_panel.visible=true; intro_progress.value=0
	if is_instance_valid(mobile_layout):mobile_layout.layout()
	status_label.text="Meet the armies"
	sub_label.text="An opening procession before the first move."
	selection_label.text="The royal battlefield"
	hint_label.text="Watch the tour, or skip to begin playing."
	turn_label.text="OPENING PROCESSION"
	camera.position=Vector3(-4.4,2.9,.05)
	camera.look_at(Vector3(-2.6,1.0,3.15))
	_update_court_visibility()
	for square in [0,1,2]:
		if pieces.has(square): _animate(pieces[square],"threat",.8)
	if not await _intro_shot(serial,Vector3(-2.1,2.7,-.35),Vector3(-2.25,1.0,3.15),1.7,"The vanguard","Haathi · Ghoda · Oont — strength, speed and reach.",22): return
	for square in [3,4]:
		if pieces.has(square): _animate(pieces[square],"victory",.85)
	if not await _intro_shot(serial,Vector3(.15,2.8,-.65),Vector3(0,1.1,3.3),1.6,"The royal command","Rani, the royal archer. Raja, the heart of the army.",45): return
	for square in [5,6,7,13,14,15]:
		if pieces.has(square): _animate(pieces[square],"threat",.85)
	if not await _intro_shot(serial,Vector3(3.8,2.8,.0),Vector3(2.5,.95,3.1),1.5,"The line holds","Armoured riders and spear soldiers stand ready.",65): return
	for square in [59,60]:
		if pieces.has(square): _animate(pieces[square],"victory",.9)
	if not await _intro_shot(serial,Vector3(5.8,5.5,-.5),Vector3(0,.8,-2.9),1.4,"A worthy rival","Across the board, the Royal Blue army awaits.",82): return
	if not await _intro_shot(serial,board_camera,board_look,1.2,"The battlefield is yours","The pieces are ready. Your first move writes the story.",100): return
	_end_intro()

func _intro_shot(serial: int,position: Vector3,target: Vector3,duration: float,title: String,subtitle: String,progress: float) -> bool:
	if serial!=intro_serial or not intro_active: return false
	intro_title.text=title; intro_subtitle.text=subtitle
	intro_tween=create_tween().set_parallel(true)
	intro_tween.tween_method(_camera_blend.bind(camera.position,position,camera.quaternion,_look_quat(position,target)),0.0,1.0,duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	intro_tween.tween_property(intro_progress,"value",progress,duration)
	# A cancellable presentation never owns chess state. A timer lets a killed
	# camera tween unwind without leaving its coroutine waiting on finished.
	await get_tree().create_timer(duration).timeout
	return serial==intro_serial and intro_active

func _end_intro() -> void:
	if not intro_active: return
	intro_serial+=1; intro_active=false
	if intro_tween and intro_tween.is_running(): intro_tween.kill()
	intro_panel.visible=false
	if is_instance_valid(mobile_layout):mobile_layout.layout()
	camera.position=board_camera; camera.look_at(board_look)
	_update_court_visibility()
	_sync_pieces(); _update_ui()
	sub_label.text="Your move · choose a piece to begin." if game.history.is_empty() else "The battlefield is yours again."
	if startup_intro:
		startup_intro=false;_show_home()

func _toggle_intro(on: bool) -> void:
	intro_enabled=on
	if not on: _end_intro()

func _load_assets() -> void:
	for surface in ["hide","cloth","leather","metal","wood","skin","fur","warsteel","elephanthide"]:
		surface_maps[surface]=[load("res://assets/surfaces/"+surface+"_detail.png"),load("res://assets/surfaces/"+surface+"_normal.png")]
	assets["court_base"]=load("res://assets/court/pedestal.glb")
	for role in ROLES.values():
		for team in ["orange","green"]:
			var variant: String=team+"_"+role
			assets[variant]=load("res://assets/court/"+variant+".glb")
		assets[role]=assets["orange_"+role]
	stone_roles.append("haathi")
	stone_roles.append("pyada")

func _living_material(kind: String,black: bool) -> Material:
	var key="living:"+str(black)+":"+kind
	if material_cache.has(key): return material_cache[key]
	var material:=ShaderMaterial.new(); material.shader=LIVING_SURFACE
	# Anatomy keeps natural colours on both teams. Cloth and trim carry allegiance.
	var palette={
		"hide":["91908a","91908a","elephanthide",.88,0.0,.65,2.2],
		"horn":["9c9584","9c9584","elephanthide",.76,0.0,.25,2.0],
		"ear":["918c83","918c83","hide",.85,0.0,.35,5.0],
		"horse":["89725b","78634e","fur",.78,0.0,.25,4.0],
		"camel":["b9a080","af9576","fur",.87,0.0,.32,3.0],
		"fur":["7d6a50","75634c","fur",.96,0.0,.45,3.0],
		"warsteel":["b5b0a3","abb4aa","warsteel",.72,.48,.35,5.0],
		"mounted_warsteel":["a5b2b9","a5b2b9","warsteel",.48,.65,.14,5.0],
		"mounted_linen":["b9b19e","93a28e","cloth",.95,0.0,.16,15.0],
		"wardye":["895544","34594d","warsteel",.76,.20,.18,5.0],
		"warbrass":["bbae8d","b5bdac","warsteel",.65,.62,.15,6.0],
		"padding":["665642","394654","cloth",.98,0.0,.4,8.0],
		"skin":["c7a58b","c7a58b","skin",.57,0.0,.12,5.0],
		"cloth":["86503c","345a47","cloth",.90,0.0,.20,9.0],
		"linen":["d8cbb0","a2b9a1","cloth",.95,0.0,.30,10.0],
		"leather":["49301f","343d32","leather",.78,0.0,.40,8.0],
		"steel":["8e989e","929c91","metal",.43,.80,.12,6.0],
		"gold":["bd9345","c7c4aa","metal",.40,.80,.10,5.0],
		"ivory":["ded9ca","ded9ca","skin",.40,0.0,.05,4.0],
		"wood":["624027","483423","wood",.65,0.0,.25,5.0],
		"hair":["241c17","241c17","leather",.87,0.0,.18,8.0],
		"eye":["17130e","17130e","skin",.15,0.0,0.0,3.0],
		"gem":["227f75","a94244","skin",.18,.2,0.0,3.0],
		"queen_skin":["d9bea8","d9bea8","skin",.72,0.0,.065,6.0],
		"infantry_skin":["ccb09a","ccb09a","skin",.62,0.0,.10,6.0],
		"sclera":["aaa697","aaa697","skin",.36,0.0,0.0,3.0],
		"iris":["473522","473522","skin",.30,0.0,0.0,3.0],
		"infantry_steel":["a0a29f","929a91","metal",.53,.72,.20,7.0],
		"infantry_gold":["a79367","b9b9a1","metal",.49,.72,.15,6.0],
		"infantry_cloth":["8f503c","345d48","cloth",.90,0.0,.22,12.0],
		"infantry_linen":["c6bfae","a2b39a","cloth",.96,0.0,.36,12.0],
		"royalcloth":["813e29","245449","cloth",.72,0.0,.10,20.0],
		"pawncloth":["874634","2d5b46","cloth",.89,0.0,.18,15.0],
		"pawnlinen":["beb09a","b2baa4","cloth",.89,0.0,.12,9.0],
		"pawnsteel":["9ba6ac","9ba6ac","metal",.49,.65,.12,8.0],
		"queencloth":["843d36","285b50","cloth",.76,0.0,.10,20.0],
		"royalgold":["dfb965","dfb965","metal",.41,.78,.06,8.0],
		"royalsclera":["c9c5b7","c9c5b7","skin",.32,0.0,0.0,3.0],
		"royaliris":["302014","302014","skin",.25,0.0,0.0,3.0],
		"royallinen":["c6b596","a5b4a2","cloth",.92,0.0,.12,20.0],
	}
	var values: Array=palette.get(kind,palette.skin)
	material.set_shader_parameter("tint",Color(values[1] if black else values[0]).srgb_to_linear())
	material.set_shader_parameter("detail_map",surface_maps[values[2]][0])
	material.set_shader_parameter("normal_map",surface_maps[values[2]][1])
	material.set_shader_parameter("roughness_amount",values[3])
	material.set_shader_parameter("metal_amount",values[4])
	material.set_shader_parameter("normal_strength",values[5])
	material.set_shader_parameter("detail_scale",values[6])
	material.set_shader_parameter("royal_weave",1.0 if kind in ["royalcloth","queencloth"] else 0.0)
	material.set_shader_parameter("skin_paint_amount",1.0 if kind in ["infantry_skin","queen_skin"] else 0.0)
	material.set_shader_parameter("animal_paint_amount",1.0 if kind in ["hide","horse","camel"] else 0.0)
	material.set_shader_parameter("armour_paint_amount",1.0 if kind in ["warsteel","wardye","mounted_warsteel"] else 0.0)
	if kind=="ear":
		material.set_shader_parameter("accent",Color("a68e83").srgb_to_linear())
		material.set_shader_parameter("mottle_amount",.25)
	material_cache[key]=material; return material

func _mat(color: Color, metal := 0.0) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=color; m.metallic=metal; m.roughness=.65
	return m

func _stone(color: Color) -> ShaderMaterial:
	var mat:=ShaderMaterial.new(); mat.shader=STONE; mat.set_shader_parameter("stone_color",color)
	return mat

func _box(parent: Node3D, size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
	var ob:=MeshInstance3D.new(); var mesh:=BoxMesh.new(); mesh.size=size
	ob.mesh=mesh; ob.material_override=material; ob.position=pos; parent.add_child(ob)
	return ob

func _build_world() -> void:
	var layer:=CanvasLayer.new(); add_child(layer)
	board_container=TextureRect.new();board_container.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;board_container.stretch_mode=TextureRect.STRETCH_SCALE
	board_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board_container.anchor_right=.76; board_container.anchor_top=.09
	board_container.anchor_bottom=.96
	board_container.mouse_filter=Control.MOUSE_FILTER_PASS
	layer.add_child(board_container)
	viewport=SubViewport.new(); viewport.size=Vector2i(1094,783); viewport.own_world_3d=true
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS; viewport.msaa_3d=Viewport.MSAA_2X
	board_container.add_child(viewport)
	board_container.texture=viewport.get_texture()
	board_container.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	board_container.resized.connect(_refresh_render_resolution)
	_refresh_render_resolution()
	world=Node3D.new(); viewport.add_child(world)
	var envnode:=WorldEnvironment.new(); var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR; env.background_color=Color("080d17")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("b9c5d1"); env.ambient_light_energy=.46
	env.fog_enabled=true; env.fog_light_color=Color("29252a"); env.fog_density=.009
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	# A small sky radiance map supplies metal reflections in Compatibility.
	# The visible background remains the palace; no screen-space effects needed.
	var sky:=Sky.new(); var sky_mat:=ProceduralSkyMaterial.new()
	sky_mat.sky_top_color=Color("63798c"); sky_mat.sky_horizon_color=Color("d5c5aa")
	sky_mat.ground_bottom_color=Color("242127"); sky_mat.ground_horizon_color=Color("8b7864")
	sky.sky_material=sky_mat; sky.radiance_size=Sky.RADIANCE_SIZE_128
	env.sky=sky; env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	scene_environment=env
	envnode.environment=env; world.add_child(envnode)
	var sun:=DirectionalLight3D.new(); sun.name="BattleSun"; sun.rotation_degrees=Vector3(-52,-28,0)
	sun.light_color=Color("fff1dc"); sun.light_energy=.75; sun.shadow_enabled=true
	sun.shadow_opacity=.55
	sun.directional_shadow_max_distance=32; world.add_child(sun)
	# A soft fill reaches characters only, keeping the battlefield contrast intact.
	var piece_fill=DirectionalLight3D.new();piece_fill.name="PieceFill";piece_fill.rotation_degrees=Vector3(-28,145,0);piece_fill.light_energy=.32;piece_fill.light_color=Color("dce8f1");piece_fill.light_cull_mask=2;piece_fill.shadow_enabled=false;world.add_child(piece_fill)
	var board_key:=DirectionalLight3D.new();board_key.name="BoardKey";board_key.rotation_degrees=Vector3(-58,-28,0);board_key.light_color=Color("fff0d8");board_key.light_energy=.67;board_key.light_cull_mask=6;board_key.shadow_enabled=true;board_key.shadow_opacity=.42;board_key.directional_shadow_max_distance=20;world.add_child(board_key)
	var rim=DirectionalLight3D.new();rim.name="BoardRim";rim.rotation_degrees=Vector3(-22,145,0);rim.light_color=Color("bdd6ed");rim.light_energy=.42;rim.light_cull_mask=2;world.add_child(rim)
	_box(world,Vector3(200,.10,200),Vector3(0,-.86,0),_mat(Color("101116")))
	court=COURT.build(world)
	battlefield=preload("res://scripts/battlefield.gd").build(world); battlefield.visible=false
	board_frame.append(_box(world,Vector3(9.38,.35,9.38),Vector3(0,-.34,0),_mat(Color("100f18"),.15)))
	board_frame.append(_box(world,Vector3(9.36,.055,9.36),Vector3(0,-.15,0),_mat(Color("bb8a43"),.45)))
	board_frame.append(_box(world,Vector3(9.18,.12,9.18),Vector3(0,-.07,0),_mat(Color("241b24"),.08)))
	board_frame.append(_box(world,Vector3(8.15,.035,8.15),Vector3(0,.015,0),_mat(Color("d8ad64"),.45)))
	for x in [-4.4,4.4]:
		for z in [-4.4,4.4]:
			var corner=_box(world,Vector3(.12,.025,.12),Vector3(x,.01,z),_mat(GOLD,.5))
			corner.rotation.y=PI/4;corner.layers=5
	var pale:=_stone(Color("536376")); var dark:=_stone(Color("27313f"))
	for square in range(64):
		var tile:=MeshInstance3D.new()
		tile.mesh=preload("res://scripts/worn_tile.gd").create(square)
		tile.position=_square_pos(square)+Vector3(0,-.005,0)
		tile.material_override=pale if (square%8+square/8)%2==1 else dark
		tile.layers=5;world.add_child(tile); tiles.append(tile)
	for i in range(8):
		_board_letter("abcdefgh"[i],Vector3(i-3.5,.05,4.29))
		_board_letter(str(i+1),Vector3(-4.29,.05,3.5-i))
	camera=Camera3D.new(); world.add_child(camera); camera.position=board_camera
	camera.fov=50; camera.near=.1; camera.far=150; camera.look_at(board_look); camera.current=true
	board_container.gui_input.connect(_board_input)
	ambient_dust=DustEffects.emitter();world.add_child(ambient_dust);ambient_dust.position.y=.28
	_update_ambient_dust()

func _board_letter(value: String, pos: Vector3) -> void:
	var label:=Label3D.new(); label.text=value; label.position=pos
	label.rotation_degrees.x=-90; label.font_size=48; label.pixel_size=.004
	label.modulate=Color("f5e6c9"); label.outline_size=2;label.outline_modulate=Color("22302b");label.font_size=54; world.add_child(label)

func _square_pos(square: int) -> Vector3:
	return Vector3(square%8-3.5,.055,3.5-square/8)

func _animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer: return node
	for child in node.get_children():
		var player=_animation_player(child)
		if player: return player
	return null

func _royal_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D: return node
	for child in node.get_children():
		var found=_royal_skeleton(child)
		if found: return found
	return null

func _held_arrow(node: Node,shown: bool) -> void:
	if node is MeshInstance3D and str(node.name).begins_with("RoyalHeldArrow"): node.visible=false
	if str(node.name)=="QueenArrow":node.visible=shown
	for child in node.get_children(): _held_arrow(child,shown)

func _bow_release_point(node: Node3D) -> Vector3:
	var prop=node.get_node_or_null("QueenArrow")
	if prop:
		prop.align_arrow()
		return prop.nock_position
	var skeleton=_royal_skeleton(node)
	if skeleton:
		var bone=skeleton.find_bone("hand_l")
		if bone>=0: return skeleton.to_global(skeleton.get_bone_global_pose(bone).origin)
	return node.position+Vector3(0,.8,0)

func _tutorial_demo() -> bool:
	return is_instance_valid(training) and training.phase=="demo"

func _presentation_speed() -> float:
	if _tutorial_demo():return .9
	return .45 if is_instance_valid(training) else .75

func _presentation_tween() -> Tween:
	return create_tween().set_speed_scale(_presentation_speed())

func _animate(node: Node3D, clip: String, speed := 1.0, blend := .12) -> void:
	if str(node.get_meta("piece","")).to_lower()=="q":_held_arrow(node,clip in ["attack","threat"])
	if node.get_parent()==world and clip!="idle":speed*=_presentation_speed()
	var player=_animation_player(node)
	if not player: return
	for name in player.get_animation_list():
		if str(name).to_lower().ends_with(clip):
			if clip in ["idle","walk"]: player.get_animation(name).loop_mode=Animation.LOOP_LINEAR
			player.play(name,blend,speed); return

func _freeze_piece(node: Node3D) -> void:
	# A paused blend preserves the previous attack pose forever. Snap to idle
	# before pausing so travel, capture cleanup and portraits start intact.
	_animate(node,"idle",1.0,0.0)
	var player=_animation_player(node)
	if player:
		player.advance(0.0)
		player.seek(0.0,true)
		player.pause()

func _travel(tween: Tween, node: Node3D, target: Vector3, duration: float) -> void:
	if node.position.distance_to(target)<.001:return
	_freeze_piece(node)
	var delta=target-node.position
	var knight=str(node.get_meta("piece","")).to_lower()=="n"
	var legal_l=(is_equal_approx(absf(delta.x),2.0) and is_equal_approx(absf(delta.z),1.0)) or (is_equal_approx(absf(delta.x),1.0) and is_equal_approx(absf(delta.z),2.0))
	if knight and (legal_l or node.has_meta("knight_board_target")):
		var board_target:Vector3=node.get_meta("knight_board_target",target)
		if node.has_meta("knight_board_target"):node.remove_meta("knight_board_target")
		var state=KnightMotion.travel_state(node,target,board_target,2.0,2.2)
		tween.tween_method(KnightMotion.travel_frame.bind(node,state),0.0,state.duration,state.duration)
		return
	var heading=target-node.position
	var yaw=node.rotation.y+wrapf(atan2(heading.x,heading.z)-node.rotation.y,-PI,PI)
	# The entire sculpture and pedestal move together, with no gait or jump.
	node.set_meta("motion_phase","sliding")
	tween.tween_property(node,"position",target,duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.parallel().tween_property(node,"rotation:y",yaw,minf(duration,.22)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _travel_frame(elapsed: float,node: Node3D,state: Dictionary,frame: Callable) -> void:
	frame.call(elapsed,node,state)
	if state.has("pawn_initial_pose"):PawnPoseBridge.blend(node,state.pawn_initial_pose,elapsed)
	if state.has("corner"):
		var base=node.get_node_or_null("CourtPedestal") as Node3D
		if base: base.global_position.y=_square_pos(0).y+.038
	if state.has("corner") and node.has_meta("jump_victim"):
		var victim=node.get_meta("jump_victim") as Node3D
		var phase=elapsed/state.duration
		if phase>.40:
			var rig: Dictionary=state.rig
			var pose: Transform3D=rig.skeleton.get_bone_global_pose(rig.bones.weapon)
			var wind=HaathiMotion.smooth((phase-.40)/.15)
			var cut=HaathiMotion.smooth((phase-.56)/.16)
			var settle=HaathiMotion.smooth((phase-.72)/.20)
			pose.basis=Basis(Vector3.RIGHT,-.14*wind+.49*cut-.35*settle)*pose.basis
			rig.skeleton.set_bone_global_pose(rig.bones.weapon,pose)
		if is_instance_valid(victim) and victim.visible and phase>=.66:
			var recoil=clampf((phase-.66)/.17,0.0,1.0)
			var direction: Vector3=(state.target-state.start).normalized()
			victim.position=state.target+direction*.22*recoil
			victim.rotation.x=.30*recoil
			victim.scale=Vector3.ONE*(1.0-.98*HaathiMotion.smooth(recoil))
			if not state.has("strike_played"):
				state.strike_played=true
				_victim_hit(victim)
				_blade_impact(_capture_target(victim))
			if recoil>=1.0:
				victim.hide()
		if phase>=.99: node.remove_meta("jump_victim")
	var role=str(node.get_meta("piece","")).to_lower()
	if elapsed>=state.duration-.0001: _animate(node,"idle")
	var stride=RoyalMotion.STRIDE if role in ["q","k"] else (HaathiMotion.STRIDE if role=="r" else (PyadaMotion.STRIDE if role=="p" else .42*.78))
	var distance: float=state.start.distance_to(node.position)
	var step=int(state.get("footfalls",0)) if role in ["q","k"] or state.has("corner") else int(distance/(stride/2.0))
	if step>int(state.get("sound_step",0)):
		state.sound_step=step
		sound.play("elephant" if role=="r" else ("hoof" if role in ["n","b"] else "foot"))
		# Small, bounded ground puffs accent weight without obscuring squares.
		if role=="r" and step%2==0: _dust_burst(node.position,false)
		elif state.has("corner") and step==1: _dust_burst(node.position,false)

func _royal_aim_turn(p: float,node: Node3D,yaw: float,angle: float) -> void:
	RoyalMotion.turn_frame(p,node,yaw,angle)
	var count=int(node.get_meta("footfalls",0))
	if count>int(node.get_meta("turn_sound_step",0)):
		node.set_meta("turn_sound_step",count);sound.play("foot")

func _travel_time(node: Node3D, target: Vector3, _quick: float) -> float:
	return clampf(node.position.distance_to(target)/5.0,.16,.75)

func _recolor(node: Node, black: bool, role: String) -> void:
	if node is MeshInstance3D:
		node.layers=3
		for surface in range(node.mesh.get_surface_count()):
			var mat=node.mesh.surface_get_material(surface)
			if mat is StandardMaterial3D:
				var name=mat.resource_name
				var kind="skin"
				if name.begins_with("Living"): kind=name.trim_prefix("Living").split(".")[0].to_lower()
				elif name.begins_with("Gold") or name.begins_with("AntiqueGold"): kind="gold"
				elif name.begins_with("Steel") or name.begins_with("Army"): kind="steel"
				elif name.begins_with("Gem"): kind="gem"
				elif name.begins_with("Cloth"): kind="cloth"
				elif name.begins_with("Dark"): kind="hair"
				elif name.begins_with("Leather") or name.begins_with("Base"): kind="leather"
				elif name.begins_with("Animal"): kind="hide" if role=="haathi" else "horse"
				elif name.begins_with("Mountskin"): kind="camel"
				elif name.begins_with("Ivory"): kind="ivory"
				if role in ["pyada","ghoda","oont"] and kind in ["skin","steel","gold","cloth","linen"]: kind="infantry_"+kind
				if role in ["ghoda","oont"]:
					if kind=="warsteel": kind="mounted_warsteel"
					elif kind=="infantry_linen": kind="mounted_linen"
				if role in ["rani","raja"]:
					if kind in ["skin","gold"]: kind="infantry_"+kind
					elif kind=="cloth": kind="royalcloth"
					elif kind=="linen": kind="royallinen"
					elif kind=="warsteel": kind="mounted_warsteel"
				if role=="pyada" and kind=="infantry_cloth":kind="pawncloth"
				if role=="pyada" and kind=="infantry_steel":kind="pawnsteel"
				if role=="pyada" and kind=="infantry_linen":kind="pawnlinen"
				if role=="rani" and kind=="infantry_skin": kind="queen_skin"
				if role=="rani" and kind=="royalcloth": kind="queencloth"
				if role in ["rani","raja"]:
					if kind in ["mounted_warsteel","infantry_gold"]:kind="royalgold"
					elif kind=="sclera":kind="royalsclera"
					elif kind=="iris":kind="royaliris"
				node.set_surface_override_material(surface,_living_material(kind,black))
	for child in node.get_children(): _recolor(child,black,role)

var court_materials: Dictionary = {}
func _light_court_meshes(node: Node,blue := false) -> void:
	if node is MeshInstance3D:
		node.layers=3
		for surface in node.mesh.get_surface_count():
			var original=node.get_active_material(surface)
			if not original is StandardMaterial3D:continue
			var key=str(original.get_instance_id())+":"+str(blue)
			if not court_materials.has(key):
				var material=original.duplicate() as StandardMaterial3D
				# Painted cloth and skin reflect light; they must not glow in shadow.
				material.emission_enabled=false
				material.albedo_color*=Color(.92,.92,.92,1.0)
				if blue and original.albedo_texture:
					var…14618 tokens truncated… in Blender. Rani face and upper hair adapted from the user-provided ChessPieces sculpt.\nOriginal hide, cloth, leather and metal surfaces.\nOriginal foley; animal calls: BigSoundBank, Wikimedia Commons and OpenGameArt (public domain / CC0). See AUDIO_CREDITS.txt.\nBuilt with Godot Engine, distributed under the MIT license.\nGodot copyright and license: https://godotengine.org/license/\n\nVersion 1.1 · Local two-player chess."
	add_child(dialog); dialog.popup_centered(Vector2i(560,240)); dialog.confirmed.connect(dialog.queue_free)

func _set_graphics_quality(value:int) -> void:
	graphics_quality=clampi(value,0,2)
	var config:=ConfigFile.new();config.set_value("graphics","quality",graphics_quality);config.save("user://graphics.cfg")
	_refresh_render_resolution()
	if is_instance_valid(training) and is_instance_valid(training.portrait_view):training.portrait_view.refresh_resolution()

func _refresh_render_resolution() -> void:
	if not is_instance_valid(viewport) or not is_instance_valid(board_container):return
	var target=preload("res://scripts/render_quality.gd").target_size(board_container.size,display_density,graphics_quality)
	if viewport.size!=target:viewport.size=target
	viewport.msaa_3d=Viewport.MSAA_DISABLED if graphics_quality==0 else (Viewport.MSAA_4X if graphics_quality==2 else Viewport.MSAA_2X)

func _configure_display() -> bool:
	var target:=Vector2i.ZERO
	if OS.has_feature("web"):
		display_density=maxf(1.0,float(JavaScriptBridge.eval("window.devicePixelRatio || 1")))
		var dimensions=JavaScriptBridge.eval("[window.innerWidth,window.innerHeight].join(',')")
		if dimensions is String:
			var parts=dimensions.split(",")
			if parts.size()==2:target=Vector2i(int(parts[0]),int(parts[1]))
	elif OS.has_feature("android"):
		var density:=maxf(1.0,DisplayServer.screen_get_dpi()/160.0)
		display_density=density
		target=Vector2i(Vector2(get_window().size)/density)
	if target.x>0 and target.y>0 and get_window().content_scale_size!=target:
		get_window().content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		get_window().content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
		get_window().content_scale_size=target
		return true
	return false

func _responsive() -> void:
	if _configure_display():call_deferred("_responsive");return
	if is_instance_valid(mobile_layout):mobile_layout.layout()
	if is_instance_valid(training):training.layout()
	if is_instance_valid(home_menu):home_menu.layout()
	_refresh_render_resolution()


func _qa_sequence() -> void:
	await get_tree().create_timer(2).timeout
	get_viewport().get_texture().get_image().save_png("user://board.png")
	_new_game(true)
	await get_tree().create_timer(.4).timeout
	get_viewport().get_texture().get_image().save_png("user://stone-encounter.png")
	_make_move(11,14)
	await get_tree().create_timer(3.6).timeout
	get_viewport().get_texture().get_image().save_png("user://capture_contact.png")
	await get_tree().create_timer(.45).timeout
	get_viewport().get_texture().get_image().save_png("user://capture.png")
	await get_tree().create_timer(.5).timeout
	get_viewport().get_texture().get_image().save_png("user://capture_release.png")
	for i in range(100):
		if not busy: break
		await get_tree().create_timer(.1).timeout
	get_viewport().get_texture().get_image().save_png("user://capture_complete.png")
	print("QA_CAPTURE_COMPLETE ",game.fen()," busy=",busy," models=",assets.size())
	get_tree().quit()

func _qa_walk_sequence() -> void:
	await get_tree().create_timer(.5).timeout
	_walk_study()
	for i in range(8):
		await get_tree().create_timer(.38).timeout
		get_viewport().get_texture().get_image().save_png("user://walk-%02d.png" % i)
	for i in range(80):
		if not busy: break
		await get_tree().create_timer(.1).timeout
	get_viewport().get_texture().get_image().save_png("user://walk_complete.png")
	print("QA_WALK_COMPLETE busy=",busy," moves=",game.history.size()," rook_g2=",game.board[14]=="R")
	get_tree().quit()

func _qa_intro_sequence() -> void:
	_start_intro()
	await get_tree().create_timer(1.0).timeout
	get_viewport().get_texture().get_image().save_png("user://intro-vanguard.png")
	await get_tree().create_timer(2.1).timeout
	get_viewport().get_texture().get_image().save_png("user://intro-royals.png")
	await get_tree().create_timer(5.0).timeout
	get_viewport().get_texture().get_image().save_png("user://intro-complete.png")
	print("QA_INTRO_COMPLETE active=",intro_active," moves=",game.history.size()," camera=",camera.position.is_equal_approx(board_camera))
	get_tree().quit()

func _qa_pyada_sequence() -> void:
	await get_tree().create_timer(.5).timeout
	_pyada_study()
	await get_tree().create_timer(.3).timeout
	get_viewport().get_texture().get_image().save_png("user://pyada-study.png")
	_make_move(11,20)
	for i in range(10):
		await get_tree().create_timer(.23).timeout
		get_viewport().get_texture().get_image().save_png("user://pyada-attack-%02d.png" % i)
	for i in range(100):
		if not busy: break
		await get_tree().create_timer(.1).timeout
	get_viewport().get_texture().get_image().save_png("user://pyada-capture-complete.png")
	print("QA_PYADA_CAPTURE_COMPLETE busy=",busy," pawn_e3=",game.board[20]=="P")
	_pyada_study()
	_make_move(11,19)
	for i in range(6):
		await get_tree().create_timer(.25).timeout
		get_viewport().get_texture().get_image().save_png("user://pyada-walk-%02d.png" % i)
	for i in range(60):
		if not busy: break
		await get_tree().create_timer(.1).timeout
	print("QA_PYADA_WALK_COMPLETE busy=",busy," pawn_d3=",game.board[19]=="P")
	get_tree().quit()

func _qa_portrait_sequence() -> void:
	await get_tree().create_timer(.5).timeout
	_pyada_portrait()
	await get_tree().create_timer(.5).timeout
	get_viewport().get_texture().get_image().save_png("user://pyada-portrait-front.png")
	pieces[11].rotation.y=.55
	await get_tree().create_timer(.4).timeout
	get_viewport().get_texture().get_image().save_png("user://pyada-portrait-profile.png")
	pieces[11].rotation.y=-.65
	await get_tree().create_timer(.4).timeout
	get_viewport().get_texture().get_image().save_png("user://pyada-portrait-other.png")
	print("QA_PORTRAIT_COMPLETE pieces=",pieces.size()," moves=",game.history.size())
	get_tree().quit()

func _qa_mount_sequence() -> void:
	await get_tree().create_timer(.5).timeout
	_mounted_study()
	await get_tree().create_timer(.5).timeout
	get_viewport().get_texture().get_image().save_png("user://royal-mounts-12.png")
	for square in [9,11,13]:
		var focus=_square_pos(square)+Vector3(0,.90,0)
		camera.position=focus+Vector3(1.7,.5,2.3); camera.look_at(focus); _update_court_visibility()
		await get_tree().create_timer(.4).timeout
		get_viewport().get_texture().get_image().save_png("user://mount-%s-12.png" % square)
	for move in [Vector2i(11,28),Vector2i(13,34)]:
		_mounted_study(); _make_move(move.x,move.y)
		await get_tree().create_timer(.8).timeout
		get_viewport().get_texture().get_image().save_png("user://mount-walk-%s-12.png" % move.x)
		for i in range(100):
			if not busy: break
			await get_tree().create_timer(.1).timeout
		print("QA_MOUNT_MOVE ",move," busy=",busy," destination=",game.board[move.y])
	print("QA_MOUNTS_COMPLETE")
	get_tree().quit()

func _qa_refined_mounts_sequence() -> void:
	await get_tree().create_timer(.5).timeout
	for role in ["n","b","p","q","k"]:
		for black in [false,true]:
			_mount_portrait(role,black)
			await get_tree().create_timer(.3).timeout; await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("user://mount-%s-%s-19.png" % [role,str(black)])
		_mount_portrait(role)
		var focus: Vector3=pieces[11].to_global(Vector3(0,1.08 if role=="b" else 1.00,.38))
		camera.position=focus+Vector3(.80,.19,1.25); camera.look_at(focus); _update_court_visibility()
		await get_tree().create_timer(.2).timeout; await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://mount-%s-face-19.png" % role)
	print("QA_REFINED_MOUNTS_COMPLETE")
	for role in ["q","k"]:
		_mount_portrait(role)
		var player=_animation_player(pieces[11])
		for clip in ["idle","walk","attack","threat","defeat","victory"]:
			_animate(pieces[11],clip)
			player.advance(.15)
			player.seek(player.current_animation_length*.45,true)
			player.pause()
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("user://royal-%s-%s-19.png" % [role,clip])
			print("QA_ROYAL_CLIP ",role," ",clip," duration=",player.current_animation_length)
	print("QA_ROYAL_CLIPS_COMPLETE")
	await _qa_encounters_sequence()

func _qa_royal_arms_sequence() -> void:
	await get_tree().create_timer(.5).timeout
	for role in ["q","k"]:
		_mount_portrait(role)
		var player=_animation_player(pieces[11])
		for phase in [.0,.25,.46,.50,.56,.72,1.0]:
			_animate(pieces[11],"attack")
			player.advance(.15)
			player.seek(player.current_animation_length*phase,true); player.pause()
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("user://arms-%s-%s-19.png" % [role,str(phase)])
			print("QA_ROYAL_ARM_POSE ",role," phase=",phase)
		_new_game(true)
		game=Rules.new("7k/8/8/8/3p4/8/3Q4/K7 w - - 0 1" if role=="q" else "7k/8/8/8/8/3p4/3K4/8 w - - 0 1")
		_sync_pieces(); _update_ui(); cinematic=true
		_make_move(11,27 if role=="q" else 19)
		await get_tree().create_timer(1.55).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://royal-capture-%s-19.png" % role)
		for i in range(100):
			if not busy: break
			await get_tree().create_timer(.1).timeout
		print("QA_ROYAL_CAPTURE_COMPLETE ",role," busy=",busy," pieces=",pieces.size()," moves=",game.history.size())
	print("QA_ROYAL_ARMS_COMPLETE")
	get_tree().quit()

func _qa_encounters_sequence() -> void:
	await get_tree().create_timer(.5).timeout
	for role in ["n","b"]:
		_encounter_study(role)
		var a=11 if role=="n" else 13
		var b=28 if role=="n" else 34
		var attacker: Node3D=pieces[a]; var victim: Node3D=pieces[b]
		var direction=(victim.position-attacker.position).normalized()
		attacker.position=MountedMotion.staging(attacker,victim,direction)
		attacker.rotation.y=atan2(direction.x,direction.z)
		var facing=attacker.position-victim.position
		victim.rotation.y=atan2(facing.x,facing.z)
		var focus=(attacker.position+victim.position)*.5+Vector3(0,.95,0)
		camera.position=MountedMotion.encounter_camera(focus,direction)
		camera.look_at(focus); _update_court_visibility(); _clear_markers()
		var state=MountedMotion.capture_state(attacker,victim,direction)
		for t in [.25,.44,.70,1.0]:
			MountedMotion.capture_frame(t,attacker,victim,state)
			await get_tree().create_timer(.12).timeout
			print("QA_RENDER_POSE ",role," t=",t," tip=",MountedMotion.blade_tip(state.rig,state.tip_local)," target=",state.target)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("user://encounter-%s-%s-15.png" % [role,str(t)])
		print("QA_BLADE_CONTACT ",role," error=",state.contact_error)
		assert(state.contact_error<.025)
		_encounter_study(role); _make_move(a,b)
		var recorded=false
		for i in range(240):
			if not busy: break
			if not recorded and pieces[a].get_meta("capture_phase","")=="contact":
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("user://encounter-%s-live-15.png" % role)
				recorded=true
			await get_tree().create_timer(.025).timeout
		assert(not busy and pieces.size()==3 and game.history.size()==1)
		assert(camera.position.is_equal_approx(board_camera))
		print("QA_ENCOUNTER_COMPLETE ",role," pieces=",pieces.size()," moves=",game.history.size())
		await get_tree().create_timer(.1).timeout
		get_viewport().get_texture().get_image().save_png("user://encounter-%s-board-15.png" % role)
	print("QA_ENCOUNTERS_COMPLETE")
	get_tree().quit()

func _qa_armour_sequence() -> void:
	await get_tree().create_timer(.5).timeout
	_armour_study()
	await get_tree().create_timer(.5).timeout
	get_viewport().get_texture().get_image().save_png("user://armour-teams-12.png")
	for square in [25,27,29]:
		var focus=_square_pos(square)+Vector3(0,.95,0)
		camera.position=focus+Vector3(1.6,.5,2.6); camera.look_at(focus); _update_court_visibility()
		await get_tree().create_timer(.4).timeout
		get_viewport().get_texture().get_image().save_png("user://emerald-%s-12.png" % square)
	print("QA_ARMOUR_COMPLETE pieces=",pieces.size()," moves=",game.history.size())
	get_tree().quit()

func _qa_haathi_head_sequence() -> void:
	await get_tree().create_timer(.5).timeout
	_haathi_portrait()
	await get_tree().create_timer(.5).timeout
	get_viewport().get_texture().get_image().save_png("user://haathi-portrait-14.png")
	var focus=_square_pos(11)+Vector3(0,1.12,0)
	for angle in [0.0,1.15]:
		pieces[11].rotation.y=angle
		camera.position=focus+Vector3(.1,.12,1.65); camera.look_at(focus); _update_court_visibility()
		await get_tree().create_timer(.4).timeout
		get_viewport().get_texture().get_image().save_png("user://haathi-head-%s-14.png" % str(angle))
	_haathi_face()
	await get_tree().create_timer(.4).timeout
	get_viewport().get_texture().get_image().save_png("user://haathi-face-14.png")
	_haathi_portrait()
	_make_move(11,27)
	for i in range(100):
		if not busy: break
		await get_tree().create_timer(.1).timeout
	assert(not busy and game.board[27]=="R")
	print("QA_HAATHI_HEAD_COMPLETE pieces=",pieces.size()," moves=",game.history.size())
	get_tree().quit()

func _qa_haathi_body_sequence() -> void:
	await get_tree().create_timer(.5).timeout
	_haathi_portrait()
	await get_tree().create_timer(.5).timeout
	get_viewport().get_texture().get_image().save_png("user://haathi-body-14.png")
	var focus=_square_pos(11)+Vector3(0,.97,0)
	for angle in [1.3,2.8]:
		pieces[11].rotation.y=angle
		camera.position=focus+Vector3(.1,.28,2.95); camera.look_at(focus); _update_court_visibility()
		await get_tree().create_timer(.4).timeout
		get_viewport().get_texture().get_image().save_png("user://haathi-body-%s-14.png" % str(angle))
	_walk_study()
	for i in range(6):
		await get_tree().create_timer(.50).timeout
		get_viewport().get_texture().get_image().save_png("user://haathi-walk-%s-14.png" % str(i))
	for i in range(100):
		if not busy: break
		await get_tree().create_timer(.1).timeout
	assert(not busy and game.board[14]=="R")
	print("QA_HAATHI_BODY_COMPLETE pieces=",pieces.size()," moves=",game.history.size())
	get_tree().quit()

func _knight_study() -> void:
	_new_game(false)
	_end_intro()
	_make_move(1,18)


func _start_computer(level:int,side:String) -> void:
	computer.cancel();computer.enabled=true;computer.level=level;computer.human_side=side
	flipped=side=="b"
	_new_game();_home_play()

func _start_local() -> void:
	computer.cancel();computer.enabled=false
	_new_game();_home_play()


func _save_capture_cinematic(on:bool)->void:
	cinematic=on
	var cfg:=ConfigFile.new()
	cfg.set_value("capture","enabled",on)
	cfg.save("user://cinematic.cfg")
