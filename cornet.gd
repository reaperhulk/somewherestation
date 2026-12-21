extends MultiMeshInstance3D

# The three players share one casting. Z runs from the mouthpiece to the
# bell. The inside rolls back into the throat so oblique views see depth.
const MOUTH := Vector3(0,.738,.104)
const BRASS := "e6a349"
const TRIM := "ffe29a"
const STEM := "b77831"
const BELL := [
	[.234,.011,STEM],[.369,.014,BRASS],[.412,.016,TRIM],
	[.473,.023,BRASS],[.51,.034,BRASS],[.542,.055,BRASS],
	[.556,.08,TRIM],[.56,.087,BRASS],[.565,.087,TRIM],
	[.567,.081,TRIM],[.559,.073,BRASS],[.545,.048,"da9139"],
	[.519,.031,"ba6426"],[.49,.021,"86441f"],[.437,.011,"54271a"],
	[.417,.001,"241414"]
]
var points := PackedVector3Array()
var normals := PackedVector3Array()
var shades := PackedColorArray()
var triangles := PackedInt32Array()
var far := PackedInt32Array()

# B flat transposition. Bits correspond to index, middle and ring valves.
const VALVES := [7,5,6,3,1,2, 0,7,5,6,3,1,2,0,6,3,1,2, 0,3,1,2,0,1,2,0,6,3,1,2,0]
static func fingering(pitch: int) -> int:
	if pitch<0: return 0
	var written := pitch+2
	if written<54: written += 12
	return VALVES[clampi(written-54,0,VALVES.size()-1)]

func index_row(indices: PackedInt32Array, start: int, sides: int, step: int):
	for k in range(0,sides,step):
		var a := start+k
		var b := start+(k+step)%sides
		indices.append_array(PackedInt32Array([a,a+sides,b,b,a+sides,b+sides]))

# Every station is a center, a bend angle, a radius and a lacquer color.
func sweep(rows: Array, sides: int):
	for i in rows.size():
		var row: Array = rows[i]
		var start := points.size()
		var prev: Array = rows[maxi(i-1,0)]
		var next: Array = rows[mini(i+1,rows.size()-1)]
		var basis := Basis(Vector3.RIGHT,row[1])
		var axial: float = basis.z.dot(next[0]-prev[0])
		var tint := Color(row[3]).srgb_to_linear()
		for j in sides:
			var a := j*TAU/sides
			var radial := basis.x*cos(a)+basis.y*sin(a)
			points.append(row[0]+radial*row[2])
			normals.append((radial*axial-basis.z*(next[2]-prev[2])).normalized())
			shades.append(tint)
		if i:
			index_row(triangles,start-sides,sides,1)
			index_row(far,start-sides,sides,2)

func build(origins: Array):
	var rows := []
	for p in BELL: rows.append([Vector3(.025,.66,p[0]),0.,p[1],p[2]])
	sweep(rows,16)
	# Leadpipe, tuning bow and lower return.
	rows = [[MOUTH,0.,.017,TRIM],[MOUTH+Vector3.BACK*.019,0.,.021,TRIM],
		[Vector3(0,.738,.14),0.,.008,BRASS],[Vector3(-.027,.727,.218),0.,.01,STEM]]
	for j in 9:
		var a := PI*j/8.
		rows.append([Vector3(-.027,.68+.047*cos(a),.369+.047*sin(a)),a,.01,BRASS])
	rows.append([Vector3(-.027,.633,.235),PI,.011,TRIM])
	sweep(rows,8)
	rows = []
	for j in 9:
		var a := PI*j/8.
		rows.append([Vector3(.025,.621-.039*cos(a),.23-.039*sin(a)),PI+a,.011,BRASS])
	rows.push_front([Vector3(.025,.582,.356),PI,.011,STEM])
	rows.append([Vector3(.025,.66,.28),TAU,.011,BRASS])
	sweep(rows,8)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = shades
	arrays[Mesh.ARRAY_INDEX] = triangles
	var casting := ArrayMesh.new()
	casting.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{.035:far})
	var metal := StandardMaterial3D.new()
	metal.vertex_color_use_as_albedo = true
	metal.metallic = .61
	metal.roughness = .29
	metal.cull_mode = BaseMaterial3D.CULL_DISABLED
	casting.surface_set_material(0,metal)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = casting
	multimesh.instance_count = origins.size()
	for i in origins.size():
		multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,origins[i]-MOUTH))
	cast_shadow = SHADOW_CASTING_SETTING_OFF
