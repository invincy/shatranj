extends RefCounted

static func create(seed_value: int) -> ArrayMesh:
 var rng:=RandomNumberGenerator.new(); rng.seed=seed_value*7919+31
 var h:=.4935
 var c: Array[float]=[]
 for i in range(4): c.append(rng.randf_range(.012,.045))
 var rim: Array[Vector3]=[Vector3(-h+c[0],0,-h),Vector3(h-c[1],0,-h),Vector3(h,0,-h+c[1]),Vector3(h,0,h-c[2]),Vector3(h-c[2],0,h),Vector3(-h+c[3],0,h),Vector3(-h,0,h-c[3]),Vector3(-h,0,-h+c[0])]
 var st:=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in range(8):
  var a:=rim[i]; var b:=rim[(i+1)%8]
  var ta:=a*.984+Vector3.UP*.0375; var tb:=b*.984+Vector3.UP*.0375
  triangle(st,Vector3.UP*.0375,ta,tb)
  var sa:=a+Vector3.UP*.023; var sb:=b+Vector3.UP*.023
  triangle(st,ta,sa,sb); triangle(st,ta,sb,tb)
  var ba:=a-Vector3.UP*.0375; var bb:=b-Vector3.UP*.0375
  triangle(st,sa,ba,bb); triangle(st,sa,bb,sb)
 return st.commit()

static func triangle(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3) -> void:
 var normal: Vector3=(c-a).cross(b-a).normalized()
 for point in [a,b,c]:
  st.set_normal(normal); st.set_uv(Vector2(point.x+.5,point.z+.5)); st.add_vertex(point)
