extends RefCounted
## Small original palace chamber. Static architecture, one shadow light in main,
## four short-range fill lights. No physics or gameplay state in the scenery.

static func material(color: Color,metal := 0.0) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new(); m.albedo_color=color; m.roughness=.88; m.metallic=metal
	return m

static func box(parent: Node3D,size: Vector3,pos: Vector3,mat: Material) -> MeshInstance3D:
	var node:=MeshInstance3D.new(); var mesh:=BoxMesh.new(); mesh.size=size
	node.mesh=mesh; node.position=pos; node.material_override=mat; parent.add_child(node); return node

static func cylinder(parent: Node3D,pos: Vector3,radius: float,height: float,mat: Material,top := -1.0) -> MeshInstance3D:
	var node:=MeshInstance3D.new(); var mesh:=CylinderMesh.new()
	mesh.bottom_radius=radius; mesh.top_radius=radius if top<0 else top; mesh.height=height; mesh.radial_segments=24
	node.mesh=mesh; node.position=pos; node.material_override=mat; parent.add_child(node); return node

static func arch(parent: Node3D,center: Vector3,radius: float,mat: Material) -> void:
	var st:=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(32):
		var a=PI*i/32.0; var b=PI*(i+1)/32.0
		var outer_a=radius+.18+.035*cos(a*12); var outer_b=radius+.18+.035*cos(b*12)
		var inner_a=radius-.035*cos(a*12); var inner_b=radius-.035*cos(b*12)
		var points=[Vector3(cos(a)*inner_a,sin(a)*inner_a,-.20),Vector3(cos(b)*inner_b,sin(b)*inner_b,-.20),Vector3(cos(b)*outer_b,sin(b)*outer_b,-.20),Vector3(cos(a)*outer_a,sin(a)*outer_a,-.20)]
		for face in [[0,1,2],[0,2,3]]:
			for idx in face: st.set_uv(Vector2(points[idx].x,points[idx].y)); st.add_vertex(center+points[idx])
		for point in points: point.z=.20
		for face in [[2,1,0],[3,2,0]]:
			for idx in face: st.set_uv(Vector2(points[idx].x,points[idx].y)); st.add_vertex(center+points[idx])
		for edge in [[0,1],[2,3]]:
			var p=points[edge[0]]; var q=points[edge[1]]
			for vertex in [Vector3(p.x,p.y,-.20),Vector3(q.x,q.y,-.20),q,Vector3(p.x,p.y,-.20),q,p]:
				st.set_uv(Vector2(vertex.x,vertex.y)); st.add_vertex(center+vertex)
	st.generate_normals()
	var node:=MeshInstance3D.new(); node.mesh=st.commit(); node.material_override=mat; parent.add_child(node)

static func build(parent: Node3D) -> Node3D:
	var room:=Node3D.new(); room.name="StoneCourt"; parent.add_child(room)
	var stone=material(Color("51473f")); var pale=material(Color("6d6152"))
	var recess=material(Color("25242a")); var brass=material(Color("997643"),.38)
	box(room,Vector3(23,.20,23),Vector3(0,-.82,0),material(Color("292a2c")))
	var floor_light=material(Color("3d3938")); var floor_dark=material(Color("363335"))
	for x in range(-2,3):
		for z in range(-2,3):
			box(room,Vector3(3.98,.045,3.98),Vector3(x*4,-.69,z*4),floor_dark if (x+z)%2 else floor_light)
	box(room,Vector3(9.75,.24,9.75),Vector3(0,-.56,0),stone)
	for z in [-8.5,8.5]:
		var boundary:=Node3D.new(); room.add_child(boundary)
		boundary.name="Palace arcade"; boundary.set_meta("boundary_origin",Vector3(0,0,z))
		boundary.scale.y=.75; boundary.position.y=-.17
		box(boundary,Vector3(19,.30,1),Vector3(0,-.5,z),stone)
		for center_x in [-5.5,0,5.5]:
			for x in [center_x-1.85,center_x+1.85]:
				cylinder(boundary,Vector3(x,-.24,z),.40,.45,stone)
				cylinder(boundary,Vector3(x,1.65,z),.27,3.3,pale,.23)
				for y in [.15,.35,2.98,3.20]: cylinder(boundary,Vector3(x,y,z),.33,.10,stone)
				cylinder(boundary,Vector3(x,3.31,z),.40,.18,pale,.31)
				for y in [.39,3.04]: cylinder(boundary,Vector3(x,y,z),.335,.025,brass)
			arch(boundary,Vector3(center_x,3.3,z),1.85,pale)
			arch(boundary,Vector3(center_x,3.3,z+(.21 if z<0 else -.21)),2.10,stone)
		box(boundary,Vector3(19,.50,.70),Vector3(0,5.72,z),stone)
		box(boundary,Vector3(19,.065,.76),Vector3(0,5.96,z),brass)
	for x in [-9.5,9.5]:
		var boundary:=Node3D.new(); room.add_child(boundary); boundary.name="Side gallery"
		boundary.set_meta("boundary_origin",Vector3(x,0,0))
		box(boundary,Vector3(.45,4.3,19),Vector3(x,1.4,0),recess)
		for z in [-6,-2,2,6]:
			cylinder(boundary,Vector3(x,1.4,z),.33,4.3,stone)
	for x in [-6.1,6.1]:
		for z in [-5.8,5.8]:
			cylinder(room,Vector3(x,-.41,z),.40,.30,stone)
			cylinder(room,Vector3(x,.20,z),.13,1.0,brass,.09)
			cylinder(room,Vector3(x,.78,z),.23,.22,brass,.42)
			cylinder(room,Vector3(x,.88,z),.43,.045,brass)
			for offset in [-.13,0,.13]:
				var flame_material=material(Color("ffc773")); flame_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
				flame_material.emission_enabled=true; flame_material.emission=Color("ff922d"); flame_material.emission_energy_multiplier=1.2
				var flame:=MeshInstance3D.new(); var mesh:=SphereMesh.new(); mesh.radius=.095; mesh.height=.36
				flame.mesh=mesh; flame.position=Vector3(x+offset,1.05+absf(offset)*.3,z); flame.material_override=flame_material; room.add_child(flame)
			var light:=OmniLight3D.new(); light.position=Vector3(x,1.25,z)
			light.light_color=Color("ffb967"); light.light_energy=.65; light.omni_range=5.5; light.shadow_enabled=false
			room.add_child(light)
	return room
