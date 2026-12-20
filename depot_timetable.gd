extends MeshInstance3D

# The existing route-list case is 0.546 by 0.614. Pin the sheet just
# above its painted field, leaving the wooden moulding visible.
const FOCUS := Vector3(-.12,1.21,5.258)
const SCALE := .00058
const SIZE := Vector2(900,1000)
const ATLAS := Vector2(1440,1080)
const FIRST := Vector2(204,333)
const SLOT := Vector2(216,180)
const TYPE := ["local","bend","east","west","limited","canyon","flyer","halt","flats"]
var dates := []
var tool: SurfaceTool
var pressed := Vector2.INF

static func center(key: int) -> Vector3:
	var p := FIRST+SLOT*Vector2(key%3+.5,key/3+.5)-SIZE*.5
	return FOCUS+Vector3(p.x,-p.y,0.)*SCALE

static func pick(camera: Camera3D,pixel: Vector2) -> int:
	var ray := camera.project_ray_normal(pixel)
	if ray.z>=0.: return -1
	var hit = Plane(Vector3.BACK,FOCUS.z).intersects_ray(camera.project_ray_origin(pixel),ray)
	if hit==null: return -1
	var cell := (Vector2(hit.x-FOCUS.x,FOCUS.y-hit.y)/SCALE+SIZE*.5-FIRST)/SLOT
	if cell.x<0 or cell.y<0 or cell.x>=3 or cell.y>=3: return -1
	return int(cell.x)+3*int(cell.y)

func strip(x: float,y: float,w: float,h: float,source := Rect2()):
	if w<=0.: return
	var origin := Vector2(x,y)
	var span := Vector2(w,h)
	if source.size==Vector2.ZERO: source = Rect2(origin,span)
	for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
		var p: Vector2 = origin+span*corner
		tool.set_uv((source.position+source.size*corner)/ATLAS)
		tool.set_uv2(p/SIZE)
		tool.add_vertex(Vector3(p.x-450.,500.-p.y,0.)*SCALE)

func mark(x: float,y: float,day: int):
	if not day:
		strip(x,y,212,50,Rect2(1082,820,320,86))
		return
	var number := str(day)
	var width := minf(30.,132./number.length())
	var margin := (140.-width*number.length())*.5
	strip(x,y,margin,50)
	strip(x+margin,y,72,50,Rect2(949,822,122,85))
	for i in number.length():
		strip(x+margin+72+width*i,y,width,50,Rect2(929+46*int(number[i]),743,46,82))
	strip(x+212-margin,y,margin,50)

func display(proof):
	if dates==proof.days: return
	dates = proof.days.duplicate()
	position = FOCUS
	visibility_range_end = 11.
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.BACK)
	# Adjacent paper strips share edges. No coplanar decals or viewport.
	strip(0,0,900,333)
	strip(0,333,204,540)
	strip(852,333,48,540)
	strip(0,873,900,127)
	for key in 9:
		var i := TYPE.find(proof.lines[key])
		var x := 204+216*(key%3)
		var y := 333+180*(key/3)
		strip(x,y,216,3)
		strip(x,y+3,212,122,Rect2(944+246*(i%2),14+144*(i/2),212,122))
		mark(x,y+125,dates[key])
		strip(x+212,y+3,4,172)
		strip(x,y+175,216,5)
	tool.index()
	mesh = tool.commit()
	tool = null
	if not material_override:
		var ink := ShaderMaterial.new()
		ink.shader = preload("res://depot_timetable.gdshader")
		ink.set_shader_parameter("page",preload("res://art/timetable.svg"))
		material_override = ink
