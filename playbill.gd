extends MeshInstance3D

const FOCUS := Vector3(2.015,1.028,-.24)
const STUB := Vector3(.155,-.463,.054)
const HALF := Vector2(.143,.054)
var paint := ShaderMaterial.new()
var show_index := -1
var last_day := 0
var tickets := []

func _init():
	position = FOCUS
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = 18.
	paint.shader = preload("res://playbill.gdshader")
	paint.set_shader_parameter("paper",load("res://art/playbills.png"))
	paint.set_shader_parameter("wood",preload("res://art/grit.png"))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(paint)
	var box := BoxMesh.new().get_mesh_arrays()
	# The case, trim and two removable admissions share one surface.
	block(st,box,Vector3.ZERO,Vector3(.72,1.12,.068),0)
	for sign in [-1,1]:
		block(st,box,Vector3(.301*sign,-.065,0),Vector3(.047,1.362,.098),0)
		block(st,box,Vector3(.329*sign,0,.043),Vector3(.039,1.135,.04),1)
		block(st,box,Vector3(.329*sign,.586,0),Vector3(.065,.064,.088),2)
		block(st,box,Vector3(0,.555*sign,.018),Vector3(.771,.054,.122),1)
		block(st,box,Vector3(0,.559*sign,.081),Vector3(.762,.011,.01),2)
	block(st,box,Vector3(0,-.392,.043),Vector3(.64,.019,.022),2)
	sheet(st,Vector3(0,.076,.051),Vector2(.3,.45),3)
	for i in 2: sheet(st,stub(i),HALF,4+i)
	st.index()
	mesh = st.commit()

func block(st: SurfaceTool, box: Array, center: Vector3, size: Vector3, kind: int):
	st.set_color(Color(kind/5.,0,0))
	for j in box[Mesh.ARRAY_INDEX]:
		st.set_normal(box[Mesh.ARRAY_NORMAL][j])
		st.set_uv(box[Mesh.ARRAY_TEX_UV][j])
		st.add_vertex(center+box[Mesh.ARRAY_VERTEX][j]*size)

func sheet(st: SurfaceTool, center: Vector3, half_size: Vector2, kind: int):
	st.set_color(Color(kind/5.,0,0))
	st.set_normal(Vector3.BACK)
	for uv in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ONE,Vector2.DOWN,Vector2.ZERO]:
		st.set_uv(uv)
		st.add_vertex(center+Vector3((uv.x*2.-1.)*half_size.x,(1.-uv.y*2.)*half_size.y,0))

func stub(side: int) -> Vector3:
	return Vector3(STUB.x*(2*side-1),STUB.y,STUB.z)

func display(dates: Array, index: int):
	show_index = index/2
	last_day = dates.max()
	tickets.clear()
	for i in 2:
		if dates[show_index*2+i]: tickets.append(i)
	paint.set_shader_parameter("play",show_index)
	paint.set_shader_parameter("admitted",Vector2(float(0 in tickets),float(1 in tickets)))

func pick(camera: Camera3D, point: Vector2) -> int:
	var ray := camera.project_ray_normal(point)
	if ray.z>=0.: return -1
	var eye := camera.project_ray_origin(point)
	var hit := to_local(eye+ray*((global_position.z+STUB.z-eye.z)/ray.z))
	for i in tickets:
		var delta := (hit-stub(i)).abs()
		if delta.x<=HALF.x and delta.y<=HALF.y: return i
	return -1
