extends MeshInstance3D

# Dimensions in millimetres from the bottom centre of each open sash.
# Bake both sides and the arm pivots into one indexed, shadowless surface.
const COATS := ["be4532","207762","345c99"]
const INK := "261925"
const CREAM := "ffe2a4"
const GOLD := "e8a645"
static var shared: ArrayMesh
var base := 0
var tool: SurfaceTool
var shapes := []
var side := 1
var center := 0.
var wave := false

func _init(ticket: int):
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = 9.
	extra_cull_margin = .05
	if not shared: bake()
	mesh = shared
	var coat := Color(COATS[ticket/3]).srgb_to_linear()
	var book := Color(COATS[ticket%3]).srgb_to_linear()
	set_instance_shader_parameter("coat",Vector3(coat.r,coat.g,coat.b))
	set_instance_shader_parameter("book",Vector3(book.r,book.g,book.b))

func bake():
	var ball := SphereMesh.new()
	ball.radial_segments = 12
	ball.rings = 6
	var disc := CylinderMesh.new()
	disc.radial_segments = 16
	disc.rings = 0
	disc.height = 1.
	var bead := SphereMesh.new()
	bead.radial_segments = 8
	bead.rings = 3
	shapes = [BoxMesh.new().get_mesh_arrays(),ball.get_mesh_arrays(),disc.get_mesh_arrays(),bead.get_mesh_arrays()]
	tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in [-1,1]:
		side = s
		for i in 2:
			center = .57+.38*i
			figure(i)
	var surface := tool.commit()
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://class_windows.gdshader")
	surface.surface_set_material(0,paint)
	shared = surface
	tool = null
	shapes.clear()

func piece(form: int,x,y,z,w,h,d,tint: String,tilt := 0.):
	if form==1 and w<50: form = 3
	var arrays: Array = shapes[form]
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var orient := Basis(Vector3.UP,PI if side<0 else 0.)*Basis(Vector3.BACK,tilt)
	var stretch := Vector3(w,h,d)
	var pivot := Vector3(center+.001*x*side,1.29+.001*y,side*(.546+.001*z))
	var id := 1 if tint=="coat" else 2 if tint=="book" else 0
	tool.set_color(Color(tint).srgb_to_linear() if not id else Color.WHITE)
	tool.set_uv(Vector2(side*center+0.068 if wave else 0.,id))
	for index in points.size():
		tool.set_normal(orient*(normals[index]/stretch).normalized())
		tool.add_vertex(pivot+orient*(points[index]*stretch)*.001)

	for index in arrays[Mesh.ARRAY_INDEX]: tool.add_index(base+index)
	base += points.size()

func figure(i: int):
	var coat := "coat"
	var skin := "e59e68" if i==0 else "b86c43"
	var hair := "492632" if i==0 else "271d24"
	var x := -15 if i==0 else 0
	# Lined recess covers the regular portraits in these two lower panes.
	piece(0,0,137,1,219,278,2,"35242a")
	piece(0,0,133,3,204,262,2,"293333")
	piece(1,x,55,36,139,108,77,coat)
	piece(2,x,107,41,77,16,63,CREAM)
	piece(1,x,96,76,23,24,16,GOLD)
	for y in [39,64]: piece(1,x,y,74,10,10,10,GOLD)
	for s in [-1,1]:
		piece(1,x+s*58,157,48,24,32,22,skin)
		if i: piece(1,x+s*53,118,37,34,68,46,hair)
	piece(1,x,161,52,124,124,106,skin)
	piece(1,x,189,43,132,78,112,hair)
	for s in [-1,1]:
		piece(1,x+s*42,186,77,46,33,30,hair,.45*s)
		piece(1,x+s*24,161,101,10,15,6,INK)
		piece(1,x+s*24-1,164,104,3,4,2,CREAM)
		piece(1,x+s*36,143,90,19,11,9,"c4583e")
		piece(1,x+s*5,134,100,12,4,4,"6a2923",.26*s)
	piece(1,x,150,105,12,12,10,"da8252")
	if i==0:
		piece(2,x,206,51,166,10,131,"dfa053",-.08)
		piece(2,x+2,226,51,108,34,100,"efbb67",-.08)
		piece(2,x+2,217,51,111,13,104,coat,-.08)
		piece(1,x-44,58,68,47,76,46,coat,-.31)
		piece(2,x-45,30,78,37,11,35,CREAM)
		piece(1,x-45,20,91,36,33,35,skin)
		piece(1,44,64,66,68,44,46,coat,.5)
		wave = true
		piece(2,68,104,80,34,81,34,coat)
		piece(2,68,139,80,36,12,36,CREAM)
		piece(1,68,161,80,36,41,36,skin)
		wave = false
	else:
		for s in [-1,1]:
			piece(1,s*18,225,52,52,29,27,"e95036",.32*s)
			piece(0,s*35,60,103,72,79,10,"book",.15*s)
			piece(0,s*35,101,101,70,6,10,CREAM,.15*s)
			piece(1,s*71,54,106,29,34,30,skin)
			piece(0,s*36,70,109,39,4,2,GOLD,.15*s)
			piece(0,s*36,63,109,29,2,2,CREAM,.15*s)
			piece(0,s*35,42,109,13,13,2,GOLD,PI/4)
			piece(0,s*35,42,110,8,8,2,CREAM)
		piece(0,0,55,108,7,77,7,GOLD)
	piece(0,0,3,66,241,14,132,"733722")
	piece(0,0,9,68,244,5,133,"d38c3b")
