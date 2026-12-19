extends MeshInstance3D

# One indexed surface for three articulated, painted miniatures.
const GOLD = "edaf48"
const INK = "242235"
const COAT = "a42525"
static var shared_trio: ArrayMesh
static var wide_trio: ArrayMesh
var small := false
var tool := SurfaceTool.new()
var head: Array
var player := 0
var joint := 0
var beat := -1.0

func profile(base: Vector3, axis: Vector3, rings: Array, tint: String, sides := 8, depth := 1.0):
	# Keep every joint and paint boundary in the wide view. Thin tubes
	# need fewer sides than the bell, shoulders or brim of a cap.
	if small:
		sides = 4 if sides<=6 else (6 if sides<=10 else 8)
	# UV holds the moving joint. UV2.y marks the dress coat or the
	# face atlas so all three players can stay in a single draw.
	var coat := tint==COAT and joint==1 and not small
	var finish := Vector2(float(tint==GOLD),-1. if coat else 0.)
	var along := axis.normalized()
	var right := Vector3.RIGHT if absf(along.x)<0.01 else along.cross(Vector3.BACK).normalized()
	var back := right.cross(along)
	var paint := Color(tint).srgb_to_linear()
	for row in range(1,rings.size()):
		var length: float = rings[row].x-rings[row-1].x
		var slope: float = rings[row-1].y-rings[row].y
		# A ring on the axis has just one position. Keep the surviving
		# triangle's original corner so its normal is unchanged.
		var corners := [0,1,2,1,3,2]
		if rings[row-1].y==0.: corners = [1,3,2]
		elif rings[row].y==0.: corners = [0,1,2]
		for i in sides:
			for k in corners:
				var ring: Vector2 = rings[row-1+k/2]
				var angle: float = TAU*((i+k%2)%sides)/sides
				var radial := right*cos(angle)+back*sin(angle)*depth
				var normal := right*cos(angle)+back*sin(angle)/depth
				tool.set_normal((normal*length+along*slope).normalized())
				tool.set_color(paint)
				tool.set_uv(Vector2(player,joint))
				tool.set_uv2(finish)
				tool.add_vertex(base+along*ring.x+radial*ring.y)

func rod(a: Vector3, b: Vector3, radius: float, tint: String, sides := 6):
	profile(a,b-a,[Vector2(0,radius),Vector2(a.distance_to(b),radius)],tint,sides)

func oval(p: Vector3, radius: float, h: float, tint: String, depth := 1.0):
	if radius<0.025:
		profile(p,Vector3.UP,[Vector2(-h,0),Vector2(0,radius),Vector2(h,0)],tint,5,depth)
		return
	profile(p,Vector3.UP,[Vector2(-h,0),Vector2(-h*0.45,radius),Vector2(h*0.45,radius),Vector2(h,0)],tint,8,depth)

func horn():
	var bass := player==2
	var mouth := Vector3(0,0.747,0.092)
	var end := Vector3(0.119,1.042,0.23) if bass else Vector3(0,0.759,0.526)
	var neck := Vector3(0.119,0.61,0.23) if bass else mouth
	var size := 0.147 if bass else 0.096
	var path := [mouth,Vector3(-0.072,0.742,0.254),Vector3(-0.072,0.456,0.238),Vector3(0.119,0.456,0.23),neck] if bass else [Vector3(0,0.75,0.185),Vector3(0,0.65,0.185),Vector3(0,0.65,0.388),Vector3(0,0.757,0.388)]
	for i in range(1,path.size()):
		rod(path[i-1],path[i],0.024 if bass and i>1 else 0.013,GOLD)
	var length := end.distance_to(neck)
	profile(neck,end-neck,[Vector2(0,0.014),Vector2(length-0.13,0.024),Vector2(length-0.05,size*0.51),Vector2(length,size),Vector2(length+0.009,size-0.008)],GOLD,14)
	profile(end,end-neck,[Vector2(0.009,size-0.008),Vector2(-0.045,size*0.44),Vector2(-0.096,0)],"69390e",14)
	for i in 3:
		var p := Vector3(-0.039+0.032*i,0.57,0.268) if bass else Vector3(0,0.638,0.246+0.038*i)
		rod(p,p+Vector3.UP*0.151,0.012,GOLD)
		rod(p+Vector3.UP*0.151,p+Vector3.UP*0.161,0.018,"eedeb8")

func musician():
	var skin: String = ["cc8861","b5764b","925032"][player]
	joint = 0
	profile(Vector3(0,-0.008,0.03),Vector3.UP,[Vector2(0,0.185),Vector2(0.001,0)],"52261b",10,0.69)
	for side in [-1,1]:
		var foot := Vector3(0.078*side,0.043,0.016*side)
		rod(foot,foot+Vector3.UP*0.4,0.055,INK,8)
		oval(foot+Vector3.BACK*0.035,0.062,0.048,"271e20",1.55)
	joint = 1
	profile(Vector3.ZERO,Vector3.UP,[Vector2(0.37,0.15),Vector2(0.49,0.132),Vector2(0.641,0.164),Vector2(0.69,0.091)],COAT,10,0.78)
	rod(Vector3.UP*0.67,Vector3.UP*0.721,0.091,INK,10)
	rod(Vector3.UP*0.68,Vector3.UP*0.694,0.097,GOLD,10)
	if small:
		for row in 4:
			for side in [-1,1]:
				oval(Vector3(side*0.047,0.47+row*0.052,0.106+0.005*row),0.012,0.012,GOLD)
		oval(Vector3.UP*0.787,0.101,0.13,skin)
		for side in [-1,1]:
			oval(Vector3(0.041*side,0.805,0.091),0.012,0.014,INK)
			oval(Vector3(0.092*side,0.826,0),0.027,0.065,"402721",2.3)
		oval(Vector3(0,0.772,0.101),0.017,0.022,skin)
	else:
		tool.set_color(Color(skin).srgb_to_linear())
		tool.set_uv(Vector2(player,joint))
		for i in head[Mesh.ARRAY_INDEX]:
			tool.set_uv2(head[Mesh.ARRAY_TEX_UV][i]+Vector2.DOWN)
			tool.set_normal(head[Mesh.ARRAY_NORMAL][i])
			tool.add_vertex(head[Mesh.ARRAY_VERTEX][i])
	profile(Vector3.UP*0.871,Vector3.UP,[Vector2(0,0.159),Vector2(0.019,0.159),Vector2(0.019,0.113),Vector2(0.119,0.127),Vector2(0.125,0)],INK,12)
	rod(Vector3.UP*0.904,Vector3.UP*0.924,0.121,GOLD,12)
	joint = 2
	for side in [-1,1]:
		var shoulder := Vector3(0.135*side,0.629,0)
		var elbow := Vector3(0.21*side,0.506,0.13)
		var hand := Vector3(0.055*side,0.705+0.035*side,0.279)
		if player==2:
			hand = Vector3(0.089*side,0.637+0.042*side,0.242)
		oval(shoulder,0.06,0.065,COAT)
		rod(shoulder,elbow,0.058,COAT,8)
		oval(elbow,0.057,0.057,COAT)
		rod(elbow,hand,0.047,COAT,8)
		rod(elbow.lerp(hand,0.72),elbow.lerp(hand,0.81),0.051,GOLD,8)
		oval(hand,0.051,0.054,skin)
	horn()

func build(reduced: bool) -> ArrayMesh:
	small = reduced
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 3:
		player = i
		musician()
	tool.index()
	var result := tool.commit()
	tool.clear()
	return result

func select_detail(depth: float, pixels_at_unit_depth: float):
	var reduced := depth*(80. if small else 68.)>pixels_at_unit_depth
	if reduced==small: return
	small = reduced
	mesh = wide_trio if small else shared_trio

func _init():
	if shared_trio==null:
		wide_trio = build(true)
		# Keep the bridge of the nose and jaw, simplifying the nape
		# beneath the uniform cap. Reuse the same cast for all seats.
		const Face = preload("res://face.gd")
		var sections := []
		for i in [1,2,4,5,6,7,8,10]: sections.append(Face.PROFILE[i])
		head = Face.cast(sections,[-180,-125,-88,-55,-32,-14,-6,0,6,14,32,55,88,125,180]).surface_get_arrays(0)
		shared_trio = build(false)
		head.clear()
	mesh = shared_trio
	var material := ShaderMaterial.new()
	material.shader = preload("res://players.gdshader")
	material.set_shader_parameter("enamel",preload("res://art/face.png"))
	material_override = material
	# Vertex shader offsets spread the players across the stage.
	custom_aabb = AABB(Vector3(-1,-0.04,-0.45),Vector3(2,1.43,1.3))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func conduct(seconds: float):
	var next := seconds*112.0/60.0 if seconds>=0 else -1.0
	if beat!=next:
		beat = next
		material_override.set_shader_parameter("beat",beat)
