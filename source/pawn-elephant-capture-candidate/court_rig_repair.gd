extends RefCounted
## Mesh-only fixes for the orange/green court models. Apply once at asset load,
## never per frame. Shares the repaired ArrayMesh between copies of each piece.
static var cache: Dictionary = {}

static func _binding(skin: Skin, name: String) -> int:
	for i in skin.get_bind_count():
		if skin.get_bind_name(i) == name: return i
	return -1

static func _root(parent: PackedInt32Array, i: int) -> int:
	while parent[i] != i:
		parent[i] = parent[parent[i]]
		i = parent[i]
	return i

static func _join(parent: PackedInt32Array, a: int, b: int) -> void:
	var ra := _root(parent,a)
	var rb := _root(parent,b)
	if ra != rb: parent[rb] = ra

# Indexed triangle components, welding UV seams by position. The spear is a
# distinct narrow, full-height component in both verified court meshes.
static func _components(v: PackedVector3Array, indices: PackedInt32Array) -> Dictionary:
	var parent := PackedInt32Array()
	parent.resize(v.size())
	var positions: Dictionary = {}
	for i in v.size():
		parent[i] = i
		var p := Vector3i(roundi(v[i].x*100000),roundi(v[i].y*100000),roundi(v[i].z*100000))
		if positions.has(p): _join(parent,i,positions[p])
		else: positions[p] = i
	for i in range(0,indices.size(),3):
		_join(parent,indices[i],indices[i+1])
		_join(parent,indices[i],indices[i+2])
	var groups: Dictionary = {}
	for i in v.size():
		var root := _root(parent,i)
		if not groups.has(root): groups[root] = []
		groups[root].append(i)
	return groups

static func _set_weights(b: PackedInt32Array, w: PackedFloat32Array, i: int, stride: int, a: int, c: int = -1, blend: float = 0.0) -> void:
	for j in stride:
		b[i*stride+j] = a
		w[i*stride+j] = 0.0
	w[i*stride] = 1.0-blend
	if c >= 0:
		b[i*stride+1] = c
		w[i*stride+1] = blend

static func _weight(b: PackedInt32Array, w: PackedFloat32Array, i: int, stride: int, choices: Array) -> float:
	var result := 0.0
	for j in stride:
		if b[i*stride+j] in choices: result += w[i*stride+j]
	return result

static func _smooth(x: float) -> float:
	x=clampf(x,0.0,1.0)
	return x*x*(3.0-2.0*x)

static func repair(node: MeshInstance3D, role: String) -> Dictionary:
	if not node.skin or not node.mesh is ArrayMesh or role not in ["pyada","haathi"]: return {}
	if node.has_meta("court_repair_report"):return node.get_meta("court_repair_report")
	var key := str(node.mesh.get_instance_id())+":"+role
	if cache.has(key):
		node.mesh = cache[key].mesh
		node.set_meta("court_repair_report",cache[key].report)
		return cache[key].report
	var src: ArrayMesh = node.mesh
	if src.get_blend_shape_count() != 0: return {}
	var dst := ArrayMesh.new()
	var report := {"spear_vertices":0,"skirt_vertices":0,"trunk_vertices":0,"rear_vertices":0,"grip_vertices":0}
	var body := _binding(node.skin,"body")
	var hand := _binding(node.skin,"hand_r")
	var weapon := _binding(node.skin,"weapon")
	var forearm := _binding(node.skin,"forearm_r")
	var front_feet := [_binding(node.skin,"foot_front_l"),_binding(node.skin,"foot_front_r")]
	var tr2 := _binding(node.skin,"trunk2")
	var tr3 := _binding(node.skin,"trunk3")
	if body < 0 or (role=="pyada" and mini(hand,mini(weapon,forearm))<0) or (role=="haathi" and mini(tr2,tr3)<0): return {}
	for surface in src.get_surface_count():
		var a := src.surface_get_arrays(surface)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var b: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var indices: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		if v.is_empty() or indices.is_empty() or b.size()!=w.size() or b.size()%v.size()!=0: return {}
		var stride := b.size()/v.size()
		if stride not in [4,8]: return {}
		if role=="pyada":
			var groups := _components(v,indices)
			var spear: Array = []
			for group in groups.values():
				var lo := v[group[0]]
				var hi := lo
				var weapon_weight := 0.0
				for i in group:
					lo=lo.min(v[i])
					hi=hi.max(v[i])
					weapon_weight+=_weight(b,w,i,stride,[weapon,hand])
				var span := hi-lo
				if span.y>1.45 and span.x<.20 and span.z<.32 and weapon_weight/group.size()>.85:
					if not spear.is_empty():return {} # ambiguous: fail closed
					spear=group
			if spear.is_empty(): return {}
			var spear_set: Dictionary = {}
			var apex := v[spear[0]]
			var heel := apex
			for i in spear:
				spear_set[i]=true
				if v[i].y>apex.y:apex=v[i]
				if v[i].y<heel.y:heel=v[i]
				_set_weights(b,w,i,stride,hand)
				report.spear_vertices+=1
			report["spear_tip"]=apex
			# Fingertips and the grip must follow the same hand as the spear.
			# The original sculpt weights the grasped hand to the upper arm.
			# Preserve neighboring sleeve weights with a radial falloff.
			var shaft := (apex-heel).normalized()
			for i in v.size():
				if spear_set.has(i) or v[i].y<.85 or v[i].y>1.32:continue
				if _weight(b,w,i,stride,[weapon,forearm,hand])<.30:continue
				var distance := (v[i]-heel).cross(shaft).length()
				if distance>=.18:continue
				var alpha := 1.0-_smooth((distance-.09)/.09)
				var dominant := b[i*stride]
				var highest := w[i*stride]
				for j in range(1,stride):
					if w[i*stride+j]>highest:
						highest=w[i*stride+j]
						dominant=b[i*stride+j]
				if dominant==hand:continue
				_set_weights(b,w,i,stride,dominant,hand,alpha)
				report.grip_vertices+=1
			# Keep the garment on the torso/legs. Do not touch the genuine hand,
			# sleeves or isolated spear. Bad low weights include boot vertices.
			for i in v.size():
				if spear_set.has(i) or v[i].y>=.70:continue
				if _weight(b,w,i,stride,[weapon,forearm,hand])<.01:continue
				var side := "l" if v[i].x>=0.0 else "r"
				var lower := _binding(node.skin,"foot_"+side if v[i].y<.13 else ("shin_"+side if v[i].y<.34 else "leg_"+side))
				if lower<0:return {}
				if v[i].y>=.34:
					_set_weights(b,w,i,stride,body,lower,.40*_smooth((.70-v[i].y)/.36))
				else:_set_weights(b,w,i,stride,lower)
				report.skirt_vertices+=1
		else:
			var normals: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			var tangents = a[Mesh.ARRAY_TANGENT]
			for i in v.size():
				var p := v[i]
				# The tip hangs in front of the feet. Its foot weights pin the
				# distal trunk to the board during the capture pose.
				if p.z>.44 and p.y<.50 and _weight(b,w,i,stride,front_feet)>.01:
					var distal := _smooth((.50-p.y)/.23)
					_set_weights(b,w,i,stride,tr2,tr3,distal)
					report.trunk_vertices+=1
				# Continuous raised rump, tapering toward shoulders and legs.
				# Same deformation for any overlapping ornament at that location.
				var rear := _smooth((-p.z+.04)/.43)
				var upper := _smooth((p.y-.43)/.52)
				var delta := .27*rear*upper
				if delta>.00001:
					v[i].y+=delta
					# Inverse-transpose of the local deformation Jacobian.
					var gy := clampf((p.y-.43)/.52,0.0,1.0)
					var gz := clampf((-p.z+.04)/.43,0.0,1.0)
					var dy := .27*rear*6.0*gy*(1.0-gy)/.52
					var dz := -.27*upper*6.0*gz*(1.0-gz)/.43
					if normals.size()==v.size():
						var n := normals[i]
						normals[i]=Vector3(n.x,n.y/(1.0+dy),n.z-dz*n.y/(1.0+dy)).normalized()
					if tangents != null and tangents.size()==v.size()*4:
						var t := Vector3(tangents[i*4],tangents[i*4+1],tangents[i*4+2])
						t=Vector3(t.x,t.y*(1.0+dy)+dz*t.z,t.z).normalized()
						tangents[i*4]=t.x; tangents[i*4+1]=t.y; tangents[i*4+2]=t.z
					report.rear_vertices+=1
			a[Mesh.ARRAY_NORMAL]=normals
			a[Mesh.ARRAY_TANGENT]=tangents
		a[Mesh.ARRAY_VERTEX]=v
		a[Mesh.ARRAY_BONES]=b
		a[Mesh.ARRAY_WEIGHTS]=w
		var flags := Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if stride==8 else 0
		dst.add_surface_from_arrays(src.surface_get_primitive_type(surface),a,[],{},flags)
		dst.surface_set_material(surface,src.surface_get_material(surface))
		dst.surface_set_name(surface,src.surface_get_name(surface))
	node.mesh=dst
	node.set_meta("court_repair_report",report)
	cache[key]={"mesh":dst,"report":report}
	return report


static func apply(model: Node, role: String) -> void:
	if model is MeshInstance3D: repair(model,role)
	for child in model.get_children():apply(child,role)

static func spear_tip(node: Node) -> Variant:
	if node is MeshInstance3D and node.has_meta("court_repair_report"):
		var report: Dictionary=node.get_meta("court_repair_report")
		if report.has("spear_tip"):
			var sk:=node.get_node_or_null(node.skeleton) as Skeleton3D
			var hand:=_binding(node.skin,"hand_r")
			if sk and hand>=0:
				var bone:=sk.find_bone("hand_r")
				if bone>=0:
					return sk.to_global(sk.get_bone_global_pose(bone)*node.skin.get_bind_pose(hand)*report.spear_tip)
	for child in node.get_children():
		var tip=spear_tip(child)
		if tip!=null:return tip
	return null
