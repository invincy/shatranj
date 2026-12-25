extends RefCounted
## Head ornaments for the two courts. All sockets are measured in the GLB's
## original bind coordinates, before role scaling or board placement.
const Metal = preload("res://scripts/court_metal.gd")
const Rig = preload("res://scripts/haathi_motion.gd")
const Repair = preload("res://scripts/court_rig_repair.gd")
const GOLD = Color("efb459")
const EDGE = Color("ffebb0")
const SHADOW = Color("a76223")
static var ornaments: Dictionary = {}

static func apply(root: Node3D,role: String,emerald: bool) -> void:
	var sk: Skeleton3D = Rig.find_skeleton(root)
	if not sk or sk.has_node("Headdress"):return
	var skin: Skin
	for candidate in root.find_children("*","MeshInstance3D",true,false):
		if candidate.skin:
			skin = candidate.skin
			break
	if not skin:return
	var index := Repair._binding(skin,"head")
	if index < 0:return
	var key: String = root.get_meta("model_variant")
	if not ornaments.has(key):
		ornaments[key] = _forge(role,emerald)
	var joint := BoneAttachment3D.new()
	joint.name = "Headdress"
	sk.add_child(joint)
	joint.bone_name = "head"
	# The Academy frames its model synchronously before the first skeleton tick.
	joint.transform = sk.get_bone_global_pose(sk.find_bone("head"))
	var detail := MeshInstance3D.new()
	detail.name = "Regalia"
	detail.layers = 3
	detail.mesh = ornaments[key]
	detail.transform = skin.get_bind_pose(index)
	joint.add_child(detail)

## Cabochon with a narrow stepped setting. The tilting plane keeps the base
## embedded in the front of the turban or chamfron throughout an attack.
static func _jewel(cast: Metal,at: Vector3,w: float,h: float,tilt: float,stone: Color) -> void:
	var up := Vector3(0,cos(tilt),-sin(tilt))
	var front := Vector3.RIGHT.cross(up)
	var lip := at + front*w*.40
	var peak := lip + front*w*.42
	for i in 8:
		var a := i*TAU/8
		var b := (i+1)*TAU/8
		var v := Vector3.RIGHT*sin(a)*w + up*cos(a)*h
		var u := Vector3.RIGHT*sin(b)*w + up*cos(b)*h
		cast.quad(at+v-front*w*.65,at+u-front*w*.65,at+u,at+v,SHADOW)
		cast.quad(at+v,at+u,lip+u*.68,lip+v*.68,EDGE if i in [0,6,7] else GOLD)
		cast.triangle(lip+v*.68,lip+u*.68,peak,stone.lightened(.28) if i==7 else stone.darkened(.075*(i%4)))

## A ribbed, back-swept peacock feather. Width tapers at both ends;
## the central ridge and gilt vein remain visible from overhead.
static func _plume(cast: Metal,at: Vector3,reach: Vector3,width: float,ink: Color) -> void:
	var old := at
	var prev := Vector3.ZERO
	var ridge := at
	var prev_vein := Vector3.ZERO
	for i in range(1,10):
		var t := float(i)/9.0
		var sweep := sin(PI*t)
		var mid := at + reach*t + Vector3(0,absf(reach.z)*.33,absf(reach.z)*.23)*sweep
		var wing := Vector3.RIGHT*width*pow(maxf(0,sweep),.88)*(.8+t*.35)
		var center := mid + Vector3(0,.23,.45)*wing.length()
		var vein := wing*.10
		cast.quad(old-prev,mid-wing,center-vein,ridge-prev_vein,ink)
		cast.quad(ridge+prev_vein,center+vein,mid+wing,old+prev,ink.lightened(.14))
		cast.quad(ridge-prev_vein,center-vein,center+vein,ridge+prev_vein,GOLD)
		old = mid
		prev = wing
		ridge = center
		prev_vein = vein

static func _forge(role: String,emerald: bool) -> ArrayMesh:
	var cast := Metal.new()
	var gem := Color("0ab584") if emerald else Color("bd301c")
	var silk := Color("157352") if emerald else Color("a62b19")
	match role:
		"pyada":
			# The helmet and wrapped turban have different profiles.
			var at := Vector3(-.050,1.601,-.044) if emerald else Vector3(-.063,1.595,.093)
			_jewel(cast,at,.034,.045,.76 if emerald else .36,gem)
		"haathi":
			# A heavy, inset eight-ray sun on the central forehead shield.
			var at := Vector3(-.029,1.185,.733)
			var up := Vector3(0,.93,-.37)
			for i in 8:
				var angle := i*TAU/8
				var direction := Vector3.RIGHT*sin(angle)+up*cos(angle)
				var side := Vector3.RIGHT*cos(angle)-up*sin(angle)
				# The shield curves away sharply towards the ears, then
				# flattens above the trunk. Seat each ray on that curve.
				var center := at+direction*.060-Vector3.BACK*.013
				var tip := at+direction*(.106 if i%2==0 else .084)-Vector3.BACK*.051
				var ridge := center+Vector3.BACK*.009
				cast.triangle(at,center-side*.016,ridge,SHADOW)
				cast.triangle(at,ridge,center+side*.016,GOLD)
				cast.triangle(center-side*.016,tip,ridge,GOLD)
				cast.triangle(ridge,tip,center+side*.016,EDGE)
			_jewel(cast,at,.043,.053,.38,gem)
		"ghoda":
			var at := Vector3(-.155,1.820,.211)
			_plume(cast,at,Vector3(.094,.129,-.241),.051,silk)
			_jewel(cast,at,.033,.041,.42,gem)
		"oont":
			var at := Vector3(-.179,1.831,.069)
			_plume(cast,at,Vector3(-.048,.186,-.097),.031,EDGE)
			_jewel(cast,at,.028,.047,.35,gem)
		"raja":
			# Broad fan of three feathers, with a central sarpech.
			var at := Vector3(.009,1.163,-.050)
			for sign_x in [-1,1]:
				_plume(cast,at-Vector3.BACK*.012,Vector3(sign_x*.078,.095,-.133),.026,GOLD)
			_plume(cast,at,Vector3(.012,.151,-.160),.039,silk)
			_jewel(cast,at,.030,.041,.36,gem)
		"rani":
			# Six raised lotus petals continue the original gold circlet.
			var center := Vector3(-.014,1.045,-.017)
			for i in 6:
				var axis := Vector3.BACK.rotated(Vector3.UP,TAU*i/6)
				var right := Vector3.UP.cross(axis)
				var foot := center + axis*.050
				var middle := foot + axis*.010 + Vector3.UP*.026
				var left := middle - right*.017
				var east := middle + right*.017
				var keel := middle + axis*.009
				var peak := foot + axis*.004 + Vector3.UP*(.073 if i==0 else .053)
				cast.quad(foot,left,peak,keel,GOLD)
				cast.quad(foot,keel,peak,east,EDGE)
			_jewel(cast,center+Vector3(.004,.022,.069),.014,.022,.08,gem)
	return cast.finish()
