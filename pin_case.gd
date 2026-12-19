extends MeshInstance3D

# Each pin is struck in relief. The two rows of enamel work correspond to
# passenger and freight replies. The frame samples plain white in the margin.
const WHITE := Vector2(0.065/9,0.065/2)
const GOLD := "e5a24b"
const RIM := "ffdc80"
const FOCUS := Vector3(-4.58,0.616,4.1)
var tool: SurfaceTool
var count := 0

func vertex(p: Vector3, uv := WHITE):
	tool.set_uv(uv)
	tool.add_vertex(p)

func quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,paint: String):
	tool.set_color(Color(paint).srgb_to_linear())
	vertex(a)
	vertex(b)
	vertex(c)
	vertex(a)
	vertex(c)
	vertex(d)

func panel(x: float, y: float, w: float, h: float, z: float, paint: String):
	var p := Vector3(x-w/2,y+h/2,z)
	var right := Vector3.RIGHT*w
	var down := Vector3.DOWN*h
	quad(p,p+right,p+right+down,p+down,paint)

func pin(x: float, slot: int, freight: bool):
	var center := Vector3(x,-0.026,0.041)
	var uv := Vector2(slot+0.5,1.5 if freight else 0.5)
	var grid := Vector2(9,2)
	var steps := 24
	for k in steps:
		var a := Vector3.UP.rotated(Vector3.FORWARD,TAU*k/steps)
		var b := Vector3.UP.rotated(Vector3.FORWARD,TAU*(k+1)/steps)
		var edge := center-Vector3.BACK*0.004
		var back := center-Vector3.BACK*0.012
		quad(back+a*0.058,back+b*0.058,edge+b*0.058,edge+a*0.058,"985732")
		quad(edge+a*0.058,edge+b*0.058,center+b*0.054,center+a*0.054,RIM if a.y>0 else GOLD)
		tool.set_color(Color.WHITE)
		vertex(center,uv/grid)
		vertex(center+a*0.054,(uv+Vector2(a.x,-a.y)*0.5)/grid)
		vertex(center+b*0.054,(uv+Vector2(b.x,-b.y)*0.5)/grid)

static func offset(slot: int) -> float:
	return (slot/3-1)*0.398+(slot%3-1)*0.121

func mount(mail):
	count = mail.count()
	position = FOCUS
	rotation.y = -PI/2
	tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Return the case to the wall behind the panel moulding.
	var corners := [Vector3(-0.629,0.181,0),Vector3(0.629,0.181,0),Vector3(0.629,-0.181,0),Vector3(-0.629,-0.181,0)]
	for i in 4:
		var a: Vector3 = corners[i-1]
		var b: Vector3 = corners[i]
		quad(a+Vector3.FORWARD*0.156,b+Vector3.FORWARD*0.156,b,a,"63361e")
	panel(0,0,1.258,0.362,0,"472216")
	panel(0,0,1.224,0.332,0.006,GOLD)
	panel(0,0,1.21,0.317,0.009,"773d22")
	for town in 3:
		var middle := (town-1)*0.398
		panel(middle,0,0.382,0.283,0.012,"e7ab57")
		panel(middle,0,0.375,0.274,0.014,"14212b")
		panel(middle,-0.004,0.366,0.251,0.015,"233638")
		for job in 3:
			var slot := town*3+job
			var x := offset(slot)
			panel(x,0.083,0.086,0.022,0.021,"120f13")
			panel(x,0.09,0.081,0.013,0.024,GOLD)
			if not mail.dates[slot]:
				continue
			panel(x,0.043,0.067,0.083,0.026,["ac3729","1e826c","375793"][town])
			for side in [-1,1]:
				panel(x+side*0.024,0.043,0.005,0.083,0.027,"f7d794")
			pin(x,slot,mail.dates[slot]<0)
	tool.generate_normals()
	tool.index()
	mesh = tool.commit()
	tool = null
	if not material_override:
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.albedo_texture = preload("res://art/pins.svg")
		mat.roughness = 0.45
		material_override = mat
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		visibility_range_end = 9.0
