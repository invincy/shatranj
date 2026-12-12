extends Node3D
## Real bow/string contact: the visible thread passes through the same nock
## socket used by the drawing fingers and the held / released arrow.
const Rig=preload("res://scripts/haathi_motion.gd")
const Repair=preload("res://scripts/queen_rig_repair.gd")
const TOP=Vector3(.163,.99147,.012)
const BOTTOM=Vector3(.143,.2967,.012)
var skeleton:Skeleton3D
var segments:Array[MeshInstance3D]=[]
var points:Array[Vector3]=[]
func _ready():
 skeleton=Rig.find_skeleton(get_parent())
 var material=StandardMaterial3D.new();material.albedo_color=Color("b79961");material.roughness=.85;material.metallic=.20
 for i in 2:
  var mesh=MeshInstance3D.new();var cylinder=CylinderMesh.new();cylinder.top_radius=.002;cylinder.bottom_radius=.002;cylinder.height=1.0;cylinder.radial_segments=6;cylinder.rings=1;mesh.mesh=cylinder;mesh.material_override=material;add_child(mesh);segments.append(mesh)
 align()
func _process(_delta):align()
func align():
 if not skeleton:return
 skeleton.force_update_all_bone_transforms()
 var pose=skeleton.get_bone_global_pose(skeleton.find_bone("hand_l"))
 var draw=skeleton.find_bone("bow_draw")
 var displacement=skeleton.get_bone_pose_position(draw)-skeleton.get_bone_rest(draw).origin
 var top=skeleton.to_global(pose*(TOP-Repair.JOINTS.hand_l));var bottom=skeleton.to_global(pose*(BOTTOM-Repair.JOINTS.hand_l))
 var nock=skeleton.to_global(pose*(Repair.STRING_OFFSET+displacement));points.assign([top,nock,bottom])
 for i in 2:
  var delta=points[i+1]-points[i]
  segments[i].global_transform=Transform3D(Basis(Quaternion(Vector3.UP,delta.normalized())).scaled(Vector3(1,delta.length(),1)),(points[i]+points[i+1])*.5)
