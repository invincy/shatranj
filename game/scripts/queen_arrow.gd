extends Node3D
## Unskinned arrow aligned at the current bow hand, not the old model's prop.
var skeleton:Skeleton3D
var nock_position=Vector3.ZERO
func _ready():
 skeleton=preload("res://scripts/haathi_motion.gd").find_skeleton(get_parent())
 build(self)
 visible=false
func _process(_delta):
 if visible:align_arrow()
func align_arrow():
 if not skeleton:return
 var hand=skeleton.find_bone("hand_l")
 if hand<0:return
 skeleton.force_update_all_bone_transforms()
 var grip_pose=skeleton.get_bone_global_pose(hand)
 # The repaired court rig puts the wrist at the sculpt's bow grip. The
 # string lies just inside it; follow its draw instead of adding a world-Y offset.
 var string_offset=preload("res://scripts/queen_rig_repair.gd").STRING_OFFSET
 var draw=skeleton.find_bone("bow_draw")
 if draw>=0:string_offset+=skeleton.get_bone_pose_position(draw)-skeleton.get_bone_rest(draw).origin
 var grip=skeleton.to_global(grip_pose*string_offset)
 var owner_piece=get_parent() as Node3D
 var target:Vector3=owner_piece.get_meta("arrow_target",grip+owner_piece.global_basis.z*5.0)
 var aim=target-grip;aim.y=0.0;aim=aim.normalized()
 nock_position=grip
 global_position=grip
 global_basis=Basis(Quaternion(Vector3.UP,aim))

static func build(parent:Node3D)->void:
 var shaft=MeshInstance3D.new();var cylinder=CylinderMesh.new()
 cylinder.top_radius=.007;cylinder.bottom_radius=.007;cylinder.height=.46;shaft.mesh=cylinder;shaft.position.y=.23
 var wood=StandardMaterial3D.new();wood.albedo_color=Color("80613c");wood.roughness=.8;shaft.material_override=wood;parent.add_child(shaft)
 var tip=MeshInstance3D.new();var cone=CylinderMesh.new();cone.top_radius=0;cone.bottom_radius=.025;cone.height=.07;tip.mesh=cone;tip.position.y=.495
 var metal=StandardMaterial3D.new();metal.albedo_color=Color("b7b4a8");metal.metallic=.5;tip.material_override=metal;parent.add_child(tip)
