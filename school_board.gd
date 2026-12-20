extends "res://planters.gd"

# Behind the platform steps, clear of the stock fence and recital bench.
const FOCUS := Vector3(21.18,1.02,1.792)
var leaf := -1

func display(chapter: int):
	if leaf==chapter: return
	if not mesh:
		position = FOCUS
		visibility_range_end = 24.
		tool = SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_uv(Vector2.ZERO)
		for side in [-1,1]:
			var x: float = side*.741
			plank(Vector3(x,-.275,-.123),Vector3(.107,1.56,.103),"794124")
			plank(Vector3(x,-.91,-.123),Vector3(.14,.29,.14),"513223")
			plank(Vector3(.855*side,0,-.011),Vector3(.072,.846,.061),"255049")
			plank(Vector3(0,.448*side,-.015),Vector3(1.79,.062,.079),"27554c")
			plank(Vector3(0,.411*side,.009),Vector3(1.646,.018,.029),"d09545")
			for y in [-.45,.45]:
				plank(Vector3(x,y,.025),Vector3(.027,.027,.012),"dfb060")
		plank(Vector3(0,0,-.04),Vector3(1.76,.891,.066),"582c20")
		plank(Vector3(0,.509,-.062),Vector3(1.902,.068,.242),"ae6736")
		plank(Vector3(0,.482,.034),Vector3(1.866,.026,.068),"693520")
		tool.set_color(Color.WHITE)
		for uv in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
			tool.set_uv(uv*.99+Vector2.ONE*.005)
			tool.add_vertex(Vector3((uv.x-.5)*1.615,(.5-uv.y)*.806,0))
		tool.generate_normals()
		tool.index()
		mesh = tool.commit()
		tool = null
		var print_stock := ShaderMaterial.new()
		print_stock.shader = preload("res://school_board.gdshader")
		print_stock.set_shader_parameter("sheets",preload("res://art/school_maps.png"))
		material_override = print_stock
	leaf = chapter
	material_override.set_shader_parameter("leaf",float(leaf))
