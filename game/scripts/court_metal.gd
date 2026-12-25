extends RefCounted
## Cast metal with painted recesses. One surface per assembly, shared across the army.
var builder := SurfaceTool.new()
static var metal: StandardMaterial3D

func _init() -> void:
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)

func triangle(a: Vector3,b: Vector3,c: Vector3,color: Color) -> void:
	var normal := (c-a).cross(b-a)
	if normal.length_squared() < 1.0e-16: return
	builder.set_normal(normal.normalized())
	builder.set_color(color)
	builder.add_vertex(a)
	builder.add_vertex(b)
	builder.add_vertex(c)

func quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,color: Color) -> void:
	triangle(a,b,c,color)
	triangle(c,d,a,color)

func finish() -> ArrayMesh:
	if not metal:
		metal = StandardMaterial3D.new()
		metal.vertex_color_use_as_albedo = true
		metal.vertex_color_is_srgb = true
		metal.metallic = .32
		metal.roughness = .41
		metal.cull_mode = BaseMaterial3D.CULL_DISABLED
	builder.set_material(metal)
	builder.index()
	return builder.commit()
