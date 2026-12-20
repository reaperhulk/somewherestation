extends MeshInstance3D

const SKIN := "c88656"
const HAIR := "42231e"
const LINEN := "ffedc6"
const DRESS := "a43747"
const ELBOW := Vector3(.148,.630,-.466)
const NECK := Vector3(0,.812,-.583)
const SHOULDER := Vector3(.105,.756,-.579)
var tool: SurfaceTool
var greeting: Tween

# UV2 separates the fixed dress, pivoted forearm, head and painted face.
func fit(shape: Mesh, frame: Transform3D, tone: String, part := 0, fingers := false):
	var a := shape.surface_get_arrays(0)
	var normals := frame.basis.inverse().transposed()
	tool.set_uv2(Vector2(part,0))
	for i in a[Mesh.ARRAY_INDEX]:
		var uv: Vector2 = a[Mesh.ARRAY_TEX_UV][i]
		var paint := tone
		if fingers and uv.x>.5: paint = LINEN if uv.y<.5 else "ce9131"
		tool.set_color(Color(paint).srgb_to_linear())
		tool.set_uv(uv if part==3 else Vector2.ZERO)
		tool.set_normal((normals*a[Mesh.ARRAY_NORMAL][i]).normalized())
		tool.add_vertex(frame*a[Mesh.ARRAY_VERTEX][i])

func oval(p: Vector3, span: Vector3, paint: String, part := 0, angle := 0.):
	var ball := SphereMesh.new()
	ball.radial_segments = 12 if span.x>.18 else 7
	ball.rings = 5 if span.x>.18 else 3
	fit(ball,Transform3D(Basis(Vector3.BACK,angle)*Basis.from_scale(span),p),paint,part)

func sew(a: Vector3, b: Vector3, r: float, end: float, paint: String, part := 0):
	var seam := CylinderMesh.new()
	seam.height = a.distance_to(b)
	seam.bottom_radius = r
	seam.top_radius = end
	seam.radial_segments = 10 if r>.08 else 7
	seam.rings = 0
	fit(seam,Transform3D(Basis(Quaternion(Vector3.UP,a.direction_to(b))),(a+b)*.5),paint,part)

func _init():
	visibility_range_end = 8.
	custom_aabb = AABB(Vector3(-.24,.15,-.76),Vector3(.68,.96,.59))
	tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hands := preload("res://waving_hand.gd").new().cast()
	for side in [-1,1]:
		var knee := Vector3(side*.061,.515,-.407)
		sew(knee,knee-Vector3.UP*.201,.032,.025,LINEN)
		oval(knee+Vector3(0,-.217,.021),Vector3(.072,.074,.123),"442a22")
		var shoulder := SHOULDER*Vector3(side,1,1)
		var elbow := ELBOW*Vector3(side,1,1)
		oval(shoulder,Vector3(.105,.108,.1),DRESS)
		sew(shoulder,elbow,.046,.036,DRESS,4 if side>0 else 0)
		oval(elbow,Vector3.ONE*.073,DRESS,4 if side>0 else 0)
		var wrist := elbow+Vector3(0,0,.11)
		var pivot := 1 if side>0 else 0
		sew(elbow,wrist,.035,.027,DRESS,pivot)
		var palm := Basis(Vector3.RIGHT,-PI/2)*Basis(Vector3.UP,PI if side>0 else 0.)
		fit(hands,Transform3D(palm.scaled(Vector3.ONE*.71),wrist),SKIN,pivot,true)
	oval(Vector3(0,.537,-.53),Vector3(.262,.118,.316),DRESS)
	sew(Vector3(0,.548,-.59),Vector3(0,.76,-.58),.109,.098,DRESS)
	sew(Vector3(0,.752,-.58),NECK,.101,.044,LINEN)
	sew(NECK-Vector3.UP*.024,NECK+Vector3.UP*.029,.042,.041,SKIN)
	for i in 3:
		oval(Vector3(0,.654+i*.038,-.486),Vector3.ONE*.017,"ffd679")
	fit(preload("res://face.gd").cast(),Transform3D(Basis.from_scale(Vector3(.98,.96,.94)),NECK-Vector3.UP*.652),SKIN,3)
	oval(NECK+Vector3(0,.175,-.012),Vector3(.202,.121,.223),HAIR,2)
	for side in [-1,1]:
		oval(NECK+Vector3(side*.09,.098,-.013),Vector3(.035,.053,.038),SKIN,2)
		oval(NECK+Vector3(side*.085,.136,-.063),Vector3(.071,.126,.091),HAIR,2)
		for i in 4:
			oval(NECK+Vector3(side*(.112+.006*(i%2)),.103-i*.033,-.048+i*.01),Vector3(.051,.065,.056),HAIR,2)
		oval(NECK+Vector3(side*.115,.022,.003),Vector3(.067,.03,.032),"ffc253",2,side*.37)
	var shader := ShaderMaterial.new()
	shader.shader = preload("res://lunch_guest.gdshader")
	shader.set_shader_parameter("enamel",preload("res://art/face.png"))
	shader.set_shader_parameter("neck",NECK)
	shader.set_shader_parameter("elbow",ELBOW)
	shader.set_shader_parameter("shoulder",SHOULDER)
	tool.set_material(shader)
	tool.index()
	mesh = tool.commit()
	tool = null

func pose(t: float):
	var lift := smoothstep(0.,.48,t)*(1.-smoothstep(1.55,2.13,t))
	var sweep := sin((t-.48)*TAU*1.8)*smoothstep(.32,.65,t)*(1.-smoothstep(1.39,1.7,t))
	set_instance_shader_parameter("hello",Vector3(lift*(1.59+.045*sweep),lift*(-.22+.28*sweep),smoothstep(0.,.37,t)*(1.-smoothstep(1.81,2.35,t))))

func wave():
	if greeting and greeting.is_running(): return
	greeting = create_tween()
	greeting.tween_method(pose,0.,2.35,2.35)
