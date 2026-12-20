extends MeshInstance3D

# West wall of the freight office. A short slip goes under each bill
# when the town sends its gift. Both parts share one print run.
const PRINT := preload("res://art/opening_prints.png")
const FOCUS := Vector3(-6.887,1.23,-2.18)
const PITCH := .646
const SCALE := .00155
var flags := 0
var towns := []

func center(town: int) -> Vector3:
	return FOCUS+Vector3.BACK*((town-1)*PITCH)

func pick(camera: Camera3D, pixel: Vector2) -> int:
	var ray := camera.project_ray_normal(pixel)
	if ray.x<=0: return -1
	var eye := camera.project_ray_origin(pixel)-FOCUS
	var hit := eye-ray*(eye.x/ray.x)
	for town in towns:
		if absf(hit.z-(town-1)*PITCH)>192*SCALE: continue
		var bottom := -256 if flags&(4<<(3*town)) else -160
		if hit.y>=bottom*SCALE and hit.y<=256*SCALE: return town
	return -1

func mount(days):
	var code: int = days.pennants()
	if code==flags: return
	flags = code
	position = FOCUS
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = 14.
	towns.clear()
	var press := SurfaceTool.new()
	press.begin(Mesh.PRIMITIVE_TRIANGLES)
	press.set_normal(Vector3.LEFT)
	for town in 3:
		if not days.dates[town]: continue
		towns.append(town)
		var height := 512 if days.dates[town+3] else 416
		var offset := Vector2(town*384,days.choice(town)*512)
		var base := center(town)-FOCUS
		for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
			var p: Vector2 = corner*Vector2(380,height-4)+Vector2(2,2)
			press.set_uv((offset+p)/PRINT.get_size())
			press.add_vertex(base+Vector3(0,256-p.y,p.x-192)*SCALE)
		for i in [0,1,2,0,2,3]: press.add_index((towns.size()-1)*4+i)
	if not material_override:
		var paper := ShaderMaterial.new()
		paper.shader = preload("res://west_wall.gdshader")
		paper.set_shader_parameter("posters",PRINT)
		material_override = paper
	mesh = press.commit()
