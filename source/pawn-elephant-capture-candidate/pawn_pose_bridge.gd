extends RefCounted
## No root motion or chess changes. Blend only the local skeleton pose into
## the already-existing planted-foot travel animation.
const BLEND_SECONDS:=.20
static func skeleton(node:Node)->Skeleton3D:
	if node is Skeleton3D:return node
	for child in node.get_children():
		var s:=skeleton(child)
		if s:return s
	return null

static func snapshot(node:Node3D)->Array[Transform3D]:
	var poses:Array[Transform3D]=[]
	var sk:=skeleton(node)
	if sk:
		for i in sk.get_bone_count():poses.append(sk.get_bone_pose(i))
	return poses

static func blend(node:Node3D, poses:Array[Transform3D], elapsed:float)->void:
	if elapsed>=BLEND_SECONDS or poses.is_empty():return
	var sk:=skeleton(node)
	if not sk or sk.get_bone_count()!=poses.size():return
	var t:=clampf(elapsed/BLEND_SECONDS,0.0,1.0)
	t=t*t*(3.0-2.0*t)
	for i in poses.size():sk.set_bone_pose(i,poses[i].interpolate_with(sk.get_bone_pose(i),t))
