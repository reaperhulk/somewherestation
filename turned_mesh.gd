extends MeshInstance3D

var surface: SurfaceTool

func plank(center: Vector3, size: Vector3, color: String):
	var block := BoxMesh.new()
	block.size = size
	var arrays := block.surface_get_arrays(0)
	surface.set_color(Color(color).srgb_to_linear())
	for i in arrays[Mesh.ARRAY_INDEX]:
		surface.set_normal(arrays[Mesh.ARRAY_NORMAL][i])
		surface.add_vertex(center+arrays[Mesh.ARRAY_VERTEX][i])

func point(center: Vector3, profile: Vector2, slope: Vector2, i: float, sides := 24):
	var angle := TAU*i/sides
	var radial := Vector3(sin(angle),0,cos(angle))
	surface.set_normal(radial*slope.y-Vector3.UP*slope.x)
	surface.add_vertex(center+radial*profile.x+Vector3.UP*profile.y)
