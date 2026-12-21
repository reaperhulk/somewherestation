extends MeshInstance3D

# All three lengths of cord share a single surface. Build on arrival,
# then leave the breeze to the vertex shader.
const CLOTH := preload("res://bunting.gd").CLOTH
const CENTERS := [-5.15,-1.07,3.01]
const Z := 1.97
const TOP := 2.425
const DROP := .344
const PITCH := .317
const WIDTH := .275
var mask := 0
var pieces := 0
var surface: SurfaceTool

func _init():
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = 29.
	visibility_range_end_margin = 2.
	extra_cull_margin = .16
	var fabric := ShaderMaterial.new()
	fabric.shader = preload("res://fair_line.gdshader")
	fabric.set_shader_parameter("cuts",preload("res://art/fair_badges.svg"))
	material_override = fabric

func mount(dates: Array):
	var earned := 0
	for i in 18:
		if dates[i]: earned |= 1<<i
	if earned==mask: return
	mask = earned
	pieces = 0
	surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for town in 3:
		if not (mask & (63<<(6*town))): continue
		var x: float = CENTERS[town]
		for side in [-1,1]:
			var foot := Vector3(x+side*1.03,1.62,Z)
			post(foot,.85,.023,Color("8e502f"))
			post(foot+Vector3.UP*.85,.05,.032,Color("e2aa4c"))
		for k in 8:
			var a := knot(x,k/4.-1.)
			var b := knot(x,(k+1)/4.-1.)
			var down := Vector3.DOWN*.014
			surface.set_color(Color("e6b36b").srgb_to_linear())
			surface.set_normal(Vector3.BACK)
			surface.set_uv2(Vector2.ZERO)
			for point in [a,b,b+down,a,b+down,a+down]: surface.add_vertex(point)
		for j in 6:
			var index := town*6+j
			if mask & (1<<index):
				pennant(x,index)
				pieces += 1
	surface.index()
	mesh = surface.commit()
	surface = null

# One of the same cloth patterns hangs from a wayside signal arm.
func signal_flag(index: int):
	surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	pennant(0.,index,true)
	surface.index()
	mesh = surface.commit()
	surface = null
	position = Vector3(0,0,-.445)
	rotation.y = PI/2
	scale = Vector3(2.52,1.74,1.)

func post(foot: Vector3, height: float, radius: float, color: Color):
	surface.set_color(color.srgb_to_linear())
	surface.set_uv2(Vector2.ZERO)
	surface.set_uv(Vector2.ZERO)
	var up := Vector3.UP*height
	for side in 5:
		var a := Vector3.RIGHT.rotated(Vector3.UP,TAU*side/5.)
		var b := Vector3.RIGHT.rotated(Vector3.UP,TAU*(side+1)/5.)
		for corner in [0,3,1,0,2,3]:
			var direction := b if corner%2 else a
			surface.set_normal(direction)
			surface.add_vertex(foot+direction*radius+up*(corner/2))
		surface.set_normal(Vector3.UP)
		for point in [a,b,Vector3.ZERO]: surface.add_vertex(foot+up+point*radius)

static func knot(x: float, t: float) -> Vector3:
	return Vector3(x+1.03*t,TOP-.109*(1.-t*t),Z)

# Interpolate between actual knots, so every top corner touches the cord.
static func hem(x: float, offset: float) -> Vector3:
	var t := offset/1.03
	var start := floorf(t*4.)*.25
	return knot(x,start).lerp(knot(x,start+.25),(t-start)*4.)

func pennant(x: float, index: int, straight := false):
	var cut := index%3
	surface.set_color(Color(CLOTH[cut]).srgb_to_linear())
	surface.set_uv2(Vector2(1+index/3,index))
	surface.set_normal(Vector3.BACK)
	var center := (index%6-2.5)*PITCH
	for column in 4:
		for row in 2:
			for corner in [0,1,3,0,3,2]:
				var u: float = (column+corner%2)*.25
				var v: float = (row+corner/2)*.34
				if row+corner/2==2:
					var outside := absf(u-.5)*2.
					v = [1.-.24*outside,.71+.29*outside,.93][cut]
				surface.set_uv(Vector2(u,v))
				var top := Vector3((u-.5)*WIDTH,0,0) if straight else hem(x,center+(u-.5)*WIDTH)
				surface.add_vertex(top+Vector3.DOWN*(.009+DROP*v))

static func target(town: int) -> Vector3:
	return Vector3(CENTERS[town],2.13,Z)

static func center(index: int) -> Vector3:
	return hem(CENTERS[index/6],(index%6-2.5)*PITCH)+Vector3(0,-.147,.028)

func step(index: int, delta: int) -> int:
	for n in range(1,19):
		var slot := posmod(index+n*delta,18)
		if mask & (1<<slot): return slot
	return -1

func pick(camera: Camera3D, point: Vector2, town: int) -> int:
	var ray := camera.project_ray_normal(point)
	if ray.z>=0: return -1
	var eye := camera.project_ray_origin(point)
	var at := eye+ray*((Z+.028-eye.z)/ray.z)
	var slot := roundi((at.x-CENTERS[town])/PITCH+2.5)
	if slot not in range(6): return -1
	var index := town*6+slot
	if not mask & (1<<index): return -1
	var offset := at-center(index)
	if absf(offset.x)>.151 or absf(offset.y)>.16: return -1
	return index
