extends TextureRect
var app
var viewport3d:SubViewport
var stage:Node3D
var camera:Camera3D
var model:Node3D
const PREVIEW_SPEED := 0.75
var cycle:=0.0
var animal:=false
var foot_anchor_y:=0.0
var head_ceiling:=INF
func _ready():
 mouse_filter=Control.MOUSE_FILTER_IGNORE;expand_mode=TextureRect.EXPAND_IGNORE_SIZE;stretch_mode=TextureRect.STRETCH_SCALE
 viewport3d=SubViewport.new();viewport3d.own_world_3d=true;viewport3d.transparent_bg=true;viewport3d.render_target_update_mode=SubViewport.UPDATE_ALWAYS;add_child(viewport3d)
 texture=viewport3d.get_texture();texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
 resized.connect(refresh_resolution);refresh_resolution()
 stage=Node3D.new();viewport3d.add_child(stage)
 var environment=WorldEnvironment.new();environment.environment=Environment.new();environment.environment.background_mode=Environment.BG_CLEAR_COLOR;environment.environment.background_color=Color("102326");environment.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;environment.environment.ambient_light_color=Color("eadfc9");environment.environment.ambient_light_energy=.9;stage.add_child(environment)
 var key=DirectionalLight3D.new();key.rotation_degrees=Vector3(-35,-35,0);key.light_energy=1.45;stage.add_child(key)
 var fill=DirectionalLight3D.new();fill.rotation_degrees=Vector3(-15,140,0);fill.light_energy=.95;stage.add_child(fill)
 var rim=DirectionalLight3D.new();rim.rotation_degrees=Vector3(-25,170,0);rim.light_color=Color("ffd386");rim.light_energy=1.0;stage.add_child(rim)
 camera=Camera3D.new();camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.position=Vector3(3,1.0,4);stage.add_child(camera);camera.look_at(Vector3(0,1.0,0));camera.current=true
 resized.connect(frame_model);resized.connect(queue_redraw)
func refresh_resolution():
 if not viewport3d:return
 viewport3d.size=preload("res://scripts/render_quality.gd").target_size(size,app.display_density,app.graphics_quality,400000.0)
 viewport3d.msaa_3d=Viewport.MSAA_DISABLED if app.graphics_quality==0 else Viewport.MSAA_2X
func show_piece(piece:String,square:int):
 if is_instance_valid(model):stage.remove_child(model);model.queue_free()
 model=app._piece(piece,square);model.reparent(stage,false);model.position=Vector3.ZERO;model.rotation=Vector3(0,.15,0)
 var shadow=model.get_node_or_null("ContactShadow")
 if shadow:shadow.hide();shadow.set_process(false)
 animal=piece.to_lower() in ["r","b","n"]
 cycle=0;app._animate(model,"idle",.7*PREVIEW_SPEED);frame_model()
func frame_model():
 if not camera or not is_instance_valid(model):return
 camera.h_offset=0;camera.v_offset=0
 var lower=Vector2(INF,INF);var upper=Vector2(-INF,-INF)
 for mesh in model.find_children("*","MeshInstance3D",true,false):
  if not mesh.is_visible_in_tree():continue
  var bounds:AABB=mesh.get_aabb()
  for i in range(8):
   var point:Vector3=camera.global_transform.affine_inverse()*mesh.global_transform*bounds.get_endpoint(i)
   lower=lower.min(Vector2(point.x,point.y));upper=upper.max(Vector2(point.x,point.y))
 if not is_finite(lower.x):return
 var ground:float=.038-camera.position.y
 var extent=upper-lower
 camera.size=maxf((upper.y-ground)*1.12,extent.x*size.y/maxf(size.x,1.0)*1.12)
 camera.h_offset=(lower.x+upper.x)*.5
 # Shared foot line, even when a wide animal needs extra headroom.
 camera.v_offset=ground+camera.size*.46
 # Wide animals need more vertical breathing room than the infantry. Anchor
 # their full silhouette above the card while leaving the controls clear.
 if foot_anchor_y>0.0:
  position.y=foot_anchor_y-size.y*.96
  var head:Vector2=camera.unproject_position(camera.global_transform*Vector3(0,upper.y,-1))*size/Vector2(viewport3d.size)
  if is_finite(head_ceiling):position.y-=maxf(0.0,position.y+head.y-head_ceiling)
var study_mode:=false
func _process(delta:float):
 if not visible or not is_instance_valid(model):return
 if study_mode:
  cycle+=delta
  model.rotation.y=.15+.22*sin(cycle*.65)
  return
 var previous=cycle
 cycle+=delta*PREVIEW_SPEED
 if cycle>12.0:cycle=0;app._animate(model,"idle",.7*PREVIEW_SPEED)
 elif cycle>2.0 and previous<=2.0:app._animate(model,"attack",.6*PREVIEW_SPEED)
 elif cycle>5.8 and previous<=5.8:app._animate(model,"idle",.7*PREVIEW_SPEED)
 # One lightweight character, lit separately; no repeated sound over the narration.
 model.rotation.y=.15+.18*sin(cycle*.6)
