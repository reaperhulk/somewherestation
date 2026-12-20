extends MeshInstance3D

# The tank, bunker and load move as one. Keep them in one cached surface.
static var casting: ArrayMesh
static var distant: ArrayMesh
var small := false
var colors := Vector3.ZERO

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
		paint.set_shader_parameter("hatch",preload("res://water_crane.gd").HATCH.x)
		casting = build(9,7,paint)
		distant = build(5,4,paint)
	mesh = casting

# One near lump spans about 0.14 units. Change the grid below four
# internal pixels per lump and keep the current grid in the overlap.
func select_detail(depth: float, pixels_at_unit_depth: float):
	var reduced := depth*(32. if small else 27.)>pixels_at_unit_depth
	if reduced==small: return
	small = reduced
	mesh = distant if small else casting

func build(cols: int, rows: int, paint: ShaderMaterial) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var box := BoxMesh.new().get_mesh_arrays()
	panel(tool,box,Vector3(0,0.64,0),Vector3(2.12,0.21,1.04),0)
	panel(tool,box,Vector3(0,1.06,0),Vector3(1.99,0.74,1.01),1)
	for x in [-0.965,0.31]:
		panel(tool,box,Vector3(x,1.49,0),Vector3(0.05,0.19,0.965),2)
	for z in [-0.466,0.466]:
		panel(tool,box,Vector3(-0.3275,1.467,z),Vector3(1.23,0.13,0.034),2)
	load_coal(tool,cols,rows)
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
