extends MeshInstance3D

# Left end of the oak counter, between the mat and the end of the sill.
const FOCUS := Vector3(-4.624,.931,3.47)
const SIZE := Vector2(900,1100)
const SCALE := .00019
const DEPTH := .0125
const SHEET := Vector2(1800,1120)
var pressed := Vector2.INF

func strip(st: SurfaceTool,x: int,y: int,w: int,h: int,src := Vector2(-1,-1)):
	if src.x<0.: src = Vector2(x,y)
	for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
		var p: Vector2 = Vector2(x,y)+corner*Vector2(w,h)
		st.set_normal(Vector3.UP)
		st.set_uv((src+corner*Vector2(w,h))/SHEET)
		st.set_uv2(p/SIZE)
		st.add_vertex(Vector3(p.x-450.,0,p.y-550.)*SCALE)

func build(proof):
	position = FOCUS
	rotation.y = -PI/2-.044
	visibility_range_end = 7.
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	strip(st,0,0,900,646)
	strip(st,0,1001,900,99)
	strip(st,0,646,45,355)
	for i in 3:
		var key: int = proof.press.ticket(proof,i)
		var x := 45+275*i
		var src := 925+280*i
		strip(st,x,646,260,216,Vector2(src,9+216*(key/3)))
		strip(st,x,862,260,139,Vector2(src,665+139*(key%3)))
		strip(st,x+260,646,45 if i==2 else 15,355)
	# Omit the bottom resting on the oak and the lid under the printed strips.
	var box := BoxMesh.new()
	box.size = Vector3(SIZE.x*SCALE,DEPTH,SIZE.y*SCALE)
	var data := box.get_mesh_arrays()
	for index in data[Mesh.ARRAY_INDEX]:
		var n: Vector3 = data[Mesh.ARRAY_NORMAL][index]
		if absf(n.y)>.5: continue
		st.set_normal(n)
		st.set_uv(Vector2.ZERO)
		st.set_uv2(Vector2(-1,data[Mesh.ARRAY_TEX_UV][index].y))
		st.add_vertex(data[Mesh.ARRAY_VERTEX][index]-Vector3.UP*DEPTH*.5)
	st.index()
	mesh = st.commit()
	var paper := ShaderMaterial.new()
	paper.shader = preload("res://penny_whistle.gdshader")
	paper.set_shader_parameter("typecase",load("res://art/penny_whistle.png"))
	material_override = paper

func hit(camera: Camera3D,pixel: Vector2) -> bool:
	var ray := camera.project_ray_normal(pixel)
	if ray.y>=0: return false
	var point = Plane(Vector3.UP,FOCUS.y).intersects_ray(camera.project_ray_origin(pixel),ray)
	if point==null: return false
	var offset := to_local(point).abs()
	return offset.x<=SIZE.x*SCALE*.5 and offset.z<=SIZE.y*SCALE*.5
