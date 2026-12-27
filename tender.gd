extends MeshInstance3D

# The tank, bunker and load move as one. Keep them in one cached surface.
static var casting: ArrayMesh
static var distant: ArrayMesh
static var detailed: ArrayMesh
var trucks := false
var small := false
var colors := Vector3.ZERO
var plates := Vector3.ZERO
var service_mark := Vector2i(-1,0)
var pressed := Vector2.INF

func sign_service(c):
	var city := -1
	# Fourth work secures a special. The fair is certain as soon as
	# the sixth neighbouring site opens, even before the last home work.
	if c.home>=0:
		for town in 3:
			if c.built.count(town)>=4: city = town
		if city<0 and c.built.size()>=8: city = 3
	var mark := Vector2i(city,c.outings.panels)
	if mark==service_mark: return
	service_mark = mark
	set_instance_shader_parameter("service_mark",Vector2(mark))

func on_sign(camera: Camera3D,point: Vector2) -> bool:
	var inverse := global_transform.affine_inverse()
	var eye := inverse*camera.project_ray_origin(point)
	var ray := inverse.basis*camera.project_ray_normal(point)
	if absf(eye.z)<=.52 or ray.z*eye.z>=0.: return false
	var hit := eye+ray*((signf(eye.z)*.52-eye.z)/ray.z)
	return absf(hit.x)<.48 and absf(hit.y-.665)<.075

func click(game,event: InputEventMouseButton) -> bool:
	var start := pressed
	pressed = Vector2.INF
	var c = game.service.council
	if game.moving or not c.finished() or not on_sign(game.camera,event.position): return false
	if event.pressed: pressed = event.position
	elif start.distance_to(event.position)<5.:
		game.desk.open("town_special" if c.outings.host<0 else "excursions")
	return true

func fit_plates(fitted: Array):
	var scheme := Vector3.ZERO
	for i in 3:
		if fitted[i]>=0: scheme[i] = 1+fitted[i]%2
	if scheme==plates: return
	plates = scheme
	set_instance_shader_parameter("works",scheme)

var glint := Vector3.ZERO

func illuminate(light: Vector3):
	if glint==light: return
	glint = light
	set_instance_shader_parameter("glint",light)

func decorate(order: Vector3):
	if order==colors: return
	colors = order
	set_instance_shader_parameter("inlays",colors)

func _init():
	if not casting:
		var paint := ShaderMaterial.new()
		paint.shader = preload("res://tender.gdshader")
		paint.set_shader_parameter("wood",preload("res://art/timber.png"))
		paint.set_shader_parameter("chips",preload("res://art/ballast.png"))
		paint.set_shader_parameter("steel",preload("res://art/rolled_steel.png"))
		paint.set_shader_parameter("lining",preload("res://art/tender.png"))
		paint.set_shader_parameter("names",preload("res://art/sill.svg"))
		paint.set_shader_parameter("hatch",preload("res://water_crane.gd").HATCH.x)
		casting = build(9,7,paint)
		detailed = build(9,7,paint,true)
		distant = build(5,4,paint)
	mesh = casting

# One near lump spans about 0.14 units. Change the grid below four
# internal pixels per lump and keep the current grid in the overlap.
func select_detail(depth: float, pixels_at_unit_depth: float, axle_depth := INF):
	var reduced := depth*(32. if small else 27.)>pixels_at_unit_depth
	# Keep the underframe only while a .39 wheel spans about 24 pixels.
	var near := not reduced and pixels_at_unit_depth*.39>axle_depth*(22. if trucks else 26.)
	if reduced==small and near==trucks: return
	trucks = near
	small = reduced
	mesh = distant if small else (detailed if trucks else casting)

func build(cols: int, rows: int, paint: ShaderMaterial, fitted := false) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var box := BoxMesh.new().get_mesh_arrays()
	panel(tool,box,Vector3(0,.665,0),Vector3(2.12,.16,1.04),0)
	panel(tool,box,Vector3(0,1.06,0),Vector3(1.99,0.74,1.01),1)
	for x in [-0.965,0.31]:
		panel(tool,box,Vector3(x,1.49,0),Vector3(0.05,0.19,0.965),2)
	for z in [-0.466,0.466]:
		panel(tool,box,Vector3(-0.3275,1.467,z),Vector3(1.23,0.13,0.034),2)
	load_coal(tool,cols,rows)
	if fitted:
		underframe(tool,box)
		strapping(tool,box)
	tool.index()
	tool.set_material(paint)
	return tool.commit()

func panel(tool: SurfaceTool, box: Array, center: Vector3, size: Vector3, finish: int):
	for i in box[Mesh.ARRAY_INDEX]:
		# The walls carry the height of the rolled edge. On the tank,
		# distinguish the filler deck (-1) from the lettered sides (1).
		var axis: Vector3 = box[Mesh.ARRAY_NORMAL][i]
		var detail := center.y+size.y*.5 if finish==2 else absf(axis.z)-maxf(axis.y,0.)
		tool.set_uv(Vector2(finish,detail))
		tool.set_normal(axis)
		tool.add_vertex(center+box[Mesh.ARRAY_VERTEX][i]*size)

# Use the same near mesh as the trucks. The cap meets the uprights
# at y=1.532 and each strap sits flush against the timber or bunker.
func strapping(tool: SurfaceTool, box: Array):
	for side in [-1.,1.]:
		for x in [-.97,-.53,.53,.97]:
			strap(tool,box,Vector3(x,.665,.52*side),Vector3(.082,.16,.018),7)
		for x in [-.8975,-.5175,-.1375,.2425]:
			strap(tool,box,Vector3(x,1.481,.483*side),Vector3(.046,.102,.014),8)
		strap(tool,box,Vector3(-.3275,1.545,.449*side),Vector3(1.225,.026,.053),9)

func strap(tool: SurfaceTool, box: Array, base: Vector3, size: Vector3, finish: int):
	var side := signf(base.z)
	for i in box[Mesh.ARRAY_INDEX]:
		var axis: Vector3 = box[Mesh.ARRAY_NORMAL][i].round()
		if finish!=9 and axis.z*side<0.: continue
		var u: Vector3 = box[Mesh.ARRAY_VERTEX][i]
		tool.set_uv(Vector2(finish,u.x*size.x))
		tool.set_normal(axis)
		tool.add_vertex(base+u*size+Vector3(0,0,side*.5*size.z))

# Each pair of journals rests on a bent strap. Shear the strap sections
# so their ends meet exactly. Leave off the buried ends at each joint.
func underframe(tool: SurfaceTool, box: Array):
	for center in [-.53,.53]:
		for side in [-1.,1.]:
			var hub := Vector3(center,0.,side*.551)
			bar(tool,box,hub+Vector3.UP*.565,Vector3(.57,.046,.086),4)
			bar(tool,box,hub+Vector3.UP*.414,Vector3(.143,.256,.067),6)
			bar(tool,box,hub+Vector3.UP*.271,Vector3(.17,.03,.086),4,0.,true)
			for sign_x in [-1.,1.]:
				bar(tool,box,hub+Vector3(.21*sign_x,.437,0),Vector3(.122,.21,.086),5)
				bar(tool,box,hub+Vector3(.117*sign_x,.294,0),Vector3(.064,.03,.086),4,.046*sign_x,true)
				bar(tool,box,hub+Vector3(.21*sign_x,.317,0),Vector3(.122,.03,.086),4,0.,false,sign_x)
				bar(tool,box,hub+Vector3(.106*sign_x,.414,0),Vector3(.026,.258,.062),4)

func bar(tool: SurfaceTool, box: Array, center: Vector3, size: Vector3, kind: int, rise := 0., open := false, outer := 0.):
	for i in box[Mesh.ARRAY_INDEX]:
		# Decode compressed box normals before dropping buried faces.
		var axis: Vector3 = box[Mesh.ARRAY_NORMAL][i].round()
		if (open and axis.x!=0.) or axis.x*outer<0.: continue
		if kind in [5,6] and axis.y!=0.: continue
		var u: Vector3 = box[Mesh.ARRAY_VERTEX][i]
		tool.set_uv(Vector2(kind,u.x))
		tool.set_normal(Vector3(axis.x-axis.y*rise/size.x,axis.y,axis.z).normalized())
		tool.add_vertex(center+u*size+Vector3.UP*(u.x*rise))

func load_coal(tool: SurfaceTool, cols: int, rows: int):
	# Jitter the shared valleys, then split each lump along a short ridge.
	# Sink the outer row into the bunker walls to seal the silhouette.
	var rng := RandomNumberGenerator.new()
	rng.seed = 902
	var seams := PackedVector3Array()
	for row in rows+1:
		for col in cols+1:
			var u := (col+(0. if col in [0,cols] else rng.randf_range(-0.235,0.235)))/cols
			var v := (row+(0. if row in [0,rows] else rng.randf_range(-0.235,0.235)))/rows
			var mound := sin(PI*u)*sin(PI*v)*(1.+.16*sin(8.*u+4.*v))
			seams.append(Vector3(-0.95+1.245*u,1.453+0.208*mound+rng.randf_range(0.,0.063),0.922*v-0.461))
	for row in rows:
		for col in cols:
			var i := row*(cols+1)+col
			var corners := [seams[i],seams[i+1],seams[i+cols+2],seams[i+cols+1]]
			if rng.randf()<0.5: corners.push_back(corners.pop_front())
			var a: Vector3 = corners[0]
			var b: Vector3 = corners[1]
			var c: Vector3 = corners[2]
			var d: Vector3 = corners[3]
			# Broad tilted plates sit among smaller broken chips. Both ends
			# share the same lift, with a little independent pitch.
			var lift := rng.randf_range(.012,.066)
			var p := a.lerp(d,rng.randf_range(.28,.72)).lerp((b+c)*.5,.19)+Vector3.UP*lift
			var q := b.lerp(c,rng.randf_range(.28,.72)).lerp((a+d)*.5,.19)+Vector3.UP*(lift+rng.randf_range(-.018,.018))
			var shade := rng.randf_range(.60,1.)
			for face in [[a,b,q],[a,q,p],[b,c,q],[c,d,p],[c,p,q],[d,a,p]]:
				tool.set_normal((face[2]-face[0]).cross(face[1]-face[0]).normalized())
				for point in face:
					tool.set_uv(Vector2(3.,shade if point==p or point==q else .39))
					tool.add_vertex(point)
