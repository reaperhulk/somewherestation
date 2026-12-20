extends MultiMeshInstance3D

# Preserve each preset's original scatter sample. Only reorder the
# instances when changing quality, never while moving the camera.
const DENSITY := [0.55,0.82,1.0]
var poses: Array[Transform3D] = []
var paints := PackedColorArray()
var order := PackedInt32Array()
var limits := PackedFloat32Array()
var active := PackedFloat32Array()
var tier := -1
var home: MultiMesh
var east: MultiMesh
var eastern_order := PackedInt32Array()
var eastern_edges := PackedFloat32Array()
var eastern_active := PackedFloat32Array()
var west: MultiMesh
var western_order := PackedInt32Array()
var western_edges := PackedFloat32Array()
var western_active := PackedFloat32Array()
var envelope := AABB()

# A chipped river cobble. The offset crown and uneven footing keep its
# silhouette asymmetric through the scatter's range of rotations.
static func cobble() -> ArrayMesh:
	var points := PackedVector3Array([
		Vector3(-.49,-.16,-.29),Vector3(.32,-.31,-.46),Vector3(.49,-.19,.23),
		Vector3(-.19,-.41,.49),Vector3(-.36,.31,.18),Vector3(.08,.44,-.27),Vector3(.31,.21,.32)])
	var normals := PackedVector3Array()
	for p in points: normals.append(p.normalized())
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([1,5,0, 1,2,5, 4,0,5, 3,0,4, 3,1,0,
			3,2,1, 6,5,2, 6,4,5, 6,2,3, 6,3,4])
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var stone := ShaderMaterial.new()
	stone.shader = preload("res://stone.gdshader")
	stone.set_shader_parameter("rock",preload("res://art/grit.png"))
	result.surface_set_material(0,stone)
	return result

func prepare(items: Array):
	home = multimesh
	var box := home.mesh.get_aabb()
	var edges := PackedFloat32Array()
	var indices := []
	for i in items.size():
		var pose: Transform3D = items[i][0]
		poses.append(pose)
		paints.append(items[i][1])
		var bounds: AABB = pose*box
		envelope = bounds if i==0 else envelope.merge(bounds)
		western_edges.append(bounds.position.x)
		# Reflect X so both side views can draw a prefix of their buffer.
		eastern_edges.append(-bounds.end.x)
		edges.append(bounds.position.z)
		indices.append(i)
	indices.sort_custom(func(a,b): return edges[a]<edges[b])
	order = PackedInt32Array(indices)
	for i in order: limits.append(edges[i])
	indices.sort_custom(func(a,b): return western_edges[a]<western_edges[b])
	western_order = PackedInt32Array(indices)
	indices.sort_custom(func(a,b): return eastern_edges[a]<eastern_edges[b])
	eastern_order = PackedInt32Array(indices)
	east = side_buffer()

func side_buffer() -> MultiMesh:
	var side := MultiMesh.new()
	side.transform_format = MultiMesh.TRANSFORM_3D
	side.use_colors = true
	side.mesh = home.mesh
	side.instance_count = poses.size()
	return side

func open_west():
	if west: return
	west = side_buffer()
	upload_side(west,western_order,western_edges,western_active)

func upload_side(side: MultiMesh, indices: PackedInt32Array, edges: PackedFloat32Array, sorted: PackedFloat32Array):
	sorted.clear()
	for i in indices:
		if i>=active.size(): continue
		var slot := sorted.size()
		side.set_instance_transform(slot,poses[i])
		side.set_instance_color(slot,paints[i])
		sorted.append(edges[i])
	side.visible_instance_count = sorted.size()

func configure(level: int):
	if tier==level: return
	tier = level
	var count := int(poses.size()*DENSITY[level])
	active.clear()
	for rank in order.size():
		var i := order[rank]
		if i>=count: continue
		var slot := active.size()
		home.set_instance_transform(slot,poses[i])
		home.set_instance_color(slot,paints[i])
		active.append(limits[rank])
	home.visible_instance_count = count
	upload_side(east,eastern_order,eastern_edges,eastern_active)
	if west: upload_side(west,western_order,western_edges,western_active)

# Godot frustum planes point outward. Reflect X for the east buffer, then solve
# n.x*x + n.y*y + n.z*z <= d at the most permissive Y and Z in the
# scatter. The smallest of the resulting upper bounds still covers every
# visible point, even with the HUD's vertical camera offset.
func side_limit(camera: Camera3D, direction: float) -> float:
	var limit := envelope.end.x if direction>0. else -envelope.position.x
	for plane in camera.get_frustum():
		var n: Vector3 = plane.normal
		if n.x*direction<.001: continue
		var y := envelope.position.y if n.y>=0 else envelope.end.y
		var z := envelope.position.z if n.z>=0 else envelope.end.z
		limit = minf(limit,(plane.d-n.y*y-n.z*z)/(n.x*direction))
	return limit+.002

func frame(camera: Camera3D):
	if tier<0: return
	var count := active.size()
	var eye := camera.get_camera_transform().origin.z
	# When the entire perspective frustum points down -Z, the eye is
	# an upper bound on visible Z. Use the nearest edge of each stone,
	# including its rotation. These stones never cast shadows.
	if count and eye<active[-1]:
		var axes := camera.global_basis
		var lens := camera.get_camera_projection()
		if axes.z.z>absf(axes.x.z/lens.x.x)+absf(axes.y.z/lens.y.y)+0.001:
			count = active.bsearch(eye+0.001)
	var selected := home
	if west and camera.global_position.x< -16.:
		var western_count := western_active.bsearch(side_limit(camera,1.))
		if western_count<count:
			selected = west
			count = western_count
	elif camera.global_position.x>=-16.:
		var eastern_count := eastern_active.bsearch(side_limit(camera,-1.))
		if eastern_count<count:
			selected = east
			count = eastern_count
	if multimesh!=selected: multimesh = selected
	if multimesh.visible_instance_count!=count:
		multimesh.visible_instance_count = count
