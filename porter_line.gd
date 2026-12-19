extends MeshInstance3D

# One length of twine between the two posts over the baggage cart.
const FOCUS := Vector3(-2.976,1.457,6.021)
const SIZE := Vector2(0.131,0.112)
const DYES := ["a13621","246344","274c79"]
var guests := []
var punched := 0
var stubs := []

func _init():
	visibility_range_end = 11.
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func cord(x: float) -> Vector3:
	return Vector3(x,1.51+0.172*(x+2.85)*(x+2.85),6.017)

static func center(slot: int) -> Vector3:
	return cord(FOCUS.x+(slot-4)*0.15)+Vector3(0,-0.046,0.004)

static func tilt(slot: int) -> float:
	return 0.042*((slot*7)%5-2)

func quad(tool: SurfaceTool, frame: Transform3D, size: Vector2, paint: Color, picture := -1):
	tool.set_color(paint)
	tool.set_normal(Vector3.BACK)
	for corner in [0,1,2,0,2,3]:
		var p := Vector2(1 if corner in [1,2] else 0,1 if corner>=2 else 0)
		tool.set_uv((Vector2(picture%3,picture/3)+p*0.96+Vector2.ONE*0.02)/3. if picture>=0 else Vector2(-1,-1))
		tool.add_vertex(frame*Vector3((p.x-0.5)*size.x,(0.5-p.y)*size.y,0))

func mount(book):
	guests.clear()
	stubs.clear()
	punched = 9-book.visits.count(0)
	for i in 9:
		if book.dates[i]: guests.append(i)
	guests.sort_custom(func(a,b): return absi(book.dates[a])<absi(book.dates[b]))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 18:
		var a := cord(-3.7+j*1.7/18)
		var b := cord(-3.7+(j+1)*1.7/18)
		var frame := Transform3D(Basis(Vector3.BACK,atan2(b.y-a.y,b.x-a.x)),(a+b)*0.5)
		quad(tool,frame,Vector2(a.distance_to(b)+0.002,0.007),Color("a87336").srgb_to_linear())
	for j in guests.size():
		var i: int = guests[j]
		var town: int = book.destination(i)
		var frame := Transform3D(Basis(Vector3.BACK,tilt(j)),center(j))
		quad(tool,frame,SIZE,Color("ffdfac").srgb_to_linear())
		quad(tool,frame.translated(Vector3.BACK*0.001),Vector2(0.12,0.099),Color(DYES[town]).srgb_to_linear())
		quad(tool,frame.translated(Vector3.BACK*0.002),Vector2(0.108,0.088),Color.WHITE,i)
		if book.visits[i]:
			stubs.append(j)
			var ticket := frame.translated_local(Vector3(0,-0.06,0.003))
			quad(tool,ticket,Vector2(0.079,0.028),Color("ffd37d").srgb_to_linear())
			quad(tool,ticket.translated_local(Vector3(-0.022,0,0.001)),Vector2(0.005,0.028),Color(DYES[town]).srgb_to_linear())
			quad(tool,ticket.translated_local(Vector3(0.022,0,0.001)),Vector2(0.009,0.009),Color("4a2919").srgb_to_linear())
		var peg := frame.translated_local(Vector3(0,0.053,0.005))
		quad(tool,peg,Vector2(0.019,0.049),Color("734020").srgb_to_linear())
		quad(tool,peg.translated_local(Vector3(-0.003,0.002,0.001)),Vector2(0.011,0.044),Color("d39a53").srgb_to_linear())
	tool.index()
	mesh = tool.commit()
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://porter_line.gdshader")
	ink.set_shader_parameter("prints",preload("res://art/letters.png"))
	mesh.surface_set_material(0,ink)

func pick(camera: Camera3D, point: Vector2) -> int:
	var ray := camera.project_ray_normal(point)
	if ray.z>=0: return -1
	var eye := camera.project_ray_origin(point)
	var hit := eye+ray*((FOCUS.z-eye.z)/ray.z)
	for j in guests.size():
		var p := (hit-center(j)).rotated(Vector3.BACK,-tilt(j))
		if absf(p.x)<=SIZE.x/2 and absf(p.y)<=SIZE.y/2: return j
		if j in stubs and absf(p.x)<=0.04 and p.y>=-0.074 and p.y<0: return j
	return -1
