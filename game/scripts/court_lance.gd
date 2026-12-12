extends Node
## The rigid lance follows the fitted weapon joint in idle/portrait clips.
## Played captures temporarily own its transform for the contact-directed thrust.
const Rig=preload("res://scripts/haathi_motion.gd")
var skeleton:Skeleton3D
var lance:MeshInstance3D
var bone:int
var socket:Transform3D
func _ready():
 skeleton=Rig.find_skeleton(get_parent());lance=get_parent().find_child("CourtLance",true,false)
 if not skeleton or not lance:set_process(false);return
 bone=skeleton.find_bone("weapon")
 socket=(skeleton.global_transform*skeleton.get_bone_global_rest(bone)).affine_inverse()*lance.global_transform
 lance.set_meta("attachment",self);align()
func _process(_delta):
 if is_instance_valid(lance) and not lance.get_meta("manual_capture",false):align()
func align():
 skeleton.force_update_all_bone_transforms()
 lance.global_transform=skeleton.global_transform*skeleton.get_bone_global_pose(bone)*socket
