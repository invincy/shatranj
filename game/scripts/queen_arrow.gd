extends Node3D
## Unskinned arrow aligned at the current bow hand, not the old model's prop.
var skeleton:Skeleton3D
func _ready():
 skeleton=preload("res://scripts/haathi_motion.gd").find_skeleton(get_parent())
 var shaft=MeshInstance3D.new();var cylinder=CylinderMesh.new()
 cylinder.top_radius=.007;cylinder.bottom_radius=.007;cylinder.height=.46;shaft.mesh=cylinder;shaft.layers=3
 var wood=StandardMaterial3D.new();wood.albedo_color=Color("80613c");wood.roughness=.8;shaft.material_override=wood;add_child(shaft)
 var tip=MeshInstance3D.new();var cone=CylinderMesh.new();cone.top_radius=0;cone.bottom_radius=.025;cone.height=.07;tip.mesh=cone;tip.layers=3;tip.position.y=.265
 var metal=StandardMaterial3D.new();metal.albedo_color=Color("b7b4a8");metal.metallic=.5;tip.material_override=metal;add_child(tip)
 visible=false
func _process(_delta):
 if visible:align_arrow()
func align_arrow():
 if not skeleton:return
 var hand=skeleton.find_bone("hand_l")
 if hand<0:return
 skeleton.force_update_all_bone_transforms()
 var grip=skeleton.to_global(skeleton.get_bone_global_pose(hand).origin)+Vector3.UP*.14
 var owner_piece=get_parent() as Node3D
 var target:Vector3=owner_piece.get_meta("arrow_target",grip+owner_piece.global_basis.z*5.0)
 var aim=(target-grip).normalized()
 global_position=grip+aim*.10
 global_basis=Basis(Quaternion(Vector3.UP,aim))
