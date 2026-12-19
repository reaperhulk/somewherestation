extends MeshInstance3D

# One painted wooden train on the freight office crates. Build only when
# the crew gives a new piece or the street is restored from a save.
const WOOD := "c58140"
const GOLD := "ffca62"
const BLACK := "27212a"
const PAINT := ["b23223","167054","245587"]
var pieces := 0
var surface: SurfaceTool
var block: BoxMesh
var wheel: CylinderMesh

func part(center: Vector3, size: Vector3, paint: String, axis := Vector3.ZERO):
	var round_part := axis!=Vector3.ZERO
	var arrays := wheel.surface_get_arrays(0) if round_part else block.surface_get_arrays(0)
	var rotation_basis := Basis(axis,PI/2) if round_part else Basis.IDENTITY
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	surface.set_color(Color(paint).srgb_to_linear())
	for index in arrays[Mesh.ARRAY_INDEX]:
		surface.set_normal(rotation_basis*normals[index])
		surface.add_vertex(center+rotation_basis*(size*points[index]))

func mount(count: int):
	var total := 1+count/3
	if pieces==total: return
	pieces = total
	position = Vector3(-6.14,1.479,-0.43)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = 8
	surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	block = BoxMesh.new()
	wheel = CylinderMesh.new()
	wheel.height = 1
	wheel.radial_segments = 10
	wheel.rings = 0
	var length := pieces*0.281+0.028
	part(Vector3(0,-0.015,0),Vector3(length,0.019,0.19),"63361e")
	for rail in [-0.064,0.064]:
		part(Vector3(0,-0.003,rail),Vector3(length,0.007,0.02),"e1a756")
	for i in pieces:
		var x := (i-(pieces-1)*0.5)*0.281
		part(Vector3(x,0.064,0),Vector3(0.27,0.029,0.134),WOOD)
		for offset in [-0.078,0.078]:
			part(Vector3(x+offset,0.038,0),Vector3(0.076,0.159,0.076),BLACK,Vector3.RIGHT)
			part(Vector3(x+offset,0.038,0.084),Vector3(0.027,0.011,0.027),GOLD,Vector3.RIGHT)
		if i==0:
			part(Vector3(x+0.074,0.145,0),Vector3(0.1,0.145,0.122),"ae291b")
			part(Vector3(x+0.074,0.164,0.062),Vector3(0.06,0.062,0.006),BLACK)
			part(Vector3(x+0.074,0.223,0),Vector3(0.132,0.022,0.159),BLACK)
			part(Vector3(x-0.05,0.128,0),Vector3(0.109,0.158,0.109),"244545",Vector3.BACK)
			part(Vector3(x-0.13,0.128,0),Vector3(0.055,0.012,0.055),GOLD,Vector3.BACK)
			for band in [-0.119,-0.012]:
				part(Vector3(x+band,0.128,0),Vector3(0.115,0.015,0.115),GOLD,Vector3.BACK)
			part(Vector3(x-0.087,0.205,0),Vector3(0.039,0.064,0.039),BLACK)
			part(Vector3(x-0.087,0.238,0),Vector3(0.058,0.018,0.058),GOLD)
		else:
			part(Vector3(x,0.133,0),Vector3(0.234,0.115,0.119),PAINT[i-1])
			part(Vector3(x,0.196,0),Vector3(0.253,0.018,0.138),"f5c990")
			for side in [-1,1]:
				part(Vector3(x+side*0.047,0.133,0.061),Vector3(0.009,0.11,0.008),GOLD)
			part(Vector3(x,0.134,0.062),Vector3(0.048,0.008,0.048),GOLD,Vector3.RIGHT)
	var varnish := StandardMaterial3D.new()
	varnish.vertex_color_use_as_albedo = true
	varnish.roughness = 0.55
	surface.set_material(varnish)
	surface.index()
	mesh = surface.commit()
	surface = null
	block = null
	wheel = null
