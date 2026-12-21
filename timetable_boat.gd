extends MeshInstance3D

# Ramón's folded timetable. Its keel is on the water plane. The
# narrow lane inside the jets leaves room for the bow on a turn.
const Spring = preload("res://fountain.gd")
const RADIUS := .665
const PORTS := [1.,5.,11.,15.]
const WATER := Spring.CENTER+Vector3.UP*Spring.POOL
static var paper: ArrayMesh

static func spot(step: float, radius := RADIUS) -> Vector3:
	return WATER+Vector3.BACK.rotated(Vector3.UP,step*TAU/16.)*radius

func sail(step: float, rock := 0.):
	position = spot(step)
	rotation = Vector3(rock,step*TAU/16.,rock*.45)

static func face(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, dye: String):
	tool.set_color(Color(dye).srgb_to_linear())
	for p in [a,b,c]: tool.add_vertex(p)

func make():
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = 12.
	if not paper:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var peak := Vector3(0,.159,0)
		for side in [-1.,1.]:
			var rim := Vector3(0,.068,.076*side)
			var keel := Vector3(0,-.009,.038*side)
			face(tool,peak,rim,Vector3(.124,.042,0),"ffcc76")
			face(tool,peak,Vector3(-.124,.042,0),rim,"fff7d5")
			for end in [-1.,1.]:
				var tip := Vector3(.19*end,.102,0)
				var foot := Vector3(.11*end,-.009,.017*side)
				face(tool,keel,rim,tip,"fff6ce")
				face(tool,keel,tip,foot,"e2ac62")
				face(tool,foot,tip,Vector3(foot.x,foot.y,0),"a9532c")
				face(tool,rim,peak.lerp(rim,.94),tip,"ba3420")
				face(tool,tip,rim,tip.lerp(foot,.16),"bd3423")
			for j in 3:
				var start := peak.lerp(rim,.41+j*.14)
				var line := Vector3(.036+.011*j,0,0)
				face(tool,start-line,start+line,start+Vector3.DOWN*.009,"30342c")
		tool.generate_normals()
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		tool.set_material(mat)
		paper = tool.commit()
	mesh = paper
