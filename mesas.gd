extends MeshInstance3D

# Wind-cut sandstone. Reuse a fluted outline across strata so the vertical
# gullies continue through the shelves, while hard caprock overhangs them.
const BUTTES = [
	# Center x/z, footprint x/z radii, summit, segments
	[-14.03,-8.32,1.61,1.94,3.83,22],
	[-14.54,-7.01,0.85,0.79,2.91,12],
	[-4.48,-9.81,2.68,1.02,4.84,26],
	[-2.22,-10.05,0.71,0.71,3.64,12],
	[3.8,-9.76,2.65,1.02,3.95,26],
	[6.17,-9.78,0.96,0.85,3.33,12],
	[11.47,-8.64,2.86,2.03,5.61,26],
	[14.14,-6.13,1.56,1.44,3.34,18],
	[-5.66,-9.41,0.94,0.65,4.16,12],
	[2.04,-9.76,1.04,0.83,3.54,12]
]
# relative height, radius, baked occlusion
const LEDGES = [
	Vector3(0,1,0.46),Vector3(0.32,0.92,0.69),Vector3(0.44,0.82,0.9),
	Vector3(0.55,0.69,0.82),Vector3(0.572,0.66,0.57),Vector3(0.59,0.69,1),
	Vector3(0.62,0.68,1),Vector3(0.655,0.59,0.83),Vector3(0.855,0.56,0.84),
	Vector3(0.913,0.54,0.64),Vector3(0.936,0.58,0.93),Vector3(0.986,0.57,1),
	Vector3(1,0.52,1)
]
static var cliffs: ArrayMesh

func _init(west := false):
	if west:
		mesh = cast([[-31.,-7.9,2.18,1.28,4.8,20],[-28.,-8.44,1.38,1.,3.1,14],[-23.,-8.7,3.13,1.44,5.9,24],[-20.3,-7.91,1.,.99,3.8,12],[-32.,7.98,1.7,1.35,2.38,16]])
		return
	if cliffs==null: cliffs = cast(BUTTES)
	mesh = cliffs

# Recut both approaches from the original formations so the second
# town to open never puts rock back across the first town’s landing.
func open_passes(east: bool, silver: bool):
	var specs: Array = BUTTES.duplicate()
	if east:
		specs[6] = [23.7,-9.45,2.86,1.43,5.61,26]
		specs[7] = [26.58,-8.73,1.56,1.44,3.34,18]
	if silver:
		specs[4] = [5.32,-9.76,1.83,1.02,3.95,26]
		specs[9] = [4.12,-9.76,.75,.83,3.54,12]
	mesh = cast(specs)

# At overview scale keep the base, both projecting lips and the entire
# skyline. Skip intermediate shelves without changing the radial outline.
const OUTLINE := [0,1,3,4,5,7,8,10,12]

static func distant_cliffs(specs: Array, faces: PackedInt32Array) -> PackedInt32Array:
	# generate_normals reindexes the vertices. Take both rims from the
	# finished four-row strips, preserving the full mesh's seam and normals.
	var indices := PackedInt32Array()
	var base := 0
	for spec in specs:
		var n: int = spec[5]
		for i in n:
			for j in OUTLINE.size()-1:
				var lo: int = OUTLINE[j]
				var hi: int = OUTLINE[j+1]-1
				var first := base+6*((lo/4*n+i)*4+lo%4)
				var last := base+6*((hi/4*n+i)*4+hi%4)
				indices.append_array([faces[first],faces[first+1],faces[last+2],
					faces[first+1],faces[last+4],faces[last+2]])
		base += 6*n*(LEDGES.size()-1)
	indices.append_array(faces.slice(base))
	return indices

func cast(specs: Array) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1887
	var base := 0
	var caps := PackedInt32Array()
	for spec in specs:
		butte(tool,rng,spec,base,caps)
		base += spec[5]*LEDGES.size()+1
	# Keep all summit fans together after the regular strips.
	for index in caps: tool.add_index(index)
	tool.generate_normals()
	var rock := ShaderMaterial.new()
	rock.shader = preload("res://mesas.gdshader")
	rock.set_shader_parameter("grit",preload("res://art/grit.png"))
	var result := ArrayMesh.new()
	var arrays := tool.commit_to_arrays()
	var far := distant_cliffs(specs,arrays[Mesh.ARRAY_INDEX])
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{.052:far})
	result.surface_set_material(0,rock)
	return result

func butte(tool: SurfaceTool, rng: RandomNumberGenerator, spec: Array, base: int, caps: PackedInt32Array):
	var n: int = spec[5]
	var lean := Vector2(rng.randf_range(-0.28,0.28),rng.randf_range(-0.075,0.075))
	var tilt := rng.randf_range(-0.13,0.13)
	for i in n:
		var angle := TAU*(i+rng.randf_range(-0.16,0.16))/n
		var ray := Vector2(cos(angle),sin(angle))
		# A rounded rectangle with alternating ridges and recesses.
		ray /= sqrt((ray*ray).length())
		var flute := rng.randf_range(0.65,0.91) if i%2 else rng.randf_range(0.94,1)
		var shear := tilt*ray.x+rng.randf_range(-0.048,0.048)
		for j in LEDGES.size():
			var ledge: Vector3 = LEDGES[j]
			var radius := ledge.y*flute*rng.randf_range(0.968,1.0)
			var p := Vector2(spec[0],spec[1])+lean*ledge.x+ray*Vector2(spec[2],spec[3])*radius
			var y: float = -1.12 if j==0 else lerpf(-0.12,spec[4]+shear,ledge.x)
			var shade := ledge.z*flute
			tool.set_color(Color(shade,shade,shade))
			tool.add_vertex(Vector3(p.x,y,p.y))
	var count := LEDGES.size()
	tool.set_color(Color.WHITE)
	tool.add_vertex(Vector3(spec[0]+lean.x,spec[4],spec[1]+lean.y))
	# Four by four patches keep neighboring strips in the same batch.
	for row in range(0,count-1,4):
		for i in n:
			var a := base+i*count
			var b := base+((i+1)%n)*count
			for j in range(row,mini(row+4,count-1)):
				for index in [a+j,b+j,a+j+1,b+j,b+j+1,a+j+1]:
					tool.add_index(index)
	var center := base+n*count
	for i in n:
		var a := base+i*count
		var b := base+((i+1)%n)*count
		for index in [a+count-1,b+count-1,center]:
			caps.append(index)
