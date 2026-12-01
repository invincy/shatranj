extends Node3D
## Small transparent sprites avoid particle-instancing differences in Compatibility.
var emitting:=true
var burst:=false
var scale_amount_max:=.45
var motes: Array=[]
var elapsed:=0.0
static func emitter(is_burst := false) -> Node3D:
 var script=load("res://scripts/dust_effects.gd")
 var node=script.new();node.burst=is_burst;return node
func _ready() -> void:
 var tex=GradientTexture2D.new();tex.width=32;tex.height=32;tex.fill=GradientTexture2D.FILL_RADIAL
 tex.fill_from=Vector2(.5,.5);tex.fill_to=Vector2(1,.5)
 var gradient=Gradient.new();gradient.set_color(0,Color.WHITE);gradient.set_color(1,Color(1,1,1,0));tex.gradient=gradient
 var rng=RandomNumberGenerator.new();rng.seed=2701
 for i in range(12 if burst else 36):
  var sprite=Sprite3D.new();sprite.texture=tex;sprite.pixel_size=.025
  sprite.billboard=BaseMaterial3D.BILLBOARD_ENABLED;sprite.no_depth_test=false;sprite.shaded=false
  sprite.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  sprite.modulate=Color(.65,.55,.39,0);add_child(sprite)
  var angle=TAU*i/12.0
  var start=Vector3.ZERO if burst else Vector3(rng.randf_range(-11,11),rng.randf_range(0,.4),rng.randf_range(-11,11))
  motes.append({"node":sprite,"start":start,"offset":0.0 if burst else rng.randf_range(0,12),"velocity":Vector3(cos(angle)*.45,.16,sin(angle)*.45) if burst else Vector3(.22,.015,.035),"size":rng.randf_range(.5,1.0)})
func _process(delta: float) -> void:
 elapsed+=delta
 for mote in motes:
  var sprite: Sprite3D=mote.node;sprite.visible=emitting
  if not emitting:continue
  var age=elapsed if burst else fposmod(elapsed+mote.offset,12.0)
  var p=clampf(age/(1.0 if burst else 12.0),0,1)
  sprite.position=mote.start+mote.velocity*age
  sprite.scale=Vector3.ONE*mote.size*(scale_amount_max+(p*.4 if burst else 0))
  sprite.modulate=Color(.65,.55,.39,sin(p*PI)*(.18 if burst else .10))
