extends "res://planters.gd"

# One small stand at the back of each town. The host already has a
# raised floor and a bench, so use the gap beside the dog.
const Porch = preload("res://paper_porch.gd")
const SUBJECTS := [1,2,3,5,6,7]
const CENTER := Vector3(0,.777,.047)
const ON_PORCH := Vector3(.656,.169,.824)
const ON_GROUND := Vector3(0,0,.488)
var site := -1
var subject := -1
var teacher_first := false

var sheet_id := 0

func turn(mask: int):
	sheet_id = (sheet_id+1)%3
	while sheet_id and not (mask & (1<<(sheet_id-1))):
		sheet_id = (sheet_id+1)%3
	var mat := material_override as ShaderMaterial
	mat.set_shader_parameter("sketches",load("res://art/class_prints.svg") if sheet_id else preload("res://art/homework.svg"))
	mat.set_shader_parameter("sheet",sheet_id)

func aim() -> Vector3:
	return transform*CENTER

func exhibit(room,town: int):
	var first: bool = room.arrival(town,true)<room.arrival(town,false)
	var key := -1
	for row in room.keeps:
		if row[1]/3==town: key = room.kept(row[1])
	var hosted: bool = town==room.host
	var origin: Vector3 = Porch.SITES[town]+Basis(Vector3.UP,Porch.ANGLES[town])*(ON_PORCH if hosted else ON_GROUND)
	if site==town and subject==key and teacher_first==first and position.is_equal_approx(origin): return
	site = town
	subject = key
	teacher_first = first
	position = origin
	rotation.y = Porch.ANGLES[site]
	visibility_range_end = 11.
	visibility_range_end_margin = 1.
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_uv(Vector2(-1,0))
	var paint: String = Porch.PAINT[site]
	for side in [-1,1]:
		for z in [-.101,.101]:
			plank(Vector3(.212*side,.284,z),Vector3(.038,.568,.038),paint)
		plank(Vector3(.212*side,.173,0),Vector3(.036,.038,.204),paint)
	plank(Vector3(0,.174,0),Vector3(.399,.032,.026),"67381c")
	plank(Vector3(0,.539,0),Vector3(.494,.06,.227),paint)
	plank(Vector3(0,.587,0),Vector3(.562,.038,.292),"aa6031")
	plank(Vector3(0,.795,0),Vector3(.508,.378,.046),"64341e")
	for side in [-1,1]:
		plank(Vector3(.241*side,.795,.025),Vector3(.022,.378,.019),paint)
		plank(Vector3(0,.795+.181*side,.026),Vector3(.462,.016,.019),paint)
		plank(Vector3(0,.795+.17*side,.031),Vector3(.46,.006,.007),Porch.GOLD)
	plank(Vector3(0,.795,.025),Vector3(.438,.328,.006),"c79e66")
	var slot := SUBJECTS.find(subject)
	tool.set_color(Color.WHITE)
	for uv in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
		tool.set_uv((Vector2(slot%3,slot/3)+Vector2(.005,.005)+uv*.99)/Vector2(3,2))
		tool.add_vertex(Vector3((uv.x-.5)*.436,.795+(.5-uv.y)*.326,.0285))
	tool.set_uv(Vector2(-1,0))
	for side in [-1,1]:
		plank(Vector3(.181*side,.944,.031),Vector3(.013,.012,.006),Porch.GOLD)
	# Lay the pencil on the visitor's side if the coach arrived first.
	var direction := 1 if first else -1
	plank(Vector3(.041*direction,.615,.091),Vector3(.254,.018,.018),"ca7622")
	plank(Vector3(.176*direction,.615,.091),Vector3(.016,.017,.017),"eaba77")
	plank(Vector3(.188*direction,.615,.091),Vector3(.009,.009,.009),"29202a")
	lathe(Vector3(-.186*direction,.606,.085),[[0.,.033],[.036,.035],[.05,.018],[.062,.018],[.062,0.]],["203544","314b4e","bd8740","281815"],10)
	tool.generate_normals()
	tool.index()
	mesh = tool.commit()
	tool = null
	if not material_override:
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://homework.gdshader")
		mat.set_shader_parameter("sketches",preload("res://art/homework.svg"))
		mat.set_shader_parameter("grain",load("res://art/timber.png"))
		material_override = mat
