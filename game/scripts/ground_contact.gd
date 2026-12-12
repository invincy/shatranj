extends MeshInstance3D
var ground_height:=.089
func _ready():set_as_top_level(true)
func _process(_delta:float):
 if not is_visible_in_tree():return
 # A top-level decal keeps its height even when an animation tween moves the
 # parent after node processing. Only its table position follows the miniature.
 var piece=get_parent() as Node3D
 if piece:global_position=Vector3(piece.global_position.x,ground_height,piece.global_position.z)
