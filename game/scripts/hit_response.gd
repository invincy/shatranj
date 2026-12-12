extends Node
## Brief painted-miniature contact glint. Existing recoil owns the body motion.
const DURATION=.24
var elapsed:=0.0
var material:ShaderMaterial
var overlays:Array=[]
static func apply(piece:Node3D)->Node:
 var existing=piece.get_node_or_null("HitResponse")
 if is_instance_valid(existing):return existing
 var effect=load("res://scripts/hit_response.gd").new();effect.name="HitResponse";piece.add_child(effect);return effect
func _ready():
 add_to_group("capture_effects")
 material=ShaderMaterial.new();material.shader=preload("res://scripts/hit_flash.gdshader");material.set_shader_parameter("strength",.42)
 for mesh in get_parent().find_children("*","MeshInstance3D",true,false):
  if not mesh.skin or not mesh.visible:continue
  overlays.append([mesh,mesh.material_overlay]);mesh.material_overlay=material
func _process(delta:float):
 elapsed+=delta
 var p=clampf(elapsed/DURATION,0,1)
 material.set_shader_parameter("strength",.42*(1.0-p)*(1.0-p))
 if p>=1.0:restore();queue_free()
func restore():
 for entry in overlays:
  if is_instance_valid(entry[0]) and entry[0].material_overlay==material:entry[0].material_overlay=entry[1]
 overlays.clear()
func _exit_tree():restore()
