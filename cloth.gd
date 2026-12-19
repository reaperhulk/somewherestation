extends MeshInstance3D

# Each community shows its quilt at the local gathering place.
const CENTERS := [Vector3(4.93,0.89,-5.34),Vector3(2.11,1.074,-0.265),Vector3(4.92,0.886,2.66)]
const ANGLES := [PI-0.17,0.,-0.21]
const SIZES := [1.095,0.924,1.08]
const W := 18
const H := 8
static var drape: ArrayMesh

static func fabric() -> ArrayMesh:
	if drape: return drape
	var fabric_mesh := SurfaceTool.new()
	fabric_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in H+1:
		var v := row/float(H)
		for column in W+1:
			var u := column/float(W)
			var bow := sin(PI*u)
			var fold := sin(u*TAU*3+v*0.8)*0.024+sin(u*TAU*4-v*0.9)*0.011
			var hem := 0.037*bow+v*0.012*sin(u*TAU*2)
			fabric_mesh.set_uv(Vector2(u,v))
			fabric_mesh.add_vertex(Vector3(u-0.5,0.5-v-hem,fold*(0.26+v)+bow*0.035*v))
	for row in H:
		for col in W:
			var a := row*(W+1)+col
			for index in [a,a+1,a+W+1,a+1,a+W+2,a+W+1]:
				fabric_mesh.add_index(index)
	fabric_mesh.generate_normals()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://cloth.gdshader")
	mat.set_shader_parameter("cotton",preload("res://art/quilts.png"))
	fabric_mesh.set_material(mat)
	drape = fabric_mesh.commit()
	return drape

func hang(m, i: int):
	mesh = fabric()
	set_instance_shader_parameter("pattern",float(i))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = 24
	extra_cull_margin = 0.05
	position = CENTERS[i]
	rotation.y = ANGLES[i]
	var length: float = SIZES[i]
	scale = Vector3.ONE*length
	var top := position+Vector3.UP*(length*0.5)
	var right := Vector3.RIGHT.rotated(Vector3.UP,rotation.y)
	var front := Vector3.BACK.rotated(Vector3.UP,rotation.y)
	var foot := 0.28 if i==1 else 0.
	var post_height := top.y+0.11-foot
	var oak := "84482b"
	m.part(top-front*0.045,Vector3(length+0.36,0.075,0.069),oak,rotation)
	for side in [-1,1]:
		var post: Vector3 = top+right*(length*0.5+0.094)*side-front*0.066
		post.y = foot+post_height*0.5
		m.part(post,Vector3(0.074,post_height,0.075),oak,rotation)
		m.part(post+Vector3.UP*post_height*0.5,Vector3(0.106,0.066,0.107),m.BRASS,rotation,5)
		post.y = foot+0.042
		m.part(post,Vector3(0.134,0.09,0.443),"70331c",rotation)
		var peg: Vector3 = top+right*(length*0.478)*side
		m.part(peg,Vector3(0.05,0.132,0.068),"ddac68",rotation,5)
		m.part(peg+front*0.037,Vector3(0.036,0.039,0.013),m.BRASS,rotation,5)
